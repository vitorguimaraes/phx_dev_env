#!/bin/bash
# End-to-end test of run.sh: creates a project from a temporary copy of this folder
# (including uncommitted changes), checks the result, runs mix setup and mix precommit
# against the real containers and removes everything at the end.
#
# Usage: ./e2e.sh [--no-ecto] [--auth] [--release] [--keep]
#   --no-ecto   create the project without Ecto
#   --auth      generate authentication (mix phx.gen.auth)
#   --release   also build the production image (slow)
#   --keep      keep the project, containers and images (prints the app URL and how to remove them)
#
# With playwright-cli on the machine, it also tests in a browser what the row_focus.js of the
# generated project does with the focus, that its bad_input.js holds a form with a value typed
# wrong, that its calendar_keys.js moves between the days of the calendar, that its
# choice_focus.js keeps the focus on a radio or checkbox and that its error_focus.js takes it to the
# summary of the errors (templates/e2e/).
# Without it, those tests are skipped.

set -e

run_flags=(--uuid)
use_ecto=y
use_auth=n
build_release=n
keep=n
for arg in "$@"; do
    case $arg in
        --no-ecto) use_ecto=n ;;
        --auth) use_auth=y ;;
        --release) build_release=y ;;
        --keep) keep=y ;;
        *) printf "Unknown option: %s\n" "$arg" >&2; exit 1 ;;
    esac
done
if [[ "$use_ecto" == y ]]; then run_flags+=(--ecto); else run_flags+=(--no-ecto); fi
if [[ "$use_auth" == y ]]; then run_flags+=(--auth); else run_flags+=(--no-auth); fi

# the PID tells apart runs started in the same second; no "_", so that
# module is the one Phoenix derives from name
id=$(date +%s)$$
name="e2e_$id"
module="E2e$id"
work=$(mktemp -d)
# unique folder name: compose names the project (network, volumes) after it
template="$work/e2e_template_$id"
project="$work/$name"
# keep the test out of the real registry of host ports
export XDG_CONFIG_HOME="$work/config"

failures=0
# set once the server is started
url=
# set while the browser of the focus test may be open
browser_session=
check() {
    local description=$1
    shift
    if "$@" >/dev/null 2>&1; then
        printf "  ok    %s\n" "$description"
    else
        printf "  FAIL  %s\n" "$description"
        failures=$((failures + 1))
    fi
}

cleanup() {
    # closed from the folder it was opened in
    if [[ -n "$browser_session" ]]; then
        (cd "$work/e2e" && playwright-cli -s="$browser_session" close) >/dev/null 2>&1 || true
    fi
    if [[ "$keep" == y ]]; then
        # run.sh renames the template's folder at the end: if it failed before that, it is the
        # one left
        local kept=$project
        [[ -d "$kept" ]] || kept=$template
        printf "\nKept %s. To remove it:\n" "$kept"
        local images="${name}_app"
        [[ "$build_release" == y ]] && images+=" ${name}_release"
        # rmi -f: run.sh may have failed before building the image, and rm must still run
        printf "  (cd %s && docker compose down -v) && docker rmi -f %s && rm -rf %s\n" "$kept" "$images" "$work"
        if [[ -n "$url" ]]; then
            printf "\nThe app is still running: %s (design system at %s/design-system)\n" "$url" "$url"
        fi
        return
    fi
    printf "\nCleaning up...\n"
    for dir in "$project" "$template"; do
        if [[ -f "$dir/docker-compose.yaml" ]]; then
            (cd "$dir" && docker compose down -v --remove-orphans >/dev/null 2>&1) || true
        fi
    done
    # what an interrupted run.sh may have left under the name it gave compose
    docker ps -aq --filter "name=^${name}_run" | xargs -r docker rm -f >/dev/null 2>&1 || true
    docker volume ls -q --filter "name=^${name}_run" | xargs -r docker volume rm >/dev/null 2>&1 || true
    docker network ls -q --filter "name=^${name}_run" | xargs -r docker network rm >/dev/null 2>&1 || true
    docker rmi -f "${name}_app" "${name}_release" >/dev/null 2>&1 || true
    rm -rf "$work"
}
trap cleanup EXIT

# app container commands, without a TTY
in_app() {
    docker compose exec -T app_service "$@"
}

# every text is in the file
has_texts() { # file, texts
    local file=$1 text
    shift
    for text in "$@"; do grep -qF -- "$text" "$file" || return 1; done
}

# every text is in the file as the id of a gettext call, which mix format may break after the "("
has_gettext() { # file, texts
    local file=$1 text
    shift
    for text in "$@"; do
        TEXT=$text perl -0ne '$found ||= /gettext\(\s*"\Q$ENV{TEXT}\E"/; END { exit !$found }' "$file" \
            || return 1
    done
}

# reserve a host port for this run, starting at the one of .env: runs started
# together would pick the same one, which is only bound when the containers come
# up. The lock lasts as long as the script, and goes away even if it is killed.
port_locks="${XDG_CACHE_HOME:-$HOME/.cache}/phx_dev_env/e2e_ports"
reserve_port() { # variable of the template's .env; leaves the port in $port
    local lock
    port=$(sed -n "s/^$1=//p" "$template/.env")
    while true; do
        exec {lock}>"$port_locks/$port"
        if flock -n "$lock" && [[ -z "$(ss -ltnH "sport = :$port" 2>/dev/null)" ]]; then break; fi
        exec {lock}>&-
        port=$((port + 1))
    done
    sed -i "s/^$1=.*/$1=$port/" "$template/.env"
}

printf "== run.sh %s (in %s)\n" "${run_flags[*]}" "$work"
# the copy has no .git: tell run.sh which template version it comes from
if template_commit=$(git rev-parse --short HEAD 2>/dev/null); then
    git diff --quiet HEAD -- . ':!.env' || template_commit+="-dirty"
else
    template_commit=unknown
fi
export PHX_DEV_ENV_COMMIT=$template_commit
mkdir "$template"
tar --exclude=.git -cf - . | tar -xf - -C "$template"
mkdir -p "$port_locks"
reserve_port APP_HOST_PORT
app_port=$port
reserve_port DB_HOST_PORT
db_port=$port
# run.sh removes templates/: the focus test is run from a copy
cp -R "$template/templates/e2e" "$work/e2e"
(cd "$template" && ./run.sh --name "$name" "${run_flags[@]}" </dev/null)
cd "$project"
source .env

printf "\n== Generated files\n"
# run.sh gives compose a name of its own and removes what it created under it: nothing is left
# under that name, nor under the name of the folder it ran in
leftovers="name=^(e2e_template_${id}_|${name}_run)"
check "run.sh leaves no network or volume behind" bash -c \
    "[[ -z \$(docker volume ls -q --filter '$leftovers'; docker network ls -q --filter '$leftovers') ]]"
check "template files removed" bash -c '[[ ! -e run.sh && ! -e docker.sh && ! -e e2e.sh && ! -e templates && ! -e LICENSE && ! -e .github/workflows/template.yml && ! -e PRODUCT.md && ! -e DESIGN.md && ! -e .impeccable ]]'
# the run.sh flags, in the order written to .phx_dev_env
stamp_flags="--$([[ $use_ecto == y ]] || echo no-)ecto --uuid --$([[ $use_auth == y ]] || echo no-)auth"
check "template origin recorded in .phx_dev_env" bash -c "grep -qxF 'template_commit=$PHX_DEV_ENV_COMMIT' .phx_dev_env && grep -qx 'phx_new=[0-9.]*' .phx_dev_env && grep -qx 'elixir=[0-9.]*' .phx_dev_env && grep -qx 'otp=[0-9.]*' .phx_dev_env && grep -qx 'mattpocock_skills_tested=[0-9a-f]*' .phx_dev_env && grep -qx 'flags=$stamp_flags' .phx_dev_env"
check "Dockerfile.dev and the CI use the production builder image" bash -c 'grep -q "^FROM docker.io/hexpm/elixir:" Dockerfile.dev && scripts/check-images.sh'
check "phx.gen.live tests expect the pt_BR validation error" bash -c 'grep -q "não pode ficar em branco" priv/templates/phx.gen.live/live_test.exs.eex && ! grep -q failed_render_change_message priv/templates/phx.gen.live/live_test.exs.eex'
check "phx.gen.live confirms a delete in a modal" bash -c 'grep -q "<.modal" priv/templates/phx.gen.live/index.ex.eex && ! grep -q data-confirm priv/templates/phx.gen.live/index.ex.eex'
check "phx.gen.live screens in Portuguese" bash -c '! grep -qE "Listing |New <%|Edit <%|Show <%|Save <%|>(Cancel|Edit|Show)<|Delete|This cannot|Saving|Use this form|This is a" priv/templates/phx.gen.live/{index,form,show}.ex.eex priv/templates/phx.gen.live/live_test.exs.eex'
check "phx.gen.html pages in Portuguese" bash -c '! grep -qE "Listing |New <%|Edit <%|Save <%|>(Cancel|Edit|Show)<|Delete|This cannot|Use this form|This is a" priv/templates/phx.gen.html/{index,show,new,edit,resource_form}.html.heex.eex priv/templates/phx.gen.html/controller_test.exs.eex'
check "texts of phx.gen.html and of the delete modals go through gettext" bash -c '
    for f in priv/templates/phx.gen.html/{{index,show,new,edit,resource_form}.html.heex,controller.ex}.eex; do
        ! sed -E "s/gettext\(\"[^\"]*\"\)//g" "$f" |
            grep -qE "Adicionar|Editar|Salvar|Cancelar|Excluir|>Ver<|Preencha|Dados deste|Essa ação|Registro " || exit 1
    done
    f=priv/templates/phx.gen.live/index.ex.eex
    grep -qF "close_label={gettext(\"Cancelar\")}" "$f" && ! grep -qE "^ *(Excluir|Essa ação.*)$" "$f"'
check "generator notices in Portuguese" bash -c '! grep -rqE "successfully|was deleted" priv/templates/phx.gen.live priv/templates/phx.gen.html'
check "phx.gen.live list tells that it deleted" bash -c 'grep -qF "put_flash(:info, gettext(\"Registro excluído.\"))" priv/templates/phx.gen.live/index.ex.eex && grep -qF "assert render(index_live) =~ \"Registro excluído.\"" priv/templates/phx.gen.live/live_test.exs.eex'
check "phx.gen.live list keeps the focus after a delete" bash -c 'grep -qF "<.link data-delete " priv/templates/phx.gen.live/index.ex.eex && grep -qF "|> JS.focus(to: \"##{id} + tr [data-delete]\")" priv/templates/phx.gen.live/index.ex.eex && grep -qF "def handle_info({:deleted, " priv/templates/phx.gen.live/index.ex.eex'
check "phx.gen.live list keeps the focus when another tab creates or edits" bash -c 'f=priv/templates/phx.gen.live/index.ex.eex; for part in show edit delete confirm; do grep -qF "id={\"#{id}-$part\"}" "$f" || exit 1; done; grep -qF "{:noreply, stream_insert(socket, :<%= schema.collection %>, <%= schema.singular %>)}" "$f" && ! grep -q "reset: true" "$f"'
check "phx.gen.html confirms a delete in a modal" bash -c 'grep -q "<.modal" priv/templates/phx.gen.html/index.html.heex.eex && ! grep -q data-confirm priv/templates/phx.gen.html/index.html.heex.eex'
check "generated lists without records show the empty state" bash -c 'for f in priv/templates/phx.gen.{live/index.ex,html/index.html.heex}.eex; do grep -A1 -F "<:empty>" "$f" | grep -qF "<.empty_state" || exit 1; done'
check "generated lists highlight only the add button of the top" bash -c 'for f in priv/templates/phx.gen.{live/index.ex,html/index.html.heex}.eex; do [[ $(grep -c "variant=\"primary\"" "$f") == 1 ]] && grep -A1 "<.button variant=\"primary\"" "$f" | grep -qF lucide-plus || exit 1; done'
check "generated lists show \"Ver\" when it has the focus" bash -c 'for f in priv/templates/phx.gen.{live/index.ex,html/index.html.heex}.eex; do grep -qF "<div class=\"sr-only focus-within:not-sr-only\">" "$f" || exit 1; done'
check "generated forms leave the validation to the server" bash -c 'grep -qF "phx-submit=\"save\" novalidate>" priv/templates/phx.gen.live/form.ex.eex && grep -qF "action={@action} novalidate>" priv/templates/phx.gen.html/resource_form.html.heex.eex'
check "generated forms sum up the errors at the top" bash -c 'f=priv/templates/phx.gen.live/form.ex.eex; grep -qF "error_summary.([\":if={@submitted?}\", \"form={@form}\"], 8)" "$f" && grep -qF "|> assign(:submitted?, false)" "$f" && [[ $(grep -cF "to_form(changeset), submitted?: true)" "$f") == 2 ]] && grep -qF "error_summary.([\"form={f}\"], 2)" priv/templates/phx.gen.html/resource_form.html.heex.eex'
check "generated tests see the summary of errors after a save that fails" bash -c 'd=priv/templates; [[ $(grep -c "render_submit(.*) =~ \"Corrija \"" $d/phx.gen.live/live_test.exs.eex) == 3 && $(grep -c "html_response(conn, 200) =~ \"Corrija \"" $d/phx.gen.html/controller_test.exs.eex) == 2 ]]'
check "show pages of the generators with breadcrumbs, not an arrow button" bash -c 'for f in priv/templates/phx.gen.{live/show.ex,html/show.html.heex}.eex; do grep -qF "<.breadcrumbs>" "$f" && ! grep -q "lucide-arrow-left" "$f" || exit 1; done'
check "scripts/dev.sh" test -x scripts/dev.sh
# hero-content and hero-overlay are classes of daisyUI's hero component, not icons
check "no Heroicons left" bash -c '! grep -rhoE "hero-[a-z0-9-]+" lib priv/templates AGENTS.md | grep -qvxE "hero-(content|overlay)"'
check "Lucide dependency" grep -q '{:lucide,' mix.exs
check "Lucide Tailwind plugin" bash -c '[[ -f assets/vendor/lucide.js && ! -e assets/vendor/heroicons.js ]] && grep -q "lucide" assets/css/app.css'
check "generator templates with Lucide" grep -rq 'lucide-' priv/templates
check "fonts installed" bash -c 'ls priv/static/fonts/{poppins,figtree}-*.woff2 && grep -q -- "--font-sans: \"Figtree\"" assets/css/theme.css && grep -q -- "--font-display: \"Poppins\"" assets/css/theme.css'
check "pt_BR default locale" grep -q 'default_locale: "pt_BR"' config/config.exs
check "pt_BR Ecto errors" test -f priv/gettext/pt_BR/LC_MESSAGES/errors.po
check "Credo, Sobelow, mix_audit and hex.audit in mix precommit" bash -c 'grep -q "\"credo\"," mix.exs && grep -q "\"sobelow --skip --exit low --ignore Vuln\"" mix.exs && grep -q "\"deps.audit\"" mix.exs && grep -q "\"hex.audit\"" mix.exs'
check "CI security jobs and Dependabot" bash -c 'grep -q "mix hex.audit" .github/workflows/ci.yml && grep -q "gitleaks" .github/workflows/ci.yml && grep -q "aquasec/trivy" .github/workflows/ci.yml && grep -q "package-ecosystem: mix" .github/dependabot.yml && grep -q "secret_key_base" .gitleaks.toml'
check "production Dockerfile upgrades the Debian packages" bash -c \
    "sed -n '/AS final/,\$p' Dockerfile | grep -A1 '^RUN apt-get update' | grep -q 'apt-get upgrade -y'"
check "guide, workflow diagram and usage example in docs/" bash -c 'test -f docs/guia.html && test -f docs/fluxo-de-desenvolvimento.html && test -f docs/exemplo-de-uso.md && test -f docs/fluxo-de-desenvolvimento.svg && test -f docs/exemplo-de-uso.svg && test ! -e templates'
check "dependency docs rule in AGENTS.md" grep -q "^## Dependency docs" AGENTS.md
check "app port published only on 127.0.0.1" grep -qF -- '- "127.0.0.1:${APP_HOST_PORT}:${APP_PORT}"' docker-compose.yaml
check "Content-Security-Policy plug in the router" grep -q "plug ${module}Web.Plugs.ContentSecurityPolicy" "lib/${name}_web/router.ex"
check "CSP nonce in the root layout" grep -q 'nonce={@csp_nonce}' "lib/${name}_web/components/layouts/root.html.heex"
check "root layout in pt-BR" grep -q '<html lang="pt-BR"' "lib/${name}_web/components/layouts/root.html.heex"
check "tab title with the name of the project" bash -c "grep -qF '<title data-suffix=\" · $module\">' lib/${name}_web/components/layouts/root.html.heex && ! grep -q 'Phoenix Framework' lib/${name}_web/components/layouts/root.html.heex"
check "theme toggle buttons have accessible names" bash -c "[[ \$(grep -c 'aria-label={gettext(\"Usar o tema' lib/${name}_web/components/layouts.ex) == 3 ]]"
check "skip link first in the page, before the account menu" bash -c "grep -A2 '<body' lib/${name}_web/components/layouts/root.html.heex | grep -qF 'href=\"#main-content\"'"
check "skip link target and logo description in the layout" bash -c "! grep -q 'href=\"#main-content\"' lib/${name}_web/components/layouts.ex && grep -q 'id=\"main-content\"' lib/${name}_web/components/layouts.ex && grep -q '<.logo />' lib/${name}_web/components/layouts.ex && grep -q '>{gettext(\"Página inicial\")}<' lib/${name}_web/components/layouts.ex"
check "table with frame and selection, Layouts.app with a width option" bash -c "grep -qF 'attr :selected, :list' lib/${name}_web/components/core_components.ex && grep -qF 'attr :width, :string' lib/${name}_web/components/layouts.ex && grep -q 'width=\"xl\"' priv/templates/phx.gen.live/form.ex.eex"
check "the focus stays when a row of a stream leaves the page" bash -c 'grep -q onPatchEnd assets/js/row_focus.js && grep -qF "import rowFocus from \"./row_focus\"" assets/js/app.js && grep -qxF "  dom: choiceFocus(rowFocus)," assets/js/app.js'
check "a value typed wrong does not reach the server" bash -c 'grep -qF "el.validity.badInput" assets/js/bad_input.js && grep -qxF "import \"./bad_input\"" assets/js/app.js'
check "a save that fails takes the focus to the summary" bash -c 'grep -qF "data-error-summary" assets/js/error_focus.js && grep -qxF "import \"./error_focus\"" assets/js/app.js'
check "a moved radio or checkbox keeps the focus" bash -c 'grep -qF "dom: choiceFocus(rowFocus)," assets/js/app.js && grep -qxF "import choiceFocus from \"./choice_focus\"" assets/js/app.js'
check "the arrows move between the days of the calendar" bash -c 'grep -qF "[data-calendar] tbody button" assets/js/calendar_keys.js && grep -qxF "import \"./calendar_keys\"" assets/js/app.js'
check "no transition-all or left animation" bash -c "! grep -qE 'transition-all|transition-\[left\]' lib/${name}_web/components/{core_components,layouts}.ex"
check "the icon of a field error keeps its size" grep -qF '<.icon name="lucide-circle-alert" class="size-5 shrink-0" />' "lib/${name}_web/components/core_components.ex"
check "the message of an error is tied to its field" bash -c "test \$(grep -cF '{error_aria(@rest, @errors, @id || @name)}' lib/${name}_web/components/core_components.ex) = 4"
check "a long word wraps in the flash" grep -qF '<div class="min-w-0 wrap-anywhere">' "lib/${name}_web/components/core_components.ex"
check "flash fits a 320 px screen" grep -qF 'max-w-[calc(100vw-2rem)] sm:max-w-96' "lib/${name}_web/components/core_components.ex"
check "the close button of the flash stands out" grep -qF 'opacity-80 group-hover:opacity-100' "lib/${name}_web/components/core_components.ex"
check "flash at the bottom of the screen" bash -c "grep -qF 'toast toast-bottom toast-end' lib/${name}_web/components/core_components.ex && ! grep -q 'toast-top' lib/${name}_web/components/core_components.ex"
check "the focus scrolls above an open flash" grep -qF 'scroll-padding-bottom: calc(11.5rem + var(--flash-lift, 0px));' assets/css/app.css
check "an open flash leaves room at the end of the page, on any width" bash -c "grep -A1 -F 'scroll-padding-bottom: calc(11.5rem' assets/css/app.css | grep -qF 'body { padding-bottom: calc(6.5rem + var(--flash-lift, 0px)); }'"
check "Phoenix messages of the layout and core_components in Portuguese" bash -c "grep -q 'Sem conexão com a internet' lib/${name}_web/components/layouts.ex && grep -q 'gettext(\"Fechar\")' lib/${name}_web/components/core_components.ex && grep -q 'gettext(\"Ações\")' lib/${name}_web/components/core_components.ex && ! grep -qE 'find the internet|Attempting to reconnect|Something went wrong|gettext\(\"(close|Actions)\"\)' lib/${name}_web/components/{layouts,core_components}.ex"
check "error pages in Portuguese" bash -c "grep -qF 'gettext(\"Página não encontrada\")' lib/${name}_web/controllers/error_html.ex && ! grep -q 'status_message_from_template' lib/${name}_web/controllers/error_html.ex"
check "icons hidden from screen readers" grep -qF '<span class={[@name, @class]} aria-hidden="true" />' "lib/${name}_web/components/core_components.ex"
check "no template markers or placeholders left" bash -c \
    '! grep -rqE "(db|auth|nologin):(start|end)|__[A-Z_]+__" .env .env.example docker-compose.yaml Dockerfile.dev makefile AGENTS.md README.md .github .claude docs'
check "README in Brazilian Portuguese, without the Phoenix one" bash -c "[[ \$(head -1 README.md) == '# ${module}' ]] && grep -q '^## Construção da aplicação' README.md && ! grep -q 'To start your Phoenix server' README.md"
check "/screens skill" grep -q "^name: screens" .claude/skills/screens/SKILL.md
check "/next-step skill" grep -q "^name: next-step" .claude/skills/next-step/SKILL.md
check "/test-screens skill, with the app's address" bash -c 'grep -q "^name: test-screens" .claude/skills/test-screens/SKILL.md && grep -q "localhost:[0-9]" .claude/skills/test-screens/SKILL.md'
check "playwright-cli skill, with its license" bash -c 'grep -q "^name: playwright-cli" .claude/skills/playwright-cli/SKILL.md && test -f .claude/skills/playwright-cli/LICENSE'
check "browser check in AGENTS.md" grep -q '^## Browser check' AGENTS.md
check "playwright-cli output ignored" git check-ignore -q .playwright-cli/page.yml
check "Matt Pocock's skills plugin enabled" grep -q '"mattpocock-skills@claude-plugins-official": true' .claude/settings.json
check "/prototype-screen skill" bash -c "grep -q '^name: prototype-screen' .claude/skills/prototype-screen/SKILL.md && grep -q 'dev/${name}_web/prototypes/' .claude/skills/prototype-screen/SKILL.md"
check "no design system files before the first save" bash -c 'test ! -e design && test ! -e docs/ui/themes && test ! -e docs/ui/design-system.md && test ! -e .claude/skills/design-system'
check "prototype files" bash -c "test -f dev/${name}_web/prototypes.ex && test -f dev/${name}_web/prototypes/index_live.ex && test -f dev/${name}_web/prototypes/frame_live.ex && test -f test/${name}_web/prototypes_test.exs"
check "design system generator and its tests" bash -c "test -f dev/${name}_web/design_system/live.ex && test -f dev/${name}_web/design_system/save.ex && test -f test/${name}_web/design_system/live_test.exs && grep -q 'live_session :design_system_preview' lib/${name}_web/router.ex"
check "components imported in the templates" bash -c "test -f lib/${name}_web/components/ui/actions.ex && test -f lib/${name}_web/components/ui/brand.ex && grep -q 'use ${module}Web.UI' lib/${name}_web.ex && grep -q 'xs sm md lg xl' lib/${name}_web/components/core_components.ex"
# the texts of the components go through gettext, with the Portuguese one as the id
components="lib/${name}_web/components"
check "no literal aria-label in the components" bash -c "! grep -rqE 'aria-label=\"[^\"{]' $components/ui $components/core_components.ex"
check "table texts through gettext" has_gettext "$components/core_components.ex" "Selecionar todos" "Selecionar %{name}"
check "calendar texts through gettext" has_gettext "$components/ui/data_input.ex" "Mês anterior" "Próximo mês" "janeiro" "dezembro" "%{month} de %{year}" \
    "%{weekday}, %{day} de %{month} de %{year}"
# pgettext("domingo", "D") has the same words, so has_gettext would not tell the name from the initial
check "names of the days of the calendar through gettext" bash -c '
    for day in domingo segunda-feira terça-feira quarta-feira quinta-feira sexta-feira sábado; do
        grep -qE "(^|[^a-z])gettext\(\"$day\"\)" "$0" || exit 1
    done' "$components/ui/data_input.ex"
check "upload, filter and rating texts through gettext" has_gettext "$components/ui/data_input.ex" \
    "Solte o arquivo aqui ou clique para escolher" "Enviado" "Remover %{name}" "Envio de %{name}" \
    "O arquivo é grande demais" "Este tipo de arquivo não é aceito" "Há arquivos demais" \
    "O envio falhou: tente de novo" "Todos" "%{star} de %{max}"
check "error summary texts through gettext" has_gettext "$components/ui/feedback.ex" \
    "Corrija %{count} campo para salvar" "Corrija %{count} campo para continuar" \
    "%{fields} precisa de atenção." "%{fields} precisam de atenção." "%{items} e %{last}"
check "navigation texts through gettext" has_gettext "$components/ui/navigation.ex" "Trilha" "Paginação" "Página anterior" "Página %{page}" "Próxima página"
check "bulk bar and modal texts through gettext" has_gettext "$components/ui/actions.ex" "%{count} item selecionado" "Limpar seleção" "Fechar"
check "loading, drawer, timeline and code texts through gettext" bash -c '
    grep -qF "gettext(\"Carregando\")" "$0/feedback.ex" && grep -qF "gettext(\"Fechar\")" "$0/layout.ex" &&
    grep -qF "gettext(\"concluído\")" "$0/data_display.ex" && grep -qF "gettext(\"pendente\")" "$0/data_display.ex" &&
    grep -qF "gettext(\"Código\")" "$0/mockup.ex"' "$components/ui"
check "no soft primary button in the pages and generator templates" bash -c '! grep -rq "btn-primary btn-soft" lib priv/templates'
check "no template placeholders in the code" bash -c '! grep -rqE "__APP[A-Z_]*__" lib dev test assets/css'
check "themes and fonts in theme.css, imported by app.css" bash -c "[[ \$(grep -c '^@plugin \"daisyui/packages/bundle/daisyui-theme\"' assets/css/theme.css) == 2 ]] && grep -q 'design-system:inicio' assets/css/app.css && grep -qx '@import \"./theme.css\";' assets/css/app.css && ! grep -q 'daisyui-theme' assets/css/app.css"
check "theme switcher follows the design system" bash -c "grep -q 'applyTheme(theme)' lib/${name}_web/components/layouts/root.html.heex && grep -qF '[[data-theme-mode=dark]_&]' lib/${name}_web/components/layouts.ex"
check "interface rules in AGENTS.md, with daisyUI as the base" bash -c 'grep -qx "## Interface" AGENTS.md && grep -q "DEVE ler design/DESIGN.md" AGENTS.md && ! grep -q "instead of using daisyUI" AGENTS.md'
check "prototype routes in dev and test" bash -c "grep -q 'live_session :prototypes do' lib/${name}_web/router.ex && grep -q ':prototypes, true' config/dev.exs && grep -q ':prototypes, true' config/test.exs && ! grep -q ':prototypes' config/prod.exs"
check "dev/ compiled in dev and test only" bash -c "grep -qF 'defp elixirc_paths(:dev), do: [\"lib\", \"dev\"]' mix.exs && grep -qF 'defp elixirc_paths(_), do: [\"lib\"]' mix.exs"
check "dev/ in live reload, Tailwind, formatter and Credo" bash -c "grep -qF '~r\"dev/' config/runtime.exs && grep -qx '@source \"../../dev\";' assets/css/app.css && grep -qF '{config,dev,lib,test}' .formatter.exs && grep -qF '\"dev/\"' .credo.exs"
check "AGENTS.md conventions and CLAUDE.md" bash -c 'grep -q "^## Development environment (Docker)" AGENTS.md && grep -qx "@AGENTS.md" CLAUDE.md'
check "Docker names from the project name" bash -c "grep -qx APP_CONTAINER_NAME=${name}_app .env && grep -qx APP_IMAGE_NAME=${name}_app .env"
check ".env ignored, .env.example created" bash -c 'grep -qx ".env" .gitignore && test -f .env.example'
check "local secrets ignored" git check-ignore -q config/dev.secret.exs
check "rotated logs ignored" git check-ignore -q app.log.1
check "ElixirLS state ignored" git check-ignore -q .elixir_ls/cache
check "host ports reserved for this run" bash -c 'grep -qx "APP_HOST_PORT=$1" .env && { ! grep -q "^DB_HOST_PORT=" .env || grep -qx "DB_HOST_PORT=$2" .env; }' _ "$app_port" "$db_port"
check "port registered once, at the project folder" bash -c 'test "$(wc -l < "$1")" -eq 1 && grep -qxE "$2" "$1"' _ "$XDG_CONFIG_HOME/phx_dev_env/projects" "${name}	${APP_HOST_PORT}	([0-9]+|-)	${project}"
check "docker-compose.yaml is valid" docker compose config -q
check "CI workflow" test -f .github/workflows/ci.yml
check "CI workflow passes actionlint" docker run --rm -v "$PWD:/repo" -w /repo rhysd/actionlint:1.7.12 -no-color
check "production and development Dockerfiles" bash -c 'test -f Dockerfile && test -f Dockerfile.dev && test -x rel/overlays/bin/server'
check "git repository starts on main" bash -c '[[ $(git symbolic-ref HEAD) == refs/heads/main ]]'
check "commit hook enabled" bash -c '[[ $(git config core.hooksPath) == .githooks && -x .githooks/commit-msg ]]'
check "commit hook accepts a valid message" bash -c 'printf "✨ feat(accounts): add login\n" > msg.tmp && .githooks/commit-msg msg.tmp'
check "commit hook rejects an invalid message" bash -c 'printf "add login\n" > msg.tmp && ! .githooks/commit-msg msg.tmp'
rm -f msg.tmp

if [[ "$use_ecto" == y ]]; then
    check "database service" bash -c "docker compose config --services | grep -qx db_service"
    check "database names" bash -c "grep -qx DB_CONTAINER_NAME=${name}_db .env && grep -qx POSTGRES_DB=${name}_dev .env"
    check "database host in config" grep -q 'hostname: "db_service"' config/dev.exs config/test.exs
    check "database service in the CI" grep -q 'db_service:' .github/workflows/ci.yml
    check "Dependabot updates the Postgres image" grep -q 'package-ecosystem: docker-compose' .github/dependabot.yml
    check "Ecto.Repo callbacks hint in AGENTS.md" grep -q "Ecto.Repo functions are callbacks" AGENTS.md
    check "amounts in reais with a type of the app, said in AGENTS.md" bash -c 'test -f "test/$0/money_test.exs" && grep -q "^defmodule $1.Money do" "lib/$0/money.ex" && grep -qF "field :price, $1.Money" AGENTS.md' "$name" "$module"
else
    check "no database service" bash -c "! docker compose config --services | grep -qx db_service"
    check "no database variables" bash -c '! grep -qE "POSTGRES|DATABASE_URL|DB_" .env'
    check "no database in the CI" bash -c '! grep -q "db_service" .github/workflows/ci.yml'
    check "no Postgres in Dependabot" bash -c '! grep -q "docker-compose" .github/dependabot.yml'
    check "no type of amounts without Ecto" bash -c '[[ ! -e lib/$0/money.ex && ! -e test/$0/money_test.exs ]] && ! grep -qF ".Money" AGENTS.md' "$name"
    check "no database rules in AGENTS.md" bash -c '! grep -q "The database host is" AGENTS.md && ! grep -q "Ecto.Repo functions" AGENTS.md'
fi

if [[ "$use_auth" == y ]]; then
    check "authentication generated" test -f "lib/${name}/accounts.ex"
    check "authentication rules in AGENTS.md" grep -q "Authentication was generated" AGENTS.md
    check "no note about adding authentication in AGENTS.md" bash -c '! grep -q "created without authentication" AGENTS.md'
    check "log in, sign up and confirmation without header, unless signed in" bash -c "cd lib/${name}_web/live/user_live && grep -qF 'header={false}' registration.ex && grep -qF 'header={!!@current_scope}' login.ex && grep -qF 'header={!!@current_scope}' confirmation.ex && ! grep -qF 'header={' settings.ex"
    check "account menu hidden on a page without header" grep -qF '[body:has([data-no-header])_&]:hidden' "lib/${name}_web/components/layouts/root.html.heex"
    check "login screen in Portuguese and in the pattern" bash -c "grep -q 'Entrar e continuar conectado' lib/${name}_web/live/user_live/login.ex && grep -q '<.logo' lib/${name}_web/live/user_live/login.ex && grep -q ':login_error, gettext(\"E-mail ou senha incorretos.\")' lib/${name}_web/controllers/user_session_controller.ex"
    check "registration screen in Portuguese and in the pattern" bash -c "grep -q '<.logo' lib/${name}_web/live/user_live/registration.ex && grep -q 'Já tem conta?' lib/${name}_web/live/user_live/registration.ex"
    # the blank e-mail of the link is covered by a test that run.sh adds to login_test.exs
    check "log in and sign up leave the validation to the server" bash -c "cd lib/${name}_web/live/user_live && [[ \$(grep -c novalidate login.ex) == 2 ]] && grep -q novalidate registration.ex && grep -qF 'magic_form: form' login.ex"
    check "confirmation screen in Portuguese and in the pattern" bash -c "grep -q '<.logo' lib/${name}_web/live/user_live/confirmation.ex && grep -q 'Confirmar e ficar conectado' lib/${name}_web/live/user_live/confirmation.ex && grep -q 'O link é inválido ou expirou.' lib/${name}_web/live/user_live/confirmation.ex"
    check "account settings screen in Portuguese" has_gettext "lib/${name}_web/live/user_live/settings.ex" \
        'Configurações' 'Trocar e-mail' 'Salvar senha' 'E-mail trocado.' \
        'Enviamos ao novo endereço um link para confirmar a troca.' \
        'O link para trocar o e-mail é inválido ou expirou.'
    check "log in texts of phx.gen.auth through gettext" has_gettext "lib/${name}_web/live/user_live/login.ex" \
        'Entrar e continuar conectado' 'Não tem conta?' \
        'Se o e-mail tiver uma conta, as instruções para entrar chegam em instantes.'
    check "sign up texts of phx.gen.auth through gettext" has_gettext "lib/${name}_web/live/user_live/registration.ex" \
        'Criar conta' 'Já tem conta?' 'Enviamos um e-mail para %{email}: abra-o para confirmar a conta.'
    check "confirmation texts of phx.gen.auth through gettext" has_gettext "lib/${name}_web/live/user_live/confirmation.ex" \
        'Confirmar e ficar conectado' 'O link é inválido ou expirou.'
    check "no attribute or flash of phx.gen.auth outside gettext" bash -c \
        '! grep -rnE "(label|title|phx-disable-with)=\"|put_flash\([^)]*, \"" "$@"' _ "lib/${name}_web/live/user_live" \
        "lib/${name}_web/controllers/user_session_controller.ex" "lib/${name}_web/user_auth.ex"
    check "session messages of phx.gen.auth in Portuguese" has_gettext "lib/${name}_web/controllers/user_session_controller.ex" \
        'Conta confirmada.' 'Que bom ter você de volta!' 'O link é inválido ou expirou.' 'Senha trocada.' 'Você saiu da conta.'
    check "log in required messages of phx.gen.auth in Portuguese" has_gettext "lib/${name}_web/user_auth.ex" \
        'Entre na sua conta para acessar esta página.' 'Confirme sua identidade para acessar esta página.'
    # only the end of the e-mail error, so a rewording of its start does not fail the check
    check "user errors of phx.gen.auth in Portuguese" has_texts "lib/${name}/accounts/user.ex" \
        'não ter espaços"' '"não mudou"' '"não corresponde à senha"'
    # no generated test reads the subject or the text of the e-mails
    check "account e-mails of phx.gen.auth in Portuguese" has_gettext "lib/${name}/accounts/user_notifier.ex" \
        'Olá, %{email}.' 'Confirme a troca de e-mail' 'Seu link para entrar' 'Confirme sua conta' \
        'Para trocar o e-mail da sua conta, abra o endereço abaixo:' 'Se você não pediu essa troca, ignore este e-mail.' \
        'Para entrar na sua conta, abra o endereço abaixo:' 'Se você não pediu este link, ignore este e-mail.' \
        'Para confirmar sua conta, abra o endereço abaixo:' 'Se você não criou uma conta, ignore este e-mail.'
    check "no English in the account e-mails" bash -c '! grep -qE "Hi #|You can |If you didn|instructions\"" "$1"' \
        _ "lib/${name}/accounts/user_notifier.ex"
    check "sender of the account e-mails from MAIL_FROM" grep -qF 'System.get_env("MAIL_FROM", "contact@example.com")' \
        "lib/${name}/accounts/user_notifier.ex"
    check "README says how to send the account e-mails in production" bash -c \
        "grep -qF -- '-e MAIL_FROM=' README.md && grep -q 'adapter do Swoosh' README.md"
    # no generated test reads these links
    check "account menu of phx.gen.auth in Portuguese" has_texts "lib/${name}_web/components/layouts/root.html.heex" \
        'gettext("Configurações")' 'gettext("Sair")' 'gettext("Criar conta")' 'gettext("Entrar")'
else
    check "no authentication" test ! -e "lib/${name}/accounts.ex"
    check "no note about the account e-mails in README" bash -c '! grep -qE "MAIL_FROM|adapter do Swoosh" README.md'
    check "no authentication rules in AGENTS.md" bash -c '! grep -q "Authentication was generated" AGENTS.md'
    check "how to add authentication later in AGENTS.md" grep -q "created without authentication" AGENTS.md
fi

# suggestions of optional skills, with a home folder where no skill is installed
check "skill suggestion hooks" bash -c 'python3 -m json.tool .claude/settings.json && grep -q "scripts/skill-signals.sh hook" .claude/settings.json && grep -q "scripts/skill-signals.sh compacted" .claude/settings.json'
export SIGNALS="env HOME=$work/no-skills CLAUDE_CONFIG_DIR= CLAUDE_PROJECT_DIR=. scripts/skill-signals.sh"
cp docs/ui/screens.md "$work/screens.md"
if [[ "$use_auth" == y ]]; then
    check "LGPD skills suggested for the users table" bash -c '$SIGNALS | grep -q "^lgpd-skills | personal data columns: email"'
else
    check "no skill suggested for a new project" bash -c '[[ -z $($SIGNALS) ]]'
fi
printf '\n## Lista\n\n- Status: specified\n' >>docs/ui/screens.md
check "skill suggested for a specified screen" bash -c '$SIGNALS | grep -q "^modern-web-guidance | screens to build or review: 1 "'
echo "modern-web-guidance never" >.claude/skill-suggestions
check "a refused skill is not suggested again" bash -c '! $SIGNALS | grep -q "^modern-web-guidance"'
echo "lgpd-skills never" >.claude/skill-suggestions
check "the session start hook speaks once a week" bash -c '[[ -n $($SIGNALS hook) && -z $($SIGNALS hook) ]]'
rm -f .claude/skill-suggestions .claude/skill-suggestions.shown
cp "$work/screens.md" docs/ui/screens.md

# a sample prototype, so mix precommit compiles, checks and renders a real one
cat > "dev/${name}_web/prototypes/sample_live.ex" <<EOF
defmodule ${module}Web.Prototypes.SampleLive do
  use ${module}Web.Prototypes,
    name: "Sample",
    states: ~w(filled empty),
    variants: ~w(compact wide)

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <p :if={@state == "filled"}>Filled, {@variant}</p>
      <p :if={@state == "empty"}>Empty</p>
    </Layouts.app>
    <.toolbar prototype={@prototype} />
    """
  end
end
EOF
sed -i 's|^\(        live "/prototypes/frame", FrameLive\)$|\1\n        live "/prototypes/sample", SampleLive|' "lib/${name}_web/router.ex"
check "sample prototype routed" grep -q 'live "/prototypes/sample", SampleLive' "lib/${name}_web/router.ex"

printf "\n== mix setup and mix precommit\n"
docker compose up -d
in_app mix setup
check "dev container runs the Elixir and OTP of the production Dockerfile" bash -c '
    elixir=$(sed -nE "s/^ARG ELIXIR_VERSION=\"?([^\"]+)\"?$/\1/p" Dockerfile)
    otp=$(sed -nE "s/^ARG OTP_VERSION=\"?([^\"]+)\"?$/\1/p" Dockerfile)
    docker compose exec -T app_service elixir --version | grep -q "^Elixir $elixir " &&
    [[ $(docker compose exec -T app_service sh -c "cat \$(erl -noshell -eval \"io:put_chars(code:root_dir()), halt().\")/releases/*/OTP_VERSION") == "$otp" ]]'
# a resource from mix phx.gen.live and one from mix phx.gen.html (Lucide and pt_BR generator
# templates), checked by mix precommit
if [[ "$use_ecto" == y ]]; then
    # short names: the generators of Phoenix write on one line what mix format breaks when it is
    # long, as the calls with the scope of --auth and the form in the edit page of phx.gen.html
    in_app mix phx.gen.live Shop Item items name:string vip:boolean kind:enum:simple:kit tags:array:string
    # the version of a migration is the time to the second: two equal ones stop ecto.migrate
    sleep 1
    # in another context, as phx.gen asks before writing into one that exists
    in_app mix phx.gen.html Store Brand brands name:string vip:boolean kind:enum:simple:kit tags:array:string
    # arrays that have no options (the date ones), with and without one that has them: in resources
    # of their own, as their lists would make the lines of the ones above too long for mix format
    sleep 1
    in_app mix phx.gen.live Log Entry entries name:string tags:array:string days:array:date price:decimal
    sleep 1
    in_app mix phx.gen.html Diary Note notes name:string days:array:date price:decimal
    # only lists: with one that has options, the pages and their tests take it; with none, the
    # generators refuse the resource
    sleep 1
    in_app mix phx.gen.live Stock Tag tags tags:array:string days:array:date
    refused() { # mix task, arguments
        local output
        output=$(in_app mix "$@" 2>&1) && return 1
        grep -q "is a list without options" <<<"$output"
    }
    for task in phx.gen.live phx.gen.html phx.gen.json phx.gen.context; do
        check "$task refuses a resource with only lists without options" \
            refused "$task" Void Blank blanks days:array:date
    done
    check "phx.gen.context --no-schema refuses it too" \
        refused phx.gen.context Void Blank blanks days:array:date --no-schema
    check "a refused resource leaves no file" bash -c \
        '[[ ! -e lib/$0/void && ! -e lib/$0/void.ex && ! -e lib/$0_web/live/blank_live && ! -e lib/$0_web/controllers/blank_controller.ex && ! -e lib/$0_web/controllers/blank_json.ex ]] && ! compgen -G "priv/repo/migrations/*_create_blanks.exs"' "$name"
    # the dev database too: Phoenix.Ecto.CheckRepoStatus fails every page with a pending migration
    in_app mix ecto.migrate
    # with --auth the generators scope the resources to the user: their routes go where a log in
    # is required, in the live_session of the account settings and next to its password route
    if [[ "$use_auth" == y ]]; then
        live_after='live "/users/settings", UserLive.Settings, :edit'
        html_after='post "/users/update-password", UserSessionController, :update_password'
    else
        live_after='get "/", PageController, :home'
        html_after=$live_after
    fi
    # \1 is the indentation of the line before: mix format must find nothing to change
    sed -i -E "s|^( *)$live_after\$|&\n\n\1live \"/items\", ItemLive.Index, :index\n\1live \"/items/new\", ItemLive.Form, :new\n\1live \"/items/:id\", ItemLive.Show, :show\n\1live \"/items/:id/edit\", ItemLive.Form, :edit\n\1live \"/entries\", EntryLive.Index, :index\n\1live \"/entries/new\", EntryLive.Form, :new\n\1live \"/entries/:id\", EntryLive.Show, :show\n\1live \"/entries/:id/edit\", EntryLive.Form, :edit\n\1live \"/tags\", TagLive.Index, :index\n\1live \"/tags/new\", TagLive.Form, :new\n\1live \"/tags/:id\", TagLive.Show, :show\n\1live \"/tags/:id/edit\", TagLive.Form, :edit|" "lib/${name}_web/router.ex"
    sed -i -E "s|^( *)$html_after\$|&\n\1resources \"/brands\", BrandController\n\1resources \"/notes\", NoteController|" "lib/${name}_web/router.ex"
    check "select of the generated form in Portuguese" has_gettext "lib/${name}_web/live/item_live/form.ex" \
        "Escolha uma opção" "Opção 1" "Opção 2"
    item_live="lib/${name}_web/live/item_live"
    check "list of phx.gen.live through gettext" has_gettext "$item_live/index.ex" \
        "Items" "Adicionar item" "Ver" "Editar" "Registro excluído." "Nenhum registro ainda" \
        "Os registros aparecem aqui assim que o primeiro for criado." "Adicionar o primeiro registro" \
        "Name" "Kind" "Tags"
    check "form of phx.gen.live through gettext" has_gettext "$item_live/form.ex" \
        "Preencha os campos e salve." "Salvando…" "Salvar item" "Cancelar" "Editar item" \
        "Adicionar item" "Registro criado." "Registro salvo." "Name" "Kind" "Tags"
    check "show page of phx.gen.live through gettext" has_gettext "$item_live/show.ex" \
        "Dados deste registro." "Editar item" "Detalhes de item" "Name" "Kind" "Tags"
    # the columns, items and labels made from the names given to mix phx.gen.html
    for page in index show brand_form; do
        check "field names of $page of phx.gen.html through gettext" \
            has_gettext "lib/${name}_web/controllers/brand_html/$page.html.heex" "Name" "Kind"
    done
    # a boolean and an enum come out in words (templates/generators/field_values.eex)
    brand_html="lib/${name}_web/controllers/brand_html"
    for page in "$item_live/index.ex" "$item_live/show.ex" "$brand_html"/{index,show}.html.heex; do
        check "values of a boolean and of an enum through gettext in ${page#lib/"${name}"_web/}" \
            has_gettext "$page" "Sim" "Não" "Simple" "Kit"
    done
    # and the items of an array separated by commas, with the texts of the options of the select
    for page in "$item_live/index.ex" "$item_live/show.ex" "$brand_html"/{index,show}.html.heex; do
        check "items of an array separated by commas in ${page#lib/"${name}"_web/}" \
            grep -qE 'Enum\.map_join\(List\.wrap\(@?(item|brand)\.tags\), ", ", fn' "$page"
        check "options of the array through gettext in ${page#lib/"${name}"_web/}" \
            has_gettext "$page" "Opção 1" "Opção 2"
    done
    for page in "$item_live/form.ex" "$brand_html/brand_form.html.heex"; do
        check "options of the enum through gettext in ${page#lib/"${name}"_web/}" \
            has_gettext "$page" "Simple" "Kit"
    done
    # only --auth writes it in the page: the template has it in both modes
    check "notice of a record deleted elsewhere through gettext" \
        has_gettext priv/templates/phx.gen.live/show.ex.eex "Este registro foi excluído."
    # a list of dates has no options: no empty select in the forms, and the value is not required
    for page in "lib/${name}_web/live/entry_live/form.ex" "lib/${name}_web/controllers/note_html/note_form.html.heex"; do
        check "no input for a list without options in ${page#lib/"${name}"_web/}" \
            bash -c 'grep -qF "\"Days\" has no input" "$1" && ! grep -qF "options={[]}" "$1"' _ "$page"
    done
    for page in "lib/${name}_web/live/entry_live/"{index,show}.ex "lib/${name}_web/controllers/note_html/"{index,show}.html.heex; do
        check "a decimal written with a comma in ${page#lib/"${name}"_web/}" \
            grep -qE 'Decimal\.to_string\(@?(entry|note)\.price, :normal\)' "$page"
    done
    check "phx.gen.html resource routed" grep -q 'resources "/brands", BrandController' "lib/${name}_web/router.ex"
    check "phx.gen.live resource routed" grep -q 'live "/items", ItemLive.Index, :index' "lib/${name}_web/router.ex"
    check "the show pages are titled by the first text field" bash -c "grep -qF '<:item>{@item.name}</:item>' lib/${name}_web/live/item_live/show.ex && grep -qF '<:item>{@brand.name}</:item>' lib/${name}_web/controllers/brand_html/show.html.heex"
fi
# stage everything, so the changes made by mix precommit show up in git diff
git add -A
in_app mix precommit
# the CI checks that mix precommit fixes instead of failing on
in_app sh -c "MIX_ENV=test mix format --check-formatted && MIX_ENV=test mix deps.unlock --check-unused"
check "files unchanged by mix precommit (generated code formatted)" git diff --quiet

# dates and times come out as in Brazil, not in ISO, and the floats and the lists of numbers with a
# comma. In resources of their own, after the check of
# the format: with these fields, lines that Phoenix writes in the schema and in the tests pass the
# width of mix format
if [[ "$use_ecto" == y ]]; then
    dates="starts_on:date opens_at:time seen_at:utc_datetime"
    numbers="rating:float sizes:array:decimal weights:array:float"
    # shellcheck disable=SC2086 # one argument per field
    in_app mix phx.gen.live Agenda Slot slots $dates $numbers
    sleep 1
    # shellcheck disable=SC2086
    in_app mix phx.gen.html Front Visit visits $dates $numbers
    sed -i -E "s|^( *)$live_after\$|&\n\n\1live \"/slots\", SlotLive.Index, :index\n\1live \"/slots/new\", SlotLive.Form, :new\n\1live \"/slots/:id\", SlotLive.Show, :show\n\1live \"/slots/:id/edit\", SlotLive.Form, :edit|" "lib/${name}_web/router.ex"
    sed -i -E "s|^( *)$html_after\$|&\n\1resources \"/visits\", VisitController|" "lib/${name}_web/router.ex"
    in_app mix ecto.migrate
    slot_live="lib/${name}_web/live/slot_live"
    visit_html="lib/${name}_web/controllers/visit_html"
    for page in "$slot_live"/{index,show}.ex "$visit_html"/{index,show}.html.heex; do
        for field in 'starts_on, "%d/%m/%Y"' 'opens_at, "%H:%M"' 'seen_at, "%d/%m/%Y %H:%M"'; do
            check "${field%%,*} in the Brazilian format in ${page#lib/"${name}"_web/}" \
                grep -qE "Calendar\.strftime\(@?(slot|visit)\.$field\)" "$page"
        done
    done
    for page in "$slot_live"/{index,show}.ex "$visit_html"/{index,show}.html.heex; do
        check "a float written with a comma in ${page#lib/"${name}"_web/}" \
            grep -qE 'Decimal\.to_string\(Decimal\.from_float\(@?(slot|visit)\.rating\), :normal\)' "$page"
        for list in sizes weights; do
            check "numbers of $list separated by semicolons in ${page#lib/"${name}"_web/}" \
                grep -qE "Enum\.map_join\(List\.wrap\(@?(slot|visit)\.$list\), \"; \", fn number" "$page"
        done
    done
    check "generated pages with dates formatted" in_app sh -c \
        "MIX_ENV=test mix format --check-formatted '$slot_live/*.ex' '$visit_html/*.heex'"
    # the rest of what was generated, for a project kept by --keep
    in_app mix format
    check "tests of the resources with dates" in_app mix test \
        "test/${name}/agenda_test.exs" "test/${name}/front_test.exs" \
        "test/${name}_web/live/slot_live_test.exs" \
        "test/${name}_web/controllers/visit_controller_test.exs"
fi

# the Ecto errors that the errors.pot of phx.new leaves out: the messages that Ecto gives come out
# in Portuguese, and their translations survive mix gettext.merge
if [[ "$use_ecto" == y ]]; then
    ecto_errors='import Ecto.Changeset
number = validate_number(cast({%{}, %{n: :integer}}, %{n: 1}, [:n]), :n, not_equal_to: 1)
constraints = number |> foreign_key_constraint(:n, name: :fk) |> exclusion_constraint(:n, name: :ex)
errors = Keyword.values(number.errors) ++ for(c <- constraints.constraints, do: {c.error_message, []})
["deve ser diferente de 1", "entra em conflito com outro registro", "não existe"] =
  errors |> Enum.map(&'"$module"'Web.CoreComponents.translate_error/1) |> Enum.sort()'
    check "Ecto errors left out by phx.new in Portuguese" in_app mix run --no-start -e "$ecto_errors"
    check "mix gettext.merge keeps their translations" in_app sh -c 'rm -rf /tmp/gettext && cp -r priv/gettext /tmp/gettext && mix gettext.merge /tmp/gettext && for text in "não existe" "entra em conflito com outro registro" "deve ser diferente de %{number}"; do grep -qF "msgstr \"$text\"" /tmp/gettext/pt_BR/LC_MESSAGES/errors.po || exit 1; done'
fi

# a required list with nothing chosen: the select sends the field, and the schema refuses it
if [[ "$use_ecto" == y && "$use_auth" == n ]]; then
    empty_list="test/${name}_web/empty_list_test.exs"
    cat > "$empty_list" <<EOF
defmodule ${module}Web.EmptyListTest do
  use ${module}Web.ConnCase

  import Phoenix.LiveViewTest

  test "a required list with nothing chosen shows the error", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/items/new")
    form = form(view, "#item-form", item: %{name: "a", kind: "simple"})
    assert render_submit(form) =~ "não pode ficar em branco"
  end
end
EOF
    check "a required list with nothing chosen shows the error" in_app mix test "$empty_list"
    rm "$empty_list"
fi

# mix precommit refuses a screen with its own elements, component classes and colors
loose="lib/${name}_web/live/loose_live.ex"
mkdir -p "$(dirname "$loose")"
cat > "$loose" <<EOF
defmodule ${module}Web.LooseLive do
  use ${module}Web, :live_view

  @impl true
  def render(assigns) do
    ~H"""
    <!-- <form> in a comment is not a screen -->
    <Layouts.app flash={@flash}>
      <button class={["btn", "bg-red-500"]}>Salvar</button>
      <.link href="/" data-confirm="Sair?">Sair</.link>
      <span class="hover:text-secondary bg-secondary text-secondary-content">Oferta</span>
      <.text_link href="/" color="secondary">Ofertas</.text_link>
    </Layouts.app>
    """
  end
end
EOF
loose_prototype="dev/${name}_web/prototypes/loose_live.ex"
cat > "$loose_prototype" <<EOF
defmodule ${module}Web.Prototypes.LooseLive do
  use ${module}Web, :live_view

  @impl true
  def render(assigns) do
    ~H"""
    <button>Salvar</button>
    """
  end
end
EOF
# a secondary color too light to be read as text on the light theme, only for this run
cp assets/css/theme.css assets/css/theme.css.kept
sed -i 's/--color-secondary: [^;]*;/--color-secondary: oklch(80% 0.15 70);/' assets/css/theme.css
report=$(in_app mix test "test/${name}_web/interface_rules_test.exs" 2>&1) && refused=n || refused=y
mv assets/css/theme.css.kept assets/css/theme.css
check "the interface rules test fails on a loose screen" test "$refused" = y
for found in '<button> written by hand' 'class "btn"' 'class "bg-red-500"'; do
    check "the interface rules test reports: $found" grep -qF "loose_live.ex:9: $found" <<< "$report"
done
for found in '11: class "hover:text-secondary"' '12: <.text_link color="secondary">'; do
    check "the interface rules test reports a color that cannot be text: $found" grep -qF "loose_live.ex:$found" <<< "$report"
done
check "the interface rules test accepts the color as background" bash -c '! grep -qF -e "\"bg-secondary\"" -e "\"text-secondary-content\"" <<< "$1"' _ "$report"
check "the interface rules test refuses data-confirm" grep -qF "loose_live.ex:10: data-confirm" <<< "$report"
check "the interface rules test refuses a loose prototype" grep -qF "prototypes/loose_live.ex:7: <button> written by hand" <<< "$report"
check "the interface rules test ignores comments" bash -c '! grep -q "<form> written" <<< "$1"' _ "$report"
rm "$loose" "$loose_prototype"

printf "\n== Saving the design system\n"
save="alias ${module}Web.DesignSystem.{Model, Save}
root = File.cwd!()
{:ok, model} = Model.load(root)
{:ok, changes} = Save.plan(model, root)
:ok = Save.apply_changes(changes, root)
{:ok, saved} = Model.load(root)
{:ok, []} = Save.plan(saved, root)"
check "every text pair of the initial themes at 4.5:1 or more" docker compose exec -T app_service mix run --no-start -e \
    "{:ok, model} = ${module}Web.DesignSystem.Model.load(File.cwd!())
     [] = ${module}Web.DesignSystem.Model.failures(model)
     [] = ${module}Web.DesignSystem.Model.failures(model, false)"
git add -A
check "saves, compiles the CSS and saves again without changes" docker compose exec -T app_service mix run --no-start -e "$save"
check "writes the files for the AI" bash -c 'test -f design/tokens.json && test -f design/DESIGN.md && test -f design/DECISOES.md && test -f design/componentes/button.md && test -f design/padroes/lista-sem-resultado.md && test -f design/padroes/login.md && test -f design/padroes/modal-exclusao-ampla.md && test -f design/padroes/etapas-revisao.md && test -f design/padroes/sucesso.md'
check "keeps the interface rules of AGENTS.md as generated" git diff --quiet -- AGENTS.md assets/css/app.css

# the pages of the browser tests, added after the checks of the project as generated
in_browser=n
if command -v playwright-cli >/dev/null; then
    in_browser=y
    for page in row_focus bad_input calendar_keys choice_focus error_focus; do
        sed "s/__APP_WEB_MODULE__/${module}Web/g" "$work/e2e/${page}_live.ex" >"lib/${name}_web/live/${page}_live.ex"
    done
    sed -i -E 's|^( *)get "/", PageController, :home$|&\n\1live "/row-focus", RowFocusLive\n\1live "/bad-input", BadInputLive\n\1live "/calendar-keys", CalendarKeysLive\n\1live "/choice-focus", ChoiceFocusLive\n\1live "/error-focus", ErrorFocusLive|' "lib/${name}_web/router.ex"
fi

printf "\n== Server\n"
in_app sh -c "nohup mix phx.server > /tmp/server.log 2>&1 &"
url="http://localhost:$APP_HOST_PORT"
for _ in $(seq 60); do
    if curl -s -o /dev/null "$url"; then break; fi
    sleep 2
done
check "home page responds 200" bash -c "[[ \$(curl -s -o /dev/null -w '%{http_code}' $url) == 200 ]]"
check "home page in Portuguese, instead of the one of Phoenix" bash -c \
    "body=\$(curl -s $url) && grep -qF 'Esta página inicial ainda não tem conteúdo.' <<< \"\$body\" && ! grep -qF 'Peace of mind' <<< \"\$body\""
# the address logged by the endpoint is the one of the links in the emails
check "URLs built by the app use the port of the host" in_app grep -q "at $url\$" /tmp/server.log
# every inline script has the nonce of the response header and there are no inline handlers
csp_page_ok() {
    local headers body nonce
    headers=$(mktemp)
    body=$(mktemp)
    curl -sL -D "$headers" -o "$body" "$url$1"
    nonce=$(grep -i '^content-security-policy:' "$headers" | tail -1 | grep -oE "'nonce-[A-Za-z0-9_-]+'" | cut -d- -f2- | tr -d "'")
    [[ -n "$nonce" ]] \
        && ! grep -oE '<script[^>]*>' "$body" | grep -v ' src=' | grep -qv "nonce=\"$nonce\"" \
        && ! grep -qiE '<[^>]+[[:space:]]on[a-z]+=' "$body"
    local ok=$?
    rm -f "$headers" "$body"
    return $ok
}
check "CSP nonce on the home page" csp_page_ok /
check "CSP nonce on the LiveDashboard" csp_page_ok /dev/dashboard
check "CSP nonce on the mailbox preview" csp_page_ok /dev/mailbox
check "CSP without unsafe-inline scripts" bash -c "! curl -sI $url | grep -i '^content-security-policy:' | grep -q \"script-src[^;]*unsafe-inline\""
check "app.css has the Lucide icons" bash -c "curl -s $url/assets/css/app.css | grep -q 'lucide-'"
check "app.css has the fonts" bash -c "curl -s $url/assets/css/app.css | grep -q 'figtree-latin-wght-normal.woff2'"
check "app.css keeps the focus above the flash" bash -c "curl -s $url/assets/css/app.css | grep -q 'scroll-padding-bottom: calc(11.5rem'"
check "the prototype toolbar raises that room with the flash" bash -c "curl -s $url/assets/css/app.css | grep -q -- '--flash-lift: 5rem'"
check "the focus scrolls above the prototype toolbar without a flash" bash -c "curl -s $url/assets/css/app.css | grep -qF 'scroll-pb-20'"
check "the design system keeps the room of the flash in its main area, on a short screen too" bash -c "curl -s $url/design-system | grep -A2 -F '@media (min-width: 64rem) {' | grep -qF '#main-content { scroll-padding-bottom: 11.5rem; }'"
check "fonts are served" bash -c "for f in figtree-latin-wght-normal figtree-latin-wght-italic poppins-latin-{400,500,600,700}-{normal,italic}; do [[ \$(curl -s -o /dev/null -w '%{http_code}' $url/fonts/\$f.woff2) == 200 ]] || exit 1; done"
check "prototypes index lists the sample" bash -c "curl -s $url/dev/prototypes | grep -q 'Sample'"
check "CSP nonce on the prototypes index" csp_page_ok /dev/prototypes
check "CSP nonce on a prototype state" csp_page_ok "/dev/prototypes/sample?state=empty&v=wide"
check "CSP nonce on the prototype frames" csp_page_ok "/dev/prototypes/frame?path=/dev/prototypes/sample"
check "design system page responds 200" bash -c "curl -s $url/design-system | grep -q 'Salvar'"
check "CSP nonce on the design system page" csp_page_ok /design-system
check "the design system ends its main area above an open flash" bash -c "curl -s $url/design-system | grep -qF '#main-content > div { padding-bottom: 11.5rem; }'"
check "the design system leaves room for an open flash below lg too" bash -c "curl -s $url/design-system | grep -A2 -F '@media (width < 64rem) {' | grep -qF '#main-content > div { padding-bottom: 5rem; }'"
check "the design system ends a section above an open flash on a short wide screen" bash -c "curl -s $url/design-system | grep -A4 -F '@media (min-width: 64rem) {' | grep -qF '#main-content > div { padding-bottom: 5rem; }'"
check "preview of the design system" bash -c "curl -s $url/design-system/preview/login | grep -q 'login-form'"
check "CSP nonce on the preview" csp_page_ok /design-system/preview/painel
check "Phoenix logo while the project has none" bash -c "[[ \$(curl -s -o /dev/null -w '%{http_code}' $url/images/phoenix-logo.svg) == 200 ]]"
# read from the installed daisyUI: fails when it moves or changes its themes file
check "daisyUI themes listed on the design system page" bash -c "curl -s $url/design-system | grep -q 'phx-value-name=\"synthwave\"'"
check "app.css has the preview classes" bash -c "curl -s $url/assets/css/app.css | grep -q 'translateZ(0)'"
check "app.css has the icons of the design system page" bash -c "curl -s $url/assets/css/app.css | grep -q 'lucide-square-round-corner'"
check "app.css has the prototype classes" bash -c "curl -s $url/assets/css/app.css | grep -q 'origin-top-left'"
# the pages of the generated resources, as the browser gets them
if [[ "$use_ecto" == y && "$use_auth" == n ]]; then
    generated_pages_in_portuguese() {
        local pages text
        pages=$(curl -s "$url/items" "$url/items/new" "$url/brands" "$url/brands/new")
        for text in 'Adicionar item' 'Salvar item' 'Adicionar brand' 'Salvar brand' \
            'Escolha uma opção' 'Sem conexão com a internet'; do
            grep -qF "$text" <<< "$pages" || return 1
        done
        ! grep -qE 'Listing |Choose a value|Use this form|Attempting to|find the internet|>Actions<|"close"' \
            <<< "$pages"
    }
    check "generated pages served in Portuguese" generated_pages_in_portuguese
fi
if [[ "$use_auth" == y ]]; then
    check "log in page responds 200" bash -c "[[ \$(curl -s -o /dev/null -w '%{http_code}' $url/users/log-in) == 200 ]]"
    check "CSP nonce on the log in page" csp_page_ok /users/log-in
    served_without_header() {
        local path page
        for path in log-in register; do
            page=$(curl -s "$url/users/$path")
            grep -qE '<main [^>]*id="main-content" data-no-header' <<< "$page" && ! grep -qE '<header[ >]' <<< "$page" || return 1
        done
        curl -s "$url/assets/css/app.css" | grep -q 'data-no-header'
    }
    check "log in and sign up served without header, with the CSS that hides the menu" served_without_header
fi

# each generated screen has a title of its own, shown in its tab
tab_title() { curl -s "$url$1" | grep -qF "$2 · $module"; } # path, title
check "tab title of the home page" tab_title / 'Início'
if [[ "$use_ecto" == y ]]; then
    check "tab titles of the screens of phx.gen.html" bash -c \
        "[[ \$(grep -c 'conn = assign(conn, :page_title, gettext(' lib/${name}_web/controllers/brand_controller.ex) == 6 ]]"
    if [[ "$use_auth" == n ]]; then
        check "tab title of a list of phx.gen.html, as served" tab_title /brands 'Brands'
        check "tab title of a form of phx.gen.html, as served" tab_title /brands/new 'Adicionar brand'
    fi
fi
if [[ "$use_auth" == y ]]; then
    check "tab title of log in" tab_title /users/log-in 'Entrar'
    check "tab title of sign up" tab_title /users/register 'Criar conta'
    check "tab titles of confirmation and settings" bash -c "
        grep -qF ':page_title, gettext(\"Boas-vindas\"))' lib/${name}_web/live/user_live/confirmation.ex &&
        grep -qF ':page_title, gettext(\"Configurações\"))' lib/${name}_web/live/user_live/settings.ex"
fi

# one check per line of the report of a browser test, "ok|<case>" or "FAIL|<case>|<what was found>"
browser_test() { # script of templates/e2e, address of its page, prefix of its checks
    local report opened result scenario found
    browser_session="e2e-$id"
    # the output of a browser that opens is left out: only its error goes into the report
    report=$(cd "$work/e2e" && {
        opened=$(playwright-cli -s="$browser_session" open "$url/$2" 2>&1) || { printf '%s\n' "$opened"; false; }
    } && playwright-cli -s="$browser_session" --raw run-code --filename="$1" 2>&1) || true
    # the value comes out as a JSON string
    report=$(perl -pe 's/^"|"$//g; s/\\n/\n/g; s/\\"/"/g' <<< "$report")
    while IFS='|' read -r result scenario found; do
        [[ "$result" == ok || "$result" == FAIL ]] || continue
        check "$3, $scenario${found:+: $found}" test "$result" = ok
    done <<< "$report"
    # a browser that does not open, or a script that breaks, leaves no line of a case
    # from the top: the message of an error comes before the logs of the browser
    grep -qE '^(ok|FAIL)\|' <<< "$report" || printf "%s\n" "$report" | head -20
    check "the browser test of $1 ran" grep -qE '^(ok|FAIL)\|' <<< "$report"
}

# where the focus goes after each kind of patch: the cases are named by the fix they cover
printf "\n== Focus in the browser\n"
if [[ "$in_browser" == y ]]; then
    browser_test row_focus.js row-focus focus
else
    printf "  skip  row_focus.js: playwright-cli is not installed\n"
fi

printf "\n== Forms in the browser\n"
if [[ "$in_browser" == y ]]; then
    browser_test bad_input.js bad-input form
else
    printf "  skip  bad_input.js: playwright-cli is not installed\n"
fi

printf "\n== Calendar in the browser\n"
if [[ "$in_browser" == y ]]; then
    browser_test calendar_keys.js calendar-keys calendar
else
    printf "  skip  calendar_keys.js: playwright-cli is not installed\n"
fi

printf "\n== Radios and checkboxes in the browser\n"
if [[ "$in_browser" == y ]]; then
    browser_test choice_focus.js choice-focus choice
else
    printf "  skip  choice_focus.js: playwright-cli is not installed\n"
fi

printf "\n== Error summary in the browser\n"
if [[ "$in_browser" == y ]]; then
    browser_test error_focus.js error-focus summary
else
    printf "  skip  error_focus.js: playwright-cli is not installed\n"
fi

# the pages of the browser tests leave the project: one kept by --keep has to pass mix precommit,
# and they stay out of the release
rm -f "lib/${name}_web/live/row_focus_live.ex" "lib/${name}_web/live/bad_input_live.ex" \
    "lib/${name}_web/live/calendar_keys_live.ex" "lib/${name}_web/live/choice_focus_live.ex" \
    "lib/${name}_web/live/error_focus_live.ex"
sed -i -E '/(RowFocus|BadInput|CalendarKeys|ChoiceFocus|ErrorFocus)Live/d' "lib/${name}_web/router.ex"

if [[ "$build_release" == y ]]; then
    printf "\n== Production image\n"
    docker build -t "${name}_release" .
    check "release boots its runtime config" docker run --rm \
        -e SECRET_KEY_BASE="$(printf 'x%.0s' $(seq 64))" \
        -e DATABASE_URL=ecto://user:password@localhost/db -e PHX_HOST=localhost \
        "${name}_release" "/app/bin/${name}" eval 'IO.puts(:ok)'
    check "no prototypes or design system page in the release" docker run --rm --entrypoint sh "${name}_release" -c \
        "ls /app/lib/${name}-*/ebin | grep -q Router && ! ls /app/lib/${name}-*/ebin | grep -qE 'Prototypes|DesignSystem'"
fi

printf "\n"
if ((failures > 0)); then
    printf "%s check(s) failed.\n" "$failures"
    exit 1
fi
printf "All checks passed.\n"
