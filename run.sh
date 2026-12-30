#!/bin/bash

usage() {
    cat <<'EOF'
Usage: ./run.sh [options]

Creates a Phoenix project in this folder. Options not given are asked interactively.

  --name NAME          project name (lowercase letters, numbers and underscores)
  --ecto, --no-ecto    use Ecto and PostgreSQL (default: yes)
  --uuid, --no-uuid    use UUID primary keys, --binary-id (default: yes)
  --auth, --no-auth    generate authentication with mix phx.gen.auth (default: no; requires Ecto)
  -h, --help           show this help
EOF
}

project_name=""
use_ecto=""
use_uuid=""
use_auth=""
while (($#)); do
    case $1 in
        --name)
            if (($# < 2)); then usage; exit 1; fi
            project_name=$2
            shift
            ;;
        --name=*) project_name=${1#*=} ;;
        --ecto) use_ecto=y ;;
        --no-ecto) use_ecto=n ;;
        --uuid) use_uuid=y ;;
        --no-uuid) use_uuid=n ;;
        --auth) use_auth=y ;;
        --no-auth) use_auth=n ;;
        -h | --help) usage; exit 0 ;;
        *) printf "Unknown option: %s\n\n" "$1"; usage; exit 1 ;;
    esac
    shift
done

# stop at the first failing command, before the template is removed
set -eE
# git clean needs -x: the .gitignore copied from the Phoenix project ignores deps/ and _build/
restore_hint="The template folder may be partially changed. To restore it and try again
(this also discards your changes to .env and deletes every untracked file):
  git checkout -- .
  git clean -ndx   # lists what will be deleted
  git clean -fdx"
trap 'printf "\nrun.sh failed at line %s.\n%s\n" "$LINENO" "$restore_hint" >&2' ERR
# 1 once the template folder has been changed: from then on, errors show the restore hint
changed=0

die() {
    printf "%s\n" "$1" >&2
    if ((changed)); then printf "\n%s\n" "$restore_hint" >&2; fi
    exit 1
}

# prints y or n; $1 is the question, $2 the default answer
ask_yes_no() {
    local answer
    read -r -p "$1 " answer
    if [[ "${answer:-$2}" =~ ^[Yy] ]]; then echo y; else echo n; fi
}

[[ "$(uname -s)" == Linux ]] || die "run.sh requires Linux or WSL2 (it uses GNU sed and ss)."

source .env

# the credentials go unescaped into sed expressions, Elixir strings and DATABASE_URL
for credential in "$POSTGRES_USER" "$POSTGRES_PASSWORD"; do
    [[ "$credential" =~ ^[A-Za-z0-9_.-]+$ ]] \
        || die "POSTGRES_USER and POSTGRES_PASSWORD in .env accept only letters, numbers, _, . and -."
done

# the template version this project comes from (e2e.sh copies the folder without .git and
# passes it in PHX_DEV_ENV_COMMIT)
if [[ -n "${PHX_DEV_ENV_COMMIT:-}" ]]; then
    template_commit=$PHX_DEV_ENV_COMMIT
elif template_commit=$(git rev-parse --short HEAD 2>/dev/null); then
    # .env is meant to be edited; other changes mean an unreleased template
    git diff --quiet HEAD -- . ':!.env' || template_commit+="-dirty"
else
    template_commit=unknown
fi
# read before Dockerfile.dev is replaced by the project's one
phx_version=$(sed -nE 's/^ARG PHX_VERSION=(.*)/\1/p' Dockerfile.dev)

# run the container with the host user, so generated files are owned by you
sed -i "s/HOST_UID=.*/HOST_UID=$(id -u)/" .env
sed -i "s/HOST_GID=.*/HOST_GID=$(id -g)/" .env

# check Docker installation
if command -v docker >/dev/null && docker compose version >/dev/null 2>&1; then
    printf "Docker is already installed...\n"
else
    # docker.sh uses Docker's Ubuntu repository
    if ! grep -qx 'ID=ubuntu' /etc/os-release; then
        die "Docker is not installed. Install it (https://docs.docker.com/engine/install/) and run ./run.sh again."
    fi
    printf "Installing Docker...\n"
    bash docker.sh
    printf "Log out and log in again (to apply the docker group), then run ./run.sh again.\n"
    exit 0
fi

# make is optional on the host (the makefile also works from inside the container)
if ! command -v make >/dev/null; then
    printf "Warning: make is not installed. To use the make commands from the host, run: sudo apt install make\n"
fi

if [[ -z "$project_name" ]]; then
    read -r -p "What is the Project's Name? " project_name
fi
if [[ ! "$project_name" =~ ^[a-z][a-z0-9_]*$ ]]; then
    die "Invalid name: use lowercase letters, numbers and underscores (e.g. my_app)."
fi

# the current folder will be renamed to the project's name
new_project_path="$(dirname "$PWD")/$project_name"
if [[ -e "$new_project_path" ]]; then
    die "Folder $new_project_path already exists."
fi

[[ -n "$use_ecto" ]] || use_ecto=$(ask_yes_no "Do you want to use Ecto? [Y/n]" y)
[[ -n "$use_uuid" ]] || use_uuid=$(ask_yes_no "Do you want to use UUID? [Y/n]" y)
if [[ "$use_ecto" == n ]]; then
    [[ "$use_auth" != y ]] || die "Authentication (--auth) requires Ecto."
    use_auth=n
fi
[[ -n "$use_auth" ]] || use_auth=$(ask_yes_no "Do you want authentication (mix phx.gen.auth)? [y/N]" n)

# the inputs are valid: from here on the template folder changes
changed=1

# stop and remove any running services of this project
docker compose down --remove-orphans

# compose names the project after the folder: from here on use a name of this run alone, or a
# run.sh in another folder of the same name (a second clone) would remove the containers of this
# one. The name of the new project is not enough: a project of that name may exist elsewhere
export COMPOSE_PROJECT_NAME="${project_name}_run$$"
# whatever happens, leave no container, network or volume under that name. The new project has
# its own, named after its folder. The container of an interrupted "run --rm" may still be going
# away when "down" reaches its volume: try again
remove_run_resources() {
    local label="label=com.docker.compose.project=$COMPOSE_PROJECT_NAME"
    for _ in 1 2 3 4 5; do
        docker compose down -v --remove-orphans >/dev/null 2>&1 || true
        # "down -v" only removes the volumes the compose file still declares: without Ecto, the
        # database one left the file after compose had created it
        docker volume ls -q --filter "$label" | xargs -r docker volume rm >/dev/null 2>&1 || true
        [[ -n "$(docker volume ls -q --filter "$label"; docker network ls -q --filter "$label")" ]] || break
        sleep 1
    done
}
trap remove_run_resources EXIT

# unique Docker names per project, so several generated projects can run at the same time
APP_IMAGE_NAME="${project_name}_app"
APP_CONTAINER_NAME="${project_name}_app"
DB_CONTAINER_NAME="${project_name}_db"
sed -i "s/^APP_IMAGE_NAME=.*/APP_IMAGE_NAME=$APP_IMAGE_NAME/" .env
sed -i "s/^APP_CONTAINER_NAME=.*/APP_CONTAINER_NAME=$APP_CONTAINER_NAME/" .env
sed -i "s/^DB_CONTAINER_NAME=.*/DB_CONTAINER_NAME=$DB_CONTAINER_NAME/" .env

# host ports of the projects created by run.sh (one line per project:
# name, app port, database port, path), so stopped projects keep their ports
projects_registry="${XDG_CONFIG_HOME:-$HOME/.config}/phx_dev_env/projects"
# the path of this run's entry until the folder is renamed
template_path=$PWD

# runs started together take turns at the registry, so that each one sees the
# ports of the others before choosing its own
lock_registry() {
    mkdir -p "$(dirname "$projects_registry")"
    exec {registry_lock}>"$projects_registry.lock"
    flock "$registry_lock"
}

unlock_registry() {
    flock -u "$registry_lock"
    exec {registry_lock}>&-
}

# entries of the projects that still exist, except the one of this folder (of
# this run, or of one that failed here)
other_projects() {
    local name app_port db_port path
    [[ -f "$projects_registry" ]] || return 0
    while IFS=$'\t' read -r name app_port db_port path; do
        if [[ -d "$path" && "$path" != "$template_path" ]]; then
            printf "%s\t%s\t%s\t%s\n" "$name" "$app_port" "$db_port" "$path"
        fi
    done < "$projects_registry"
}

# call with the registry locked; $1 is the folder of the project now
register_ports() {
    {
        other_projects
        printf "%s\t%s\t%s\t%s\n" "$project_name" "$APP_HOST_PORT" "${DB_HOST_PORT:--}" "$1"
    } > "$projects_registry.tmp"
    mv "$projects_registry.tmp" "$projects_registry"
}

# first free host port from the default (e.g. 4001 if another project is using 4000)
free_port() {
    local port=$1
    while [[ -n "$(ss -ltnH "sport = :$port" 2>/dev/null)" || "$reserved_ports" == *" $port "* ]]; do
        port=$((port + 1))
    done
    echo "$port"
}

lock_registry
reserved_ports=" "
while IFS=$'\t' read -r _ app_port db_port _; do
    reserved_ports+="$app_port $db_port "
done < <(other_projects)
APP_HOST_PORT=$(free_port "$APP_HOST_PORT")
if [[ "$use_ecto" == y ]]; then
    DB_HOST_PORT=$(free_port "$DB_HOST_PORT")
else
    DB_HOST_PORT=
fi
register_ports "$template_path"
unlock_registry
sed -i -E "s/^APP_HOST_PORT=[0-9]+/APP_HOST_PORT=$APP_HOST_PORT/" .env

# (re)build the image with the host user's UID/GID
docker compose build app_service

phx_flags=""
if [[ "$use_uuid" == y ]]; then phx_flags+=" --binary-id"; fi
if [[ "$use_ecto" == n ]]; then phx_flags+=" --no-ecto"; fi

if ! docker compose run --rm --no-deps app_service sh -c "mix phx.new$phx_flags $project_name" \
   || [[ ! -d "$project_name" ]]; then
    die "Failed to create the Phoenix project."
fi

# replaces a text of a generated file, and stops if it is not there
swap() { # file, text, new text
    OLD=$2 NEW=$3 perl -0pi -e '$found += s/\Q$ENV{OLD}\E/$ENV{NEW}/g; END { exit !$found }' "$1" \
        || die "Could not find \"$2\" in $1."
}

# keep (y) or remove (n) the blocks between "<tag>:start" and "<tag>:end" marker lines
keep_blocks() {
    local tag=$1 keep=$2
    shift 2
    if [[ "$keep" == y ]]; then
        sed -i "/$tag:start/d; /$tag:end/d" "$@"
    else
        sed -i "/$tag:start/,/$tag:end/d" "$@"
    fi
}

# database settings only when using Ecto
keep_blocks db "$use_ecto" .env docker-compose.yaml makefile
if [[ "$use_ecto" == y ]]; then
    sed -i -E "s/^DB_HOST_PORT=[0-9]+/DB_HOST_PORT=$DB_HOST_PORT/" .env

    # changes POSTGRES_DB in .env file accordingly to project's name
    # Default name defined by Phoenix is like: project_name_dev
    sed -i "s/POSTGRES_DB=.*/POSTGRES_DB=${project_name}_dev/" .env

    # change hostname in config/dev.exs and config/test.exs
    # accordingly to postgres service name in docker-compose.yaml (defined as db_service)
    # and the database credentials accordingly to .env
    for env in dev test; do
        sed -i "s/hostname: .*/hostname: \"$POSTGRES_HOST\",/" "${project_name}/config/${env}.exs"
        sed -i "s/username: .*/username: \"$POSTGRES_USER\",/" "${project_name}/config/${env}.exs"
        sed -i "s/password: .*/password: \"$POSTGRES_PASSWORD\",/" "${project_name}/config/${env}.exs"
    done

    # change pool_size in config/dev.exs to 2
    sed -i "s/pool_size: .*/pool_size: 2/" "${project_name}/config/dev.exs"
fi

# change ip to local in config/dev.exs
sed -i "s/http: .*/http: [ip: {0, 0, 0, 0}, port: $APP_PORT],/" "${project_name}/config/dev.exs"

# phx.new initializes its own git repository; a new one is created at the end
rm -rf "${project_name}/.git"

# copy phoenix project files to current path, including hidden files
cp -R "${project_name}/." "$(pwd)"

# delete the original project folder
rm -rf "$project_name"

# keep .env out of git and provide a template for other developers
cp .env .env.example
printf "\n# environment variables\n.env\n" >> .gitignore
cat >> .gitignore <<'GITIGNORE'

# Local configuration and development data
/*.seed
/dev/dev.secret.exs
/config/*.secret.exs
/.elixir_ls/
/data/

# Logs and build artifacts
/*.log
/*.log.*
/log/
/logs/
/.eunit/
/ebin/
/*.app
/*.beam
/*.tar.gz
GITIGNORE

# project conventions for AI agents (Docker, commits, tests, UI and language)
app_module=$(sed -E 's/(^|_)([a-z0-9])/\U\2/g' <<< "$project_name")
cp templates/AGENTS.conventions.md conventions.md.tmp
keep_blocks db "$use_ecto" conventions.md.tmp
keep_blocks auth "$use_auth" conventions.md.tmp
# how to add authentication later, only in a project created without it
keep_blocks nologin "$([[ "$use_auth" == y ]] && echo n || echo y)" conventions.md.tmp
conventions=$(<conventions.md.tmp)
rm conventions.md.tmp
conventions=${conventions//__APP_CONTAINER__/$APP_CONTAINER_NAME}
conventions=${conventions//__APP_HOST_PORT__/$APP_HOST_PORT}
conventions=${conventions//__APP_MODULE__/$app_module}
conventions=${conventions//__APP__/$project_name}
export CONVENTIONS=${conventions//__APP_WEB__/lib/${project_name}_web}

# insert them at the top of AGENTS.md (generated by Phoenix), before the project guidelines
if [[ -f AGENTS.md ]] && grep -q "^## Project guidelines" AGENTS.md; then
    awk '/^## Project guidelines/ && !done { print ENVIRON["CONVENTIONS"] "\n"; done = 1 } { print }' \
        AGENTS.md > AGENTS.md.tmp && mv AGENTS.md.tmp AGENTS.md
else
    printf "%s\n" "$CONVENTIONS" >> AGENTS.md
fi

# Claude Code reads CLAUDE.md; import AGENTS.md to keep a single source
printf "@AGENTS.md\n" > CLAUDE.md

# validate commit messages (the hook is enabled after git init)
mkdir -p .githooks
cp templates/commit-msg .githooks/commit-msg
chmod +x .githooks/commit-msg

# CI: the mix precommit checks on every push and pull request, plus secrets (gitleaks) and the
# production image (Trivy); Dependabot for the mix and GitHub Actions updates
mkdir -p .github/workflows
sed -e "s/__POSTGRES_USER__/${POSTGRES_USER:-}/; s/__POSTGRES_PASSWORD__/${POSTGRES_PASSWORD:-}/" \
    templates/ci.yml > .github/workflows/ci.yml
keep_blocks db "$use_ecto" .github/workflows/ci.yml
cp templates/dependabot.yml .github/dependabot.yml
keep_blocks db "$use_ecto" .github/dependabot.yml
cp templates/gitleaks.toml .gitleaks.toml

# Brazilian Portuguese as the default locale, with the Ecto errors translated
export GETTEXT_CONFIG="# Brazilian Portuguese as the default locale
config :${project_name}, ${app_module}Web.Gettext, default_locale: \"pt_BR\"
"
awk '/^import_config/ && !done { print ENVIRON["GETTEXT_CONFIG"]; done = 1 } { print }' \
    config/config.exs > config/config.exs.tmp && mv config/config.exs.tmp config/config.exs
mkdir -p priv/gettext/pt_BR/LC_MESSAGES
cp templates/errors.pt_BR.po priv/gettext/pt_BR/LC_MESSAGES/errors.po
# Ecto errors that the errors.pot of phx.new leaves out: unless they are there, mix gettext.merge
# drops their translations from errors.po
for msgid in "does not exist" "violates an exclusion constraint" "must be not equal to %{number}"; do
    grep -qxF "msgid \"$msgid\"" priv/gettext/errors.pot ||
        printf '\nmsgid "%s"\nmsgstr ""\n' "$msgid" >> priv/gettext/errors.pot
done

# the project's README, in Brazilian Portuguese: replaces the one generated by Phoenix, whose
# instructions do not apply to the Docker setup
sed -e "s/__APP_HOST_PORT__/$APP_HOST_PORT/g; s/__APP_CONTAINER__/$APP_CONTAINER_NAME/g" \
    -e "s/__APP__/$project_name/g" templates/README.development.md > README.development.md.tmp
keep_blocks db "$use_ecto" README.development.md.tmp
keep_blocks auth "$use_auth" README.development.md.tmp
{ printf "# %s\n" "$app_module"; cat README.development.md.tmp; } > README.md
rm README.development.md.tmp

# screen inventory; the design system is written by /design-system to design/
mkdir -p docs/ui
sed "s/__APP_MODULE__/$app_module/g" templates/docs/ui/screens.md > docs/ui/screens.md

# Claude Code skills of the building workflow: /screens (user stories to docs/ui/screens.md),
# /prototype-screen (a screen entry to a prototype under /dev/prototypes), /test-screens (bugs and
# inconsistencies of the built screens) and /next-step (which step and skill come next). The
# playwright-cli skill, of the browser checks, needs no copy: the one in the template's
# .claude/skills stays in the project
for skill_dir in templates/skills/*/; do
    skill=$(basename "$skill_dir")
    mkdir -p ".claude/skills/$skill"
    sed -e "s/__APP_MODULE__/$app_module/g; s/__APP_HOST_PORT__/$APP_HOST_PORT/g; s/__APP__/$project_name/g" \
        -e "s/__APP_CONTAINER__/$APP_CONTAINER_NAME/g" "${skill_dir}SKILL.md" > ".claude/skills/$skill/SKILL.md"
done

# Matt Pocock's skills (the rest of the workflow) enabled for the project: Claude Code offers to
# install the plugin when the folder is first trusted, so every clone gets the same skills.
# The session start hooks run scripts/skill-signals.sh, which suggests optional skills
cp templates/claude-settings.json .claude/settings.json
printf "\n# local state of scripts/skill-signals.sh\n.claude/compactions.log\n.claude/skill-suggestions.shown\n" >> .gitignore
printf "\n# Playwright CLI output (may contain credentials)\n.playwright-cli/\n" >> .gitignore

# the initial design system, in assets/css/theme.css: the fonts Poppins (--font-display) and Figtree
# (--font-sans), self-hosted, and the themes light and dark of templates/themes.css: the ones
# of Phoenix with every text pair at 4.5:1 or more, in place of the ones of app.css. The page
# /design-system rewrites theme.css; app.css imports it between two markers
# shown by <.logo /> while the project has no logo of its own
mkdir -p priv/static/images
cp templates/images/phoenix-logo.svg priv/static/images/
mkdir -p priv/static/fonts
cp templates/fonts/*.woff2 templates/fonts/*-OFL.txt priv/static/fonts/
{
    printf '/* Tema inicial. O "Salvar" de /design-system reescreve este arquivo: não edite. */\n\n'
    cat templates/fonts/fonts.css
    echo
    cat templates/themes.css
    cat templates/design_system/theme-base.css
} > assets/css/theme.css
[[ $(grep -c '^@plugin "daisyui/packages/bundle/daisyui-theme"' assets/css/theme.css) == 2 ]] \
    || die "Could not write the initial themes to assets/css/theme.css."
perl -0pi -e 's/\/\* daisyUI theme plugin\..*?(?=\/\* Add variants)//s; s/\/\* Use the data attribute for dark mode\s*\*\/\n\@custom-variant dark [^\n]*\n\n?//; s/(\@import "phoenix-colocated[^\n]*\n)/$1\/* design-system:inicio (trecho do \/design-system: não edite) *\/\n\@import ".\/theme.css";\n\/* design-system:fim *\/\n/' \
    assets/css/app.css
grep -qx '@import "./theme.css";' assets/css/app.css && ! grep -q 'daisyui-theme"\|custom-variant dark' assets/css/app.css \
    || die "Could not move the themes of assets/css/app.css to assets/css/theme.css."

# Credo (make app.credo), Sobelow, mix_audit and mix_test_watch (make app.test.watch)
perl -0pi -e 's/(  defp deps do\n    \[\n)/$1      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},\n      {:sobelow, "~> 0.14", only: [:dev, :test], runtime: false},\n      {:mix_audit, "~> 2.1", only: [:dev, :test], runtime: false},\n      {:mix_test_watch, "~> 1.4", only: [:dev, :test], runtime: false},\n/' mix.exs
grep -q '{:mix_audit,' mix.exs || die "Could not add the dev dependencies to mix.exs."

# Credo, Sobelow and the vulnerable and retired dependencies checks in mix precommit (the CI runs
# the same checks). hex.audit comes first: after compile, Mix prunes the code paths and no longer
# finds the tasks of the Hex archive
perl -0pi -e 's/"format", "test"\]/"format", "credo", "sobelow --skip --exit low --ignore Vuln", "deps.audit", "test"]/' mix.exs
perl -0pi -e 's/(precommit: \[\s*)"compile --warnings-as-errors"/$1"hex.audit", "compile --warnings-as-errors"/' mix.exs
grep -q '"deps.audit"' mix.exs && grep -q '"hex.audit", "compile' mix.exs ||
    die "Could not add Credo, Sobelow, mix_audit and hex.audit to mix precommit."

# Lucide icons instead of Heroicons (see templates/icons)
lucide_version="1.66.0"
# commit of Matt Pocock's skills plugin the workflow was tested with (recorded in .phx_dev_env)
mattpocock_skills_tested="49dd158"

# sed expressions from the hero -> lucide map (whole icon names only)
icon_sed_args=()
while read -r hero lucide; do
    icon_sed_args+=(-e "s/${hero}([^a-z0-9-]|\$)/${lucide}\1/g")
done < templates/icons/icons.map

# dependency
export LUCIDE_DEP="{:lucide,
       github: \"lucide-icons/lucide\",
       tag: \"${lucide_version}\",
       sparse: \"icons\",
       app: false,
       compile: false,
       depth: 1}"
perl -0pi -e 's/\{:heroicons,.*?depth: 1\}/$ENV{LUCIDE_DEP}/s' mix.exs
grep -q '{:lucide,' mix.exs || die "Could not replace Heroicons with Lucide in mix.exs."

# Tailwind plugin
cp templates/icons/lucide.js assets/vendor/lucide.js
rm -f assets/vendor/heroicons.js
sed -i 's/"hero-#{ICON}"/"lucide-#{ICON}"/; s/heroicons/lucide/g' assets/css/app.css

# <.icon> component that validates the icon names in dev and test
ICON_COMPONENT=$(sed "s/__APP__/${project_name}/" templates/icons/icon_component.ex)
export ICON_COMPONENT
perl -0pi -e 's/  \@doc """\n  Renders a \[Heroicon\].*?\n  def icon\(%\{name: "hero-" <> _\} = assigns\) do\n.*?\n  end\n/$ENV{ICON_COMPONENT}\n/s' \
    "lib/${project_name}_web/components/core_components.ex"
grep -q 'validate_icon!' "lib/${project_name}_web/components/core_components.ex" \
    || die "Could not replace the <.icon> component in core_components.ex."
for env in dev test; do
    printf '\n# raise on unknown icon names in <.icon>\nconfig :%s, :validate_icons, true\n' \
        "$project_name" >> "config/${env}.exs"
done

# icons used by the generated code and by the Phoenix guidelines in AGENTS.md
sed -i -E "${icon_sed_args[@]}" \
    "lib/${project_name}_web/components/core_components.ex" \
    "lib/${project_name}_web/components/layouts.ex" \
    AGENTS.md
sed -i 's/component for hero icons/component for Lucide icons/' AGENTS.md
sed -i 's|\* \[Heroicons\](https://heroicons.com)|* [Lucide](https://lucide.dev/icons)|' \
    "lib/${project_name}_web/components/core_components.ex"

# generators (mix phx.gen.*) use the project's priv/templates before their own:
# copy the generator templates that render icons, with Lucide icons, and the ones with a soft
# primary button, as the neutral button: its text in the primary color is not readable in every
# theme
docker compose run --rm --no-deps app_service sh -c "mix deps.get && mix deps.unlock --unused"
soft_button='btn btn-primary btn-soft'
# (core_components.ex.eex is skipped: it is only used when the project has none)
for file in $(grep -rlE "hero-[a-z0-9-]+|$soft_button" deps/phoenix/priv/templates | grep -v core_components); do
    target=${file#deps/phoenix/}
    mkdir -p "$(dirname "$target")"
    sed -E "${icon_sed_args[@]}" -e "s/$soft_button/btn/g" "$file" > "$target"
done
[[ -d priv/templates ]] || die "Could not copy the Phoenix generator templates to priv/templates."

# the LiveView tests of mix phx.gen.live expect the validation error in English, but the pages
# render it in pt_BR (errors.po): expect the translated message
live_test=priv/templates/phx.gen.live/live_test.exs.eex
mkdir -p "$(dirname "$live_test")"
# (already copied above when it renders icons)
[[ -f "$live_test" ]] || cp "deps/phoenix/$live_test" "$live_test"
sed -i 's/<%= Mix.Phoenix.Schema.failed_render_change_message(schema) %>/não pode ficar em branco/' "$live_test"
grep -q 'não pode ficar em branco' "$live_test" && ! grep -q 'failed_render_change_message' "$live_test" \
    || die "Could not translate the validation error expected in $live_test."

# the generated forms and settings pages keep a readable width (Layouts.app is full width)
for entry in phx.gen.live/form.ex:xl phx.gen.html/new.html.heex:xl phx.gen.html/edit.html.heex:xl \
    phx.gen.auth/settings_live.ex:2xl; do
    file="priv/templates/${entry%:*}.eex"
    mkdir -p "$(dirname "$file")"
    [[ -f "$file" ]] || cp "deps/phoenix/$file" "$file"
    sed -i "s/<Layouts.app flash={@flash}/& width=\"${entry#*:}\"/" "$file"
    grep -qF "width=\"${entry#*:}\"" "$file" || die "Could not set the width of $file."
done

# the generated list confirms a delete in a modal, not in the dialog of the browser (data-confirm)
index=priv/templates/phx.gen.live/index.ex.eex
[[ -f "$index" ]] || cp "deps/phoenix/$index" "$index"
DELETE_MODAL=$(<templates/generators/delete_modal.eex) perl -0pi -e \
    's/ +<\.link\n +phx-click=\{JS\.push\("delete".*?<\/\.link>(?=\n)/$ENV{DELETE_MODAL}/s' "$index"
perl -pi -e 's/^( +)assert index_live \|> element\("#(<%= schema\.collection %>-.*?\}) a", "Delete"\) \|> render_click\(\)$/$1assert index_live\n$1       |> element("#delete-$2 button", "Excluir")\n$1       |> render_click()\n/' \
    "$live_test"
grep -qF 'id={"delete-#{id}"}' "$index" && ! grep -q 'data-confirm' "$index" \
    && grep -qF 'element("#delete-<%= schema.collection %>' "$live_test" \
    || die "Could not confirm the delete in a modal in $index and $live_test."
# the same in the list without LiveView, where the button of the modal sends the DELETE
html_index=priv/templates/phx.gen.html/index.html.heex.eex
[[ -f "$html_index" ]] || cp "deps/phoenix/$html_index" "$html_index"
DELETE_MODAL=$(<templates/generators/delete_modal_html.eex) perl -0pi -e \
    's/ +<\.link href=\{[^\n]*\} method="delete" data-confirm="Are you sure\?">\n +Delete\n +<\/\.link>(?=\n)/$ENV{DELETE_MODAL}/' \
    "$html_index"
grep -qF '<.modal' "$html_index" && ! grep -q 'data-confirm' "$html_index" \
    || die "Could not confirm the delete in a modal in $html_index."

# the screens of mix phx.gen.live in Portuguese. The gender of the resource is not known: the
# texts avoid the words that depend on it, as in "Adicionar product". They go through gettext,
# with the Portuguese one as the id, as the rules of the generated project ask
singular='<%= String.downcase(schema.human_singular) %>'
form=priv/templates/phx.gen.live/form.ex.eex
show=priv/templates/phx.gen.live/show.ex.eex
[[ -f "$show" ]] || cp "deps/phoenix/$show" "$show"

# the generator writes the label of a field, the prompt of a select and the sample options of a list
# in the fields themselves, not in the templates: translate them where a template prints the fields
translate_inputs() { # template, indentation
    local replace='IO.iodata_to_binary()'
    replace+=' |> String.replace(~r/label="([^"]*)"/, ~S|label={gettext("\1")}|)'
    replace+=' |> String.replace(~s|prompt="Choose a value"|, ~s|prompt={gettext("Escolha uma opção")}|)'
    replace+=' |> String.replace(~r/\{"Option (\d)"/, ~S|{gettext("Opção \1")|)'
    # enum_options and without_options come from field_values.eex, below
    replace+=' |> then(&Regex.replace(~r/^( *)options=\{Ecto\.Enum\.values\([^,]+, :(\w+)\)\}/m, &1, enum_options))'
    swap "$1" "<%= Mix.Tasks.Phx.Gen.Html.indent_inputs(inputs, $2) %>" \
        "<%= inputs |> Enum.map(without_options) |> Mix.Tasks.Phx.Gen.Html.indent_inputs($2) |> $replace %>"
}
translate_inputs "$form" 8

swap "$index" '"Listing <%= schema.human_plural %>"' 'gettext("<%= schema.human_plural %>")'
swap "$index" 'Listing <%= schema.human_plural %>' '{gettext("<%= schema.human_plural %>")}'
swap "$index" 'New <%= schema.human_singular %>' "{gettext(\"Adicionar $singular\")}"
# "Ver" and "Editar" get their gettext below, with the id of the link

swap "$form" 'Use this form to manage <%= schema.singular %> records in your database.' \
    '{gettext("Preencha os campos e salve.")}'
swap "$form" 'phx-disable-with="Saving..."' 'phx-disable-with={gettext("Salvando…")}'
# the text of the buttons goes on a line of its own, where mix format keeps it for any name
swap "$form" '>Save <%= schema.human_singular %></.button>' ">
            {gettext(\"Salvar $singular\")}
          </.button>"
swap "$form" '>Cancel</.button>' '>
            {gettext("Cancelar")}
          </.button>'
swap "$form" '"Edit <%= schema.human_singular %>"' "gettext(\"Editar $singular\")"
swap "$form" '"New <%= schema.human_singular %>"' "gettext(\"Adicionar $singular\")"

swap "$show" 'This is a <%= schema.singular %> record from your database.' \
    '{gettext("Dados deste registro.")}'
swap "$show" 'Edit <%= schema.singular %>' "{gettext(\"Editar $singular\")}"
swap "$show" '"Show <%= schema.human_singular %>"' "gettext(\"Detalhes de $singular\")"

swap "$live_test" 'Listing <%= schema.human_plural %>' '<%= schema.human_plural %>'
swap "$live_test" 'New <%= schema.human_singular %>' "Adicionar $singular"
swap "$live_test" 'Edit <%= schema.human_singular %>' "Editar $singular"
swap "$live_test" 'Show <%= schema.human_singular %>' "Detalhes de $singular"
swap "$live_test" 'a", "Edit")' 'a", "Editar")'

# and the pages of mix phx.gen.html ($html_index is one of them)
html=priv/templates/phx.gen.html
for file in "$html"/{show.html.heex,resource_form.html.heex,controller_test.exs}.eex; do
    [[ -f "$file" ]] || cp "deps/phoenix/$file" "$file"
done
translate_inputs "$html/resource_form.html.heex.eex" 2

# the labels made from the names given to the generators, as "Name", also go through gettext (the
# ones of the forms, by translate_inputs): the columns of the lists and the items of the show pages
field_name='<%= Phoenix.Naming.humanize(Atom.to_string(k)) %>'
for file in "$index" "$html_index"; do
    swap "$file" "label=\"$field_name\"" "label={gettext(\"$field_name\")}"
done
for file in "$show" "$html/show.html.heex.eex"; do
    swap "$file" "title=\"$field_name\"" "title={gettext(\"$field_name\")}"
done

# the values of a boolean, of an enum, of an array and of a date or time, in the columns and in the
# items, and the options of the select of an enum come from field_values.eex, which goes at the top
# of each template that uses it
for entry in "$index:8:" "$html_index:4:" "$show:8:@" "$html/show.html.heex.eex:4:@"; do
    IFS=: read -r file indent at <<<"$entry"
    swap "$file" 'for {k, _} <- schema.attrs do' 'for {k, type} <- schema.attrs do'
    swap "$file" "{$at<%= schema.singular %>.<%= k %>}" \
        "<%= field_value.(type, \"$at#{schema.singular}.#{k}\", $indent) %>"
done
for file in "$index" "$html_index" "$show" "$html/show.html.heex.eex" "$form" \
    "$html/resource_form.html.heex.eex"; do
    printf '%s%s\n' "$(<templates/generators/field_values.eex)" "$(<"$file")" >"$file"
done

# the texts of these pages go through gettext, with the Portuguese as the id: pt_BR is the only
# language, so they read the same
swap "$html_index" 'Listing <%= schema.human_plural %>' '{gettext("<%= schema.human_plural %>")}'
swap "$html_index" 'New <%= schema.human_singular %>' "{gettext(\"Adicionar $singular\")}"
# the button of the top is the main action of the list, as in the one of mix phx.gen.live. It is the
# only button here until the empty state comes in, whose button stays neutral
swap "$html_index" '<.button href=' '<.button variant="primary" href='
swap "$html_index" '>Show</.link>' '>{gettext("Ver")}</.link>'
swap "$html_index" '>Edit</.link>' '>{gettext("Editar")}</.link>'

# a click on the row opens the record, so "Ver" is out of sight, for the keyboard and the screen
# readers: it shows while it has the focus
for file in "$index" "$html_index"; do
    swap "$file" '<div class="sr-only">' '<div class="sr-only focus-within:not-sr-only">'
done

swap "$html/show.html.heex.eex" 'This is a <%= schema.singular %> record from your database.' \
    '{gettext("Dados deste registro.")}'
swap "$html/show.html.heex.eex" 'Edit <%= schema.singular %>' "{gettext(\"Editar $singular\")}"
# the top of the show pages of both generators follows the "detalhe" pattern: breadcrumbs from the
# list instead of a button with only an arrow, and the first text field as the title, "Product 3"
# without one (see templates/generators/show_top.eex)
for file in "$show" "$html/show.html.heex.eex"; do
    SHOW_TOP=$(<templates/generators/show_top.eex) perl -0pi -e '
        $found += s!^( *)<\.header>\n *<%= schema\.human_singular %> \{\@<%= schema\.singular %>\.<%= primary_key %>\}\n!
            my $indent = $1;
            (my $top = "$ENV{SHOW_TOP}\n") =~ s/^(?=.)/$indent/mg;
            $top
        !me;
        $found += s!^ *<\.button navigate=[^\n]*\n *<\.icon name="lucide-arrow-left" />\n *</\.button>\n!!m;
        END { exit !($found == 2) }' "$file" || die "Could not add the breadcrumbs to $file."
done
swap "$html/new.html.heex.eex" 'New <%= schema.human_singular %>' "{gettext(\"Adicionar $singular\")}"
swap "$html/edit.html.heex.eex" 'Edit <%= schema.human_singular %>' "{gettext(\"Editar $singular\")}"
for file in "$html"/{new,edit}.html.heex.eex; do
    swap "$file" 'Use this form to manage <%= schema.singular %> records in your database.' \
        '{gettext("Preencha os campos e salve.")}'
done
swap "$html/resource_form.html.heex.eex" 'Save <%= schema.human_singular %>' \
    "{gettext(\"Salvar $singular\")}"
swap "$html/resource_form.html.heex.eex" '>Cancel</.button>' '>{gettext("Cancelar")}</.button>'
# the server validates the generated forms and says the error under the field, in Portuguese: no
# balloon of the browser, but for a value typed wrong (see bad_input.js, below)
swap "$form" 'phx-submit="save">' 'phx-submit="save" novalidate>'
swap "$html/resource_form.html.heex.eex" 'action={@action}>' 'action={@action} novalidate>'
# and, after a save that fails, a summary at the top says how many fields have an error and which
# ones, as the "formulario" pattern asks. Without LiveView, the changeset only has errors then
swap "$form" 'phx-submit="save" novalidate>' \
    'phx-submit="save" novalidate><%= error_summary.([":if={@submitted?}", "form={@form}"], 8) %>'
swap "$html/resource_form.html.heex.eex" 'action={@action} novalidate>' \
    'action={@action} novalidate><%= error_summary.(["form={f}"], 2) %>'
swap "$form" "|> assign(:return_to, return_to(params[\"return_to\"]))" \
    "|> assign(:return_to, return_to(params[\"return_to\"]))
     |> assign(:submitted?, false)"
# the two saves, of the new record and of the edited one
swap "$form" '{:noreply, assign(socket, form: to_form(changeset))}' \
    '{:noreply, assign(socket, form: to_form(changeset), submitted?: true)}'

html_test=$html/controller_test.exs.eex
swap "$html_test" 'Listing <%= schema.human_plural %>' '<%= schema.human_plural %>'
swap "$html_test" 'New <%= schema.human_singular %>' "Adicionar $singular"
swap "$html_test" 'Edit <%= schema.human_singular %>' "Editar $singular"
# the title of the show page is the first text field (show_top.eex)
title_assert='assert html_response(conn, 200) =~ '
title_id='"<%= schema.human_singular %> #{<%= primary_key %>}"'
title_field='<%= if attr = Enum.find_value(schema.attrs, fn {key, type} -> type == :string && key end) do %>'
swap "$html_test" "$title_assert$title_id" \
    "$title_assert$title_field@create_attrs.<%= attr %><% else %>$title_id<% end %>"

# the notices of create, save and delete, without the gender of the resource
swap "$form" '"<%= schema.human_singular %> created successfully"' 'gettext("Registro criado.")'
swap "$form" '"<%= schema.human_singular %> updated successfully"' 'gettext("Registro salvo.")'
swap "$live_test" '<%= schema.human_singular %> created successfully' 'Registro criado.'
swap "$live_test" '<%= schema.human_singular %> updated successfully' 'Registro salvo.'
swap "$show" '"The current <%= schema.singular %> was deleted."' \
    'gettext("Este registro foi excluído.")'
# the list of mix phx.gen.live deletes without a notice: give it the one of mix phx.gen.html
swap "$index" '{:noreply, stream_delete(socket, :<%= schema.collection %>, <%= schema.singular %>)}' \
    '{:noreply,
     socket
     |> put_flash(:info, gettext("Registro excluído."))
     |> stream_delete(:<%= schema.collection %>, <%= schema.singular %>)}'
deleted='refute has_element?(index_live, "#<%= schema.plural %>-#{<%= schema.singular %>.<%= primary_key %>}")'
swap "$live_test" "$deleted" "$deleted
      assert render(index_live) =~ \"Registro excluído.\""
# with a scope (--auth), the changes of the other tabs, and the delete of this one, come back by
# PubSub. Drawing the whole list again takes the focus away: change only the row
swap "$index" '  def handle_info({type, %<%= inspect schema.module %>{}}, socket)
      when type in [:created, :updated, :deleted] do
    {:noreply, stream(socket, :<%= schema.collection %>, list_<%= schema.plural %>(<%= socket_scope %>), reset: true)}
  end' '  def handle_info({:deleted, %<%= inspect schema.module %>{} = <%= schema.singular %>}, socket) do
    {:noreply, stream_delete(socket, :<%= schema.collection %>, <%= schema.singular %>)}
  end

  # an edited row stays in its place and a new one goes to the end, as in a list without order_by
  def handle_info({type, %<%= inspect schema.module %>{} = <%= schema.singular %>}, socket)
      when type in [:created, :updated] do
    {:noreply, stream_insert(socket, :<%= schema.collection %>, <%= schema.singular %>)}
  end'
# updating a row, LiveView replaces the links that have no id of their own, and the focus goes with
# them: each one gets a fixed id (the ones of the delete modal have it in delete_modal.eex)
show_path='navigate={~p"<%= scope_assign_route_prefix %><%= schema.route_prefix %>/#{<%= schema.singular %>}'
swap "$index" '<:action :let={{_id, <%= schema.singular %>}}>' '<:action :let={{id, <%= schema.singular %>}}>'
swap "$index" "<.link $show_path\"}>Show</.link>" "<.link id={\"#{id}-show\"} $show_path\"}>
              {gettext(\"Ver\")}
            </.link>"
swap "$index" "<.link $show_path/edit\"}>Edit</.link>" "<.link id={\"#{id}-edit\"} $show_path/edit\"}>
            {gettext(\"Editar\")}
          </.link>"
controller=$html/controller.ex.eex
[[ -f "$controller" ]] || cp "deps/phoenix/$controller" "$controller"
swap "$controller" '"<%= schema.human_singular %> created successfully."' 'gettext("Registro criado.")'
swap "$controller" '"<%= schema.human_singular %> updated successfully."' 'gettext("Registro salvo.")'
swap "$controller" '"<%= schema.human_singular %> deleted successfully."' 'gettext("Registro excluído.")'

# a list without records shows the empty state in the place of the table, by the :empty slot of
# <.table> (see templates/generators/empty_list*.eex), which goes before the closing tag
EMPTY_LIST=$(<templates/generators/empty_list.eex)
swap "$index" '      </.table>' "$EMPTY_LIST"$'\n      </.table>'
EMPTY_LIST=$(<templates/generators/empty_list_html.eex)
swap "$html_index" '  </.table>' "$EMPTY_LIST"$'\n  </.table>'

# authentication (LiveView pages), generated with the Lucide templates above
if [[ "$use_auth" == y ]]; then
    docker compose run --rm --no-deps app_service sh -c \
        "mix phx.gen.auth Accounts User users --live && mix deps.get" </dev/null

    # Credo asks for a @moduledoc in these generated modules
    add_moduledoc() {
        local file=$1 doc=$2
        if ! grep -q '@moduledoc' "$file"; then
            export MODULEDOC=$doc
            perl -0pi -e 's/^(defmodule \S+ do\n)/$1  \@moduledoc """\n  $ENV{MODULEDOC}\n  """\n\n/' "$file"
        fi
    }
    add_moduledoc "lib/${project_name}_web/user_auth.ex" \
        "Plugs and LiveView \`on_mount\` hooks for user authentication."
    add_moduledoc "lib/${project_name}/accounts/user_notifier.ex" \
        "Delivers the account emails (login instructions and email update)."

    # the pages render the Ecto errors in pt_BR (errors.po): update the generated tests
    auth_live_tests="test/${project_name}_web/live/user_live"
    sed -i -e 's/"has already been taken"/"já está em uso"/' \
        -e 's/"should be at least 12 character(s)"/"deve ter pelo menos 12 caracteres"/' \
        "$auth_live_tests"/*.exs
    if grep -rqE '"(has already been taken|should be at least 12 character\(s\))"' "$auth_live_tests"; then
        die "Could not translate the Ecto errors in $auth_live_tests."
    fi
fi

# the auth screens of phx.gen.auth in Portuguese and in the patterns of the design system. In the
# code the texts go through gettext, with the Portuguese one as the id; the generated tests expect
# the text itself
if [[ "$use_auth" == y ]]; then
    # replaces the render/1 of a generated LiveView with the one of a file
    swap_render() { # file, file with the new render/1
        RENDER=$(<"$2") perl -0pi -e \
            '$found += s/  \@impl true\n  def render\(assigns\) do\n.*?\n  end\n(?=\n  \@impl)/$ENV{RENDER}\n/s; END { exit !$found }' "$1" \
            || die "Could not replace the screen in $1."
    }
    login="lib/${project_name}_web/live/user_live/login.ex"
    session="lib/${project_name}_web/controllers/user_session_controller.ex"
    login_test="test/${project_name}_web/live/user_live/login_test.exs"
    session_test="test/${project_name}_web/controllers/user_session_controller_test.exs"

    swap_render "$login" templates/auth/login_render.ex
    swap "$login" '"If your email is in our system, you will receive instructions for logging in shortly."' \
        'gettext("Se o e-mail tiver uma conta, as instruções para entrar chegam em instantes.")'
    # the error goes above the form, not in the flash of the corner
    swap "$session" 'put_flash(:error, "Invalid email or password")' \
        'put_flash(:login_error, gettext("E-mail ou senha incorretos."))'
    for file in "$login_test" "$session_test"; do
        swap "$file" 'Phoenix.Flash.get(conn.assigns.flash, :error) == "Invalid email or password"' \
            'Phoenix.Flash.get(conn.assigns.flash, :login_error) == "E-mail ou senha incorretos."'
    done
    swap "$login_test" 'assert html =~ "Log in"' 'assert html =~ "Entrar"'
    swap "$login_test" 'assert html =~ "Sign up"' 'assert html =~ "Criar conta"'
    swap "$login_test" '"Log in with email"' '"Receber um link por e-mail"'
    swap "$login_test" '"If your email is in our system"' '"Se o e-mail tiver uma conta"'
    swap "$login_test" 'element("main a", "Sign up")' 'element("main a", "Criar conta")'
    swap "$login_test" '"You need to reauthenticate"' '"Confirme sua identidade"'
    swap "$login_test" 'refute html =~ "Register"' 'refute html =~ "Criar conta"'
    swap "$login_test" 'assert login_html =~ "Register"' 'assert login_html =~ "Criar conta"'
    # the forms have no browser validation, so the link by e-mail validates on the server: a blank
    # e-mail would answer that the instructions are on their way
    swap "$login" 'assign(socket, form: form, trigger_submit: false)' \
        'assign(socket, form: form, magic_form: form, trigger_submit: false)'
    swap "$login" 'def handle_event("submit_magic", %{"user" => %{"email" => email}}, socket) do' \
        'def handle_event("submit_magic", %{"user" => user_params}, socket) do
    changeset = Accounts.change_user_email(%Accounts.User{}, user_params, validate_unique: false)

    case Ecto.Changeset.apply_action(changeset, :insert) do
      {:ok, %{email: email}} -> send_magic_link(socket, email)
      {:error, changeset} -> {:noreply, assign(socket, :magic_form, to_form(changeset))}
    end
  end

  defp send_magic_link(socket, email) do'
    magic_tests='  describe "user login - magic link" do'
    swap "$login_test" "$magic_tests" "$magic_tests"'
    test "shows the error under a blank e-mail", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/log-in")

      html = lv |> form("#login_form_magic", user: %{email: ""}) |> render_submit()

      assert html =~ "não pode ficar em branco"
      refute html =~ "Se o e-mail tiver uma conta"
    end
'

    registration="lib/${project_name}_web/live/user_live/registration.ex"
    registration_test="test/${project_name}_web/live/user_live/registration_test.exs"
    swap_render "$registration" templates/auth/registration_render.ex
    swap "$registration" '"An email was sent to #{user.email}, please access it to confirm your account."' \
        'gettext("Enviamos um e-mail para %{email}: abra-o para confirmar a conta.", email: user.email)'
    swap "$registration_test" 'An email was sent to .*, please access it to confirm your account' \
        'Enviamos um e-mail para .*: abra-o para confirmar a conta'
    swap "$registration_test" '"Register"' '"Criar conta"'
    swap "$registration_test" '"Log in"' '"Entrar"'

    confirmation="lib/${project_name}_web/live/user_live/confirmation.ex"
    confirmation_test="test/${project_name}_web/live/user_live/confirmation_test.exs"
    swap_render "$confirmation" templates/auth/confirmation_render.ex
    swap "$confirmation" '"Magic link is invalid or it has expired."' \
        'gettext("O link é inválido ou expirou.")'
    swap "$confirmation_test" '"Magic link is invalid or it has expired"' '"O link é inválido ou expirou"'
    swap "$confirmation_test" '"Confirm and stay logged in"' '"Confirmar e ficar conectado"'
    swap "$confirmation_test" 'refute html =~ "Confirm my account"' \
        'refute html =~ "Confirmar e ficar conectado"'
    swap "$confirmation_test" '"Keep me logged in on this device"' '"Entrar e continuar conectado"'
    swap "$confirmation_test" 'assert html =~ "Log in"' 'assert html =~ "Entrar"'
    # log in and confirmation also open with a session: only then they keep the header, the way out
    # a regex: the HEEx annotations of the tests come between the tag and its class
    header='~r/<header [^>]*class="navbar/'
    swap "$login_test" 'assert html =~ "Entrar"' "assert html =~ \"Entrar\"
      refute html =~ $header"
    swap "$login_test" 'refute html =~ "Criar conta"' "refute html =~ \"Criar conta\"
      assert html =~ $header"
    swap "$confirmation_test" 'assert html =~ "Entrar"' "assert html =~ \"Entrar\"
      assert html =~ $header"

    settings="lib/${project_name}_web/live/user_live/settings.ex"
    settings_test="test/${project_name}_web/live/user_live/settings_test.exs"
    swap_render "$settings" templates/auth/settings_render.ex
    swap "$settings" '"Email changed successfully."' 'gettext("E-mail trocado.")'
    swap "$settings_test" '"Email changed successfully."' '"E-mail trocado."'
    swap "$settings" '"Email change link is invalid or it has expired."' \
        'gettext("O link para trocar o e-mail é inválido ou expirou.")'
    swap "$settings_test" '"Email change link is invalid or it has expired."' \
        '"O link para trocar o e-mail é inválido ou expirou."'
    swap "$settings" '"A link to confirm your email change has been sent to the new address."' \
        'gettext("Enviamos ao novo endereço um link para confirmar a troca.")'
    swap "$settings_test" '"A link to confirm your email"' '"Enviamos ao novo endereço um link"'
    swap "$settings_test" '"Change Email"' '"Trocar e-mail"'
    swap "$settings_test" '"Save Password"' '"Salvar senha"'

    # the messages of the session controller, and the tests that expect them
    swap "$session" '"User confirmed successfully."' 'gettext("Conta confirmada.")'
    swap "$session" '"Welcome back!"' 'gettext("Que bom ter você de volta!")'
    swap "$session" '"The link is invalid or it has expired."' 'gettext("O link é inválido ou expirou.")'
    swap "$session" '"Password updated successfully!"' 'gettext("Senha trocada.")'
    swap "$session" '"Logged out successfully."' 'gettext("Você saiu da conta.")'
    for file in "$session_test" "$confirmation_test"; do
        swap "$file" '"Welcome back!"' '"Que bom ter você de volta!"'
    done
    swap "$session_test" '"User confirmed successfully."' '"Conta confirmada."'
    swap "$session_test" '"The link is invalid or it has expired."' '"O link é inválido ou expirou."'
    swap "$session_test" '"Logged out successfully"' '"Você saiu da conta"'
    swap "$confirmation_test" '"User confirmed successfully"' '"Conta confirmada"'
    swap "$settings_test" '"Password updated successfully"' '"Senha trocada"'

    # the messages of the pages that ask for a log in, and the tests that expect them
    user_auth="lib/${project_name}_web/user_auth.ex"
    user_auth_test="test/${project_name}_web/user_auth_test.exs"
    swap "$user_auth" '"You must log in to access this page."' \
        'gettext("Entre na sua conta para acessar esta página.")'
    for file in "$user_auth_test" "$settings_test"; do
        swap "$file" '"You must log in to access this page."' '"Entre na sua conta para acessar esta página."'
    done
    swap "$user_auth" '"You must re-authenticate to access this page."' \
        'gettext("Confirme sua identidade para acessar esta página.")'
    swap "$settings_test" '"You must re-authenticate to access this page."' \
        '"Confirme sua identidade para acessar esta página."'
    # user_auth.ex is neither a controller nor a LiveView: it has no gettext yet
    swap "$user_auth" "use ${app_module}Web, :verified_routes" "use ${app_module}Web, :verified_routes
  use Gettext, backend: ${app_module}Web.Gettext"

    # the errors of the user schema (the message itself is in Portuguese, not in errors.po)
    user_schema="lib/${project_name}/accounts/user.ex"
    accounts_test="test/${project_name}/accounts_test.exs"
    for file in "$user_schema" "$accounts_test" "$registration_test" "$settings_test"; do
        swap "$file" '"must have the @ sign and no spaces"' '"deve ter @ e não ter espaços"'
    done
    for file in "$user_schema" "$settings_test"; do
        swap "$file" '"did not change"' '"não mudou"'
    done
    for file in "$user_schema" "$accounts_test" "$settings_test"; do
        swap "$file" '"does not match password"' '"não corresponde à senha"'
    done

    # the account e-mails; the address stays alone on its line, where the generated tests cut the
    # token out of the text
    notifier="lib/${project_name}/accounts/user_notifier.ex"
    swap "$notifier" '  import Swoosh.Email' "  use Gettext, backend: ${app_module}Web.Gettext

  import Swoosh.Email"
    swap "$notifier" 'Hi #{user.email},' '#{gettext("Olá, %{email}.", email: user.email)}'
    swap "$notifier" '"Update email instructions"' 'gettext("Confirme a troca de e-mail")'
    swap "$notifier" 'You can change your email by visiting the URL below:' \
        '#{gettext("Para trocar o e-mail da sua conta, abra o endereço abaixo:")}'
    swap "$notifier" "If you didn't request this change, please ignore this." \
        '#{gettext("Se você não pediu essa troca, ignore este e-mail.")}'
    swap "$notifier" '"Log in instructions"' 'gettext("Seu link para entrar")'
    swap "$notifier" 'You can log into your account by visiting the URL below:' \
        '#{gettext("Para entrar na sua conta, abra o endereço abaixo:")}'
    swap "$notifier" "If you didn't request this email, please ignore this." \
        '#{gettext("Se você não pediu este link, ignore este e-mail.")}'
    swap "$notifier" '"Confirmation instructions"' 'gettext("Confirme sua conta")'
    swap "$notifier" 'You can confirm your account by visiting the URL below:' \
        '#{gettext("Para confirmar sua conta, abra o endereço abaixo:")}'
    swap "$notifier" "If you didn't create an account with us, please ignore this." \
        '#{gettext("Se você não criou uma conta, ignore este e-mail.")}'
    # the sender comes from the environment: production sets it without a change in the code
    swap "$notifier" '"contact@example.com"' 'System.get_env("MAIL_FROM", "contact@example.com")'
fi

# Content-Security-Policy with a nonce per request (see templates/csp)
web_module="${app_module}Web"
mkdir -p "lib/${project_name}_web/plugs" "test/${project_name}_web/plugs"
sed "s/__APP_WEB_MODULE__/$web_module/g" templates/csp/content_security_policy.ex \
    > "lib/${project_name}_web/plugs/content_security_policy.ex"
sed "s/__APP_WEB_MODULE__/$web_module/g" templates/csp/content_security_policy_test.exs \
    > "test/${project_name}_web/plugs/content_security_policy_test.exs"
export CSP_PLUG="${web_module}.Plugs.ContentSecurityPolicy"
router="lib/${project_name}_web/router.ex"
perl -0pi -e 's/^(  pipeline :browser do\n)/  # Sobelow only finds a Content-Security-Policy given to put_secure_browser_headers;\n  # it is set by Plugs.ContentSecurityPolicy, with a nonce per request\n  # sobelow_skip ["Config.CSP"]\n$1/m; s/(    plug :put_secure_browser_headers\n)/$1    plug $ENV{CSP_PLUG}\n/; s/(live_dashboard "\/dashboard", metrics: \S+)\n/$1,\n        csp_nonce_assign_key: :csp_nonce\n/; s/(forward "\/mailbox", Plug.Swoosh.MailboxPreview)\n/$1,\n        csp_nonce_assign_key: %{script: :csp_nonce, style: :csp_nonce}\n/' "$router"
grep -q "plug $CSP_PLUG" "$router" && grep -q 'sobelow_skip \["Config.CSP"\]' "$router" \
    && grep -q 'csp_nonce_assign_key: :csp_nonce' "$router" \
    || die "Could not add the Content-Security-Policy to $router."
root_layout="lib/${project_name}_web/components/layouts/root.html.heex"
sed -i 's/^    <script>$/    <script nonce={@csp_nonce}>/' "$root_layout"
if grep -E '<script' "$root_layout" | grep -v ' src=' | grep -qv 'nonce='; then
    die "Inline scripts without the CSP nonce in $root_layout."
fi

# the pages are in pt_BR: screen readers pick the pronunciation from the lang attribute
sed -i 's/<html lang="en"/<html lang="pt-BR"/' "$root_layout"
grep -q '<html lang="pt-BR"' "$root_layout" || die "Could not set the language of $root_layout."

# the tab title ends with the name of the project, not with "Phoenix Framework", and a page without
# a title of its own shows the name alone. <.live_title> would add its suffix to that name too;
# LiveView adds data-suffix to the titles that arrive without loading the page again
export TAB_TITLE="    <title data-suffix=\" · $app_module\">
      {assigns[:page_title] && \"#{assigns[:page_title]} · \"}$app_module
    </title>"
perl -0pi -e 's#^ *<\.live_title [^\n]*Phoenix Framework.*?</\.live_title>#$ENV{TAB_TITLE}#ms' "$root_layout"
grep -qF "<title data-suffix=\" · $app_module\">" "$root_layout" \
    || die "Could not set the title of the tabs in $root_layout."

# each generated screen has a title of its own: without one the tab shows only the name of the
# project and, after a live navigation, keeps the title of the screen before
page_controller="lib/${project_name}_web/controllers/page_controller.ex"
swap "$page_controller" 'render(conn, :home)' 'render(conn, :home, page_title: gettext("Início"))'
# in mix phx.gen.html, an assign before each render, so that no line gets long; create and update
# draw the form again on an error
INDEX_TITLE='<%= schema.human_plural %>' SHOW_TITLE="Detalhes de $singular" \
    NEW_TITLE="Adicionar $singular" EDIT_TITLE="Editar $singular" perl -pi -e '
    $found += s{^( *)(?=render\(conn, :(index|show|new|edit), )}
        {$1 . "conn = assign(conn, :page_title, gettext(\"" . $ENV{uc($2) . "_TITLE"} . "\"))\n" . $1}e;
    END { exit !($found == 6) }' "$controller" \
    || die "Could not add the titles of the tabs to $controller."
# in phx.gen.auth, the heading of the screen, in the mount that draws it
if [[ "$use_auth" == y ]]; then
    for entry in 'login|_params|Entrar' 'registration|_params|Criar conta' \
        'confirmation|%{"token" => token}|Boas-vindas' 'settings|_params|Configurações'; do
        IFS='|' read -r screen params title <<< "$entry"
        mount="def mount($params, _session, socket) do"
        swap "lib/${project_name}_web/live/user_live/$screen.ex" "$mount" "$mount
    socket = assign(socket, :page_title, gettext(\"$title\"))
"
    done
fi

# the account menu of phx.gen.auth: a long e-mail wraps instead of being cut off on the left, and
# the links are in Portuguese
if [[ "$use_auth" == y ]]; then
    perl -0pi -e 's/<li>(\s*\{\@current_scope\.user\.email\})/<li class="max-w-full wrap-anywhere">$1/' "$root_layout"
    grep -q '<li class="max-w-full wrap-anywhere">' "$root_layout" \
        || die "Could not let the e-mail of the account menu wrap in $root_layout."
    swap "$root_layout" '>Settings</.link>' '>{gettext("Configurações")}</.link>'
    swap "$root_layout" '>Log out</.link>' '>{gettext("Sair")}</.link>'
    swap "$root_layout" '>Register</.link>' '>{gettext("Criar conta")}</.link>'
    swap "$root_layout" '>Log in</.link>' '>{gettext("Entrar")}</.link>'
fi

# accessible names for the icon-only buttons of the theme toggle (phx.new gives them none)
layouts="lib/${project_name}_web/components/layouts.ex"
for theme_label in "system:Usar o tema do sistema" "light:Usar o tema claro" "dark:Usar o tema escuro"; do
    theme=${theme_label%%:*}
    sed -i -E "s/^( *)data-phx-theme=\"$theme\"\$/&\n\1aria-label={gettext(\"${theme_label#*:}\")}/" "$layouts"
done
[[ $(grep -c 'aria-label={gettext("Usar o tema' "$layouts") == 3 ]] \
    || die "Could not label the theme toggle buttons in $layouts."

# a link to skip the header with the keyboard. It goes in the root layout, before the account menu
# of phx.gen.auth, to be the first focus; a page without the main content does not show it
export SKIP_LINK='    <a
      href="#main-content"
      class="sr-only focus:not-sr-only focus:absolute focus:left-2 focus:top-2 focus:z-50 focus:rounded-field focus:bg-base-100 focus:px-4 focus:py-2 focus:shadow-lg [body:not(:has(#main-content))_&]:hidden"
    >
      {gettext("Pular para o conteúdo")}
    </a>'
perl -pi -e 's/^( *<body\b.*)$/$1\n$ENV{SKIP_LINK}/' "$root_layout"
sed -i 's/<main class=/<main id="main-content" class=/' "$layouts"
grep -q 'href="#main-content"' "$root_layout" && grep -q '<main id="main-content"' "$layouts" \
    || die "Could not add the skip link to $root_layout."

# the header shows the project's logo (or the Phoenix one), without the Phoenix version
LOGO='<.logo />
          <span class="sr-only">{gettext("Página inicial")}</span>' perl -0pi -e \
    's#<img src=\{~p"/images/logo\.svg"\} width="36" />\s*<span class="text-sm font-semibold">v\{Application\.spec\(:phoenix, :vsn\)\}</span>#$ENV{LOGO}#' "$layouts"
grep -q '<.logo />' "$layouts" || die "Could not replace the logo in $layouts."

# the links of the header to the Phoenix site are placeholders, and with them the pages scroll
# sideways on narrow screens: only the theme toggle stays
perl -0pi -e 's#(<div class="flex-none">\n)\s*<ul class="flex[^"]*">\n.*?</ul>\n#$1        <.theme_toggle />\n#s' "$layouts"
! grep -q 'phoenixframework' "$layouts" && grep -q '<\.theme_toggle />' "$layouts" \
    || die "Could not remove the Phoenix links from the header of $layouts."

# the light and dark buttons of the theme switcher apply the themes that theme.css names
THEME_HELPER='        // the themes behind the light and dark buttons (assets/css/theme.css)
        const applyTheme = (mode) => {
          const name = getComputedStyle(document.documentElement).getPropertyValue(`--ds-tema-${mode}`);
          document.documentElement.setAttribute("data-theme", name.trim() || mode);
          document.documentElement.setAttribute("data-theme-mode", mode);
        };

' perl -0pi -e 's/document\.documentElement\.setAttribute\("data-theme", (theme|systemTheme\(\))\)/applyTheme($1)/g; s/^( *const systemTheme =)/$ENV{THEME_HELPER}$1/m' "$root_layout"
grep -q 'applyTheme(theme)' "$root_layout" && grep -q 'applyTheme(systemTheme())' "$root_layout" \
    && grep -q 'const applyTheme' "$root_layout" \
    || die "Could not change the theme switcher of $root_layout."
sed -i -E 's/\[\[data-theme=(light|dark)\]_&\]/[[data-theme-mode=\1]_\&]/g' "$layouts"
grep -qF '[[data-theme-mode=light]_&]' "$layouts" && grep -qF '[[data-theme-mode=dark]_&]' "$layouts" \
    || die "Could not change the theme toggle of $layouts."

# animate only transform and opacity, and nothing under prefers-reduced-motion: the slider of
# the theme toggle and the show/hide transitions of the flash messages
perl -pi -e 's#\Q:left-1/3\E#:translate-x-full#; s#\Q:left-2/3\E#:translate-x-[200%]#; s#\Q:!left-0\E#:!translate-x-0#; s#\Qtransition-[left]\E#motion-safe:transition-transform#' "$layouts"
grep -qF ':translate-x-full' "$layouts" && grep -qF ':translate-x-[200%]' "$layouts" \
    && grep -qF ':!translate-x-0' "$layouts" && grep -qF 'motion-safe:transition-transform' "$layouts" \
    || die "Could not change the animation of the theme toggle in $layouts."
core_components="lib/${project_name}_web/components/core_components.ex"
sed -i 's/"transition-all /"motion-safe:transition-[opacity,translate,scale] /' "$core_components"
[[ $(grep -cF '"motion-safe:transition-[opacity,translate,scale] ' "$core_components") == 2 ]] \
    && ! grep -q 'transition-all' "$core_components" \
    || die "Could not change the transitions in $core_components."
# a long word in the flash, like an e-mail, would push its "×" off the screen
swap "$core_components" '        <div>
          <p :if={@title}' '        <div class="min-w-0 wrap-anywhere">
          <p :if={@title}'
# the flash of Phoenix is 320 px wide, more than a narrow screen has beside the margin of the toast
sed -i 's/max-w-80 sm:max-w-96/max-w-[calc(100vw-2rem)] sm:max-w-96/' "$core_components"
grep -qF 'max-w-[calc(100vw-2rem)] sm:max-w-96' "$core_components" \
    || die "Could not limit the width of the flash in $core_components."
# the "×" of the flash comes at 40% of the color of the text, under the 3:1 that an icon needs.
# At 80% it has it on the info and the error flash, light and dark
sed -i 's/opacity-40 group-hover:opacity-70/opacity-80 group-hover:opacity-100/' "$core_components"
grep -qF 'opacity-80 group-hover:opacity-100' "$core_components" \
    || die "Could not raise the contrast of the close button of the flash in $core_components."
# a long message under a field squeezes its icon, which has to keep its size
swap "$core_components" '<.icon name="lucide-circle-alert" class="size-5" />' \
    '<.icon name="lucide-circle-alert" class="size-5 shrink-0" />'
# at the top, where Phoenix puts it, an open flash covers the theme buttons, also with the focus
swap "$core_components" 'toast toast-top toast-end' 'toast toast-bottom toast-end'
# at the bottom, it covers what gets the focus by Tab. 11.5rem fits a flash of seven lines. Closed
# in a page without LiveView, the flash stays in the page with display: none. --flash-lift is set by
# a page that shows the flash higher up, like a prototype with its toolbar
cat >> assets/css/app.css <<'CSS'

/* The flash sits over the bottom of the page: while one is open, the browser scrolls a control that
   gets the focus to above it, and the page gets the room to scroll the last one up there.
   A page that shows the flash higher up says by how much in --flash-lift */
html:has(#flash-group .toast:not([hidden], [style*="display: none"])) {
  scroll-padding-bottom: calc(11.5rem + var(--flash-lift, 0px));
  body { padding-bottom: calc(6.5rem + var(--flash-lift, 0px)); }
}
CSS

# a multiple select with nothing chosen sends nothing: the error of a required list stays hidden,
# and editing keeps the old choices. A hidden field sends it anyway, as the checkbox does
swap "$core_components" '        <select
          id={@id}' '        <input
          :if={@multiple}
          type="hidden"
          name={@name}
          value=""
          disabled={@rest[:disabled]}
          form={@rest[:form]}
        />
        <select
          id={@id}'
# the message of an error is tied to its field (aria-describedby and aria-invalid): without that, a
# screen reader does not say it when the field gets the focus
perl -0pi -e 's{(def input\(%\{type: "checkbox"\}.*?)(?=  # Helper used by inputs)}{
    my $inputs = $1;
    $inputs =~ s/\{\@rest\}/{error_aria(\@rest, \@errors, \@id || \@name)}/g;
    $inputs =~ s{( +)<\.error :for=\{msg <- \@errors\}>\{msg\}</\.error>}
        {$1<.error :for={{msg, i} <- Enum.with_index(\@errors)} id={error_id(\@id || \@name, i)}>\n$1  {msg}\n$1</.error>}g;
    $inputs
}se' "$core_components"
[[ $(grep -cF '{error_aria(@rest, @errors, @id || @name)}' "$core_components") == 4 ]] \
    && [[ $(grep -cF 'id={error_id(@id || @name, i)}' "$core_components") == 4 ]] \
    || die "Could not tie the error messages to the fields in $core_components."
swap "$core_components" '<p class="mt-1.5 flex gap-2 items-center text-sm text-error">' \
    '<p id={@id} class="mt-1.5 flex gap-2 items-center text-sm text-error">'
swap "$core_components" '  # Helper used by inputs to generate form errors' '  @doc false
  # the attributes of a control, plus the ones that tie it to the messages of its errors
  def error_aria(rest, [], _key), do: rest

  def error_aria(rest, errors, key) do
    ids = Enum.map(0..(length(errors) - 1), &error_id(key, &1))
    described = Enum.reject([rest[:"aria-describedby"] | ids], &is_nil/1)
    Map.merge(rest, %{"aria-invalid": "true", "aria-describedby": Enum.join(described, " ")})
  end

  @doc false
  def error_id(key, index), do: "#{key}-error-#{index}"

  # Helper used by inputs to generate form errors'
# Ecto casts that [""] to [], which validate_required accepts: in the schemas of the generators
# with a list, an empty one is a value not given
schema_template=priv/templates/phx.gen.schema/schema.ex.eex
mkdir -p "$(dirname "$schema_template")"
[[ -f "$schema_template" ]] || cp "deps/phoenix/$schema_template" "$schema_template"
swap "$schema_template" 'inspect(elem(&1, 0))) %>])
    |> validate_required(' 'inspect(elem(&1, 0))) %>]<%= if Enum.any?(schema.attrs, &match?({_, {:array, t}} when t in [:string, :integer], &1)) do %>, empty_values: [[] | empty_values()]<% end %>)
    |> validate_required('
# an array of another type (date, boolean…) has no input in the forms (field_values.eex): it is not
# required, and it has a cast of its own, where an empty list stays as it is given (a second cast
# takes the empty_values of the first one, unless it has its own)
swap "$schema_template" 'cast(attrs, [<%= Enum.map_join(schema.attrs, ' \
    'cast(attrs, [<% no_input = for {k, {:array, t}} <- schema.attrs, t not in [:string, :integer], do: k %><%= Enum.map_join(Enum.reject(schema.attrs, &(elem(&1, 0) in no_input)), '
swap "$schema_template" '    |> validate_required([<%= Enum.map_join(Mix.Phoenix.Schema.required_fields(schema), ' \
    '<%= if no_input != [] do %>    |> cast(attrs, <%= inspect(no_input) %>, empty_values: empty_values())
<% end %>    |> validate_required([<%= Enum.map_join(Enum.reject(Mix.Phoenix.Schema.required_fields(schema), &(elem(&1, 0) in no_input)), '
# so the LiveView tests cannot fill it in either
for action in create update; do
    swap "$live_test" "for {key, value} <- schema.params.$action" \
        "for {key, value} <- schema.params.$action, not match?({:array, t} when t not in [:string, :integer], schema.attrs[key])"
done

# with only lists without options, there is nothing to require or fill in: the generators refuse the
# resource. The first template that each one writes: controller.ex and show.ex of the pages,
# controller.ex of the JSON API, and of the context the schema or, with --no-schema, the context
context_templates=priv/templates/phx.gen.context
json_controller=priv/templates/phx.gen.json/controller.ex.eex
lists_only=("$schema_template" "$json_controller" "$context_templates/context.ex.eex"
    "$context_templates/access_no_schema.ex.eex" "$context_templates/access_no_schema_scope.ex.eex")
for file in "${lists_only[@]}"; do
    mkdir -p "$(dirname "$file")"
    [[ -f "$file" ]] || cp "deps/phoenix/$file" "$file"
done
for file in "$controller" "$show" "${lists_only[@]}"; do
    printf '%s%s\n' "$(<templates/generators/lists_only.eex)" "$(<"$file")" >"$file"
done
# a list with nothing selected sends [""] from the browser. The LiveView tests of a resource with
# only lists send it too: without it, the params do not have the resource
swap "$live_test" 'Mix.Phoenix.Schema.invalid_form_value()} %>' \
    'Mix.Phoenix.Schema.invalid_form_value()} %><% lists_only = Enum.all?(schema.attrs, &match?({_, {:array, _}}, &1)) %><%= if lists_only do %>
  # nothing selected in the lists, as the browser sends it
  @nothing_selected <%= inspect(Map.new(for {key, {:array, t}} <- schema.attrs, t in [:string, :integer], do: {key, [""]})) %><% end %>'
swap "$live_test" '|> render_change() =~' \
    '|> render_change(<%= if lists_only do %><%= schema.singular %>: @nothing_selected<% end %>) =~'

# the tests of both generators see the <.error_summary> show up after a save that fails: in the
# LiveView ones, not while the person is still typing. "Corrija " is only in its title
perl -0pi -e '$n += s{^( +assert form_live\n +\|> form\(("#<%= schema\.singular %>-form", <%= schema\.singular %>: \@invalid_attrs)\)\n +\|> render_change\(([^\n]*)\) =~ [^\n]*\n)}
    {$1\n      refute render(form_live) =~ "Corrija "\n\n      assert form_live\n             |> form($2)\n             |> render_submit($3) =~ "Corrija "\n}mg; END { exit($n != 3) }' "$live_test" \
    || die "Could not check the error summary in $live_test."
perl -0pi -e '$n += s{(: \@invalid_attrs\)\n +assert html_response\(conn, 200\) =~ [^\n]*\n)}
    {$1      assert html_response(conn, 200) =~ "Corrija "\n}g; END { exit($n != 2) }' "$html_test" \
    || die "Could not check the error summary in $html_test."

# the messages of Phoenix in the layout and in core_components, in Portuguese
swap "$layouts" "We can't find the internet" 'Sem conexão com a internet'
swap "$layouts" 'gettext("Attempting to reconnect")' 'gettext("Tentando reconectar")'
swap "$layouts" 'gettext("Something went wrong!")' 'gettext("Algo deu errado")'
swap "$core_components" 'gettext("close")' 'gettext("Fechar")'

# the error pages of Phoenix answer with the English reason of the status ("Not Found")
error_html="lib/${project_name}_web/controllers/error_html.ex"
swap "$error_html" '  # The default is to render a plain text page based on
  # the template name. For example, "404.html" becomes
  # "Not Found".
  def render(template, _assigns) do
    Phoenix.Controller.status_message_from_template(template)
  end' '  # The default is to render a plain text page. Add a clause for a status that
  # deserves its own message.
  def render("403.html", _assigns), do: gettext("Acesso negado")
  def render("404.html", _assigns), do: gettext("Página não encontrada")
  def render("500.html", _assigns), do: gettext("Erro interno do servidor")
  def render(_template, _assigns), do: gettext("Não foi possível atender o pedido")'
error_html_test="test/${project_name}_web/controllers/error_html_test.exs"
swap "$error_html_test" '"Not Found"' '"Página não encontrada"'
swap "$error_html_test" '"Internal Server Error"
  end' '"Erro interno do servidor"
  end

  test "renders 403.html and, for the other statuses, a general message" do
    assert render_to_string('"${web_module}"'.ErrorHTML, "403", "html", []) == "Acesso negado"

    assert render_to_string('"${web_module}"'.ErrorHTML, "400", "html", []) ==
             "Não foi possível atender o pedido"
  end'

# screen prototypes under /dev/prototypes (see templates/prototypes) and the design system
# generator at /design-system (see templates/design_system): LiveViews in dev/, compiled in dev
# and test only
perl -0pi -e 's/  defp elixirc_paths\(:test\), do: \["lib", "test\/support"\]\n/  # dev\/ holds the screen prototypes; it is not compiled in production\n  defp elixirc_paths(:test), do: ["lib", "test\/support", "dev"]\n  defp elixirc_paths(:dev), do: ["lib", "dev"]\n/' mix.exs
grep -q 'defp elixirc_paths(:dev), do: \["lib", "dev"\]' mix.exs \
    || die "Could not add dev/ to the elixirc_paths of mix.exs."
for env in dev test; do
    printf '\n# screen prototypes under /dev/prototypes\nconfig :%s, :prototypes, true\n' "$project_name" >> "config/${env}.exs"
done
export PROTOTYPE_ROUTES="
  # screen prototypes with fake data (see \"Prototypes\" in AGENTS.md) and the design system
  # generator, which writes to the project: dev and test only
  if Application.compile_env(:${project_name}, :prototypes) do
    scope \"/dev\", ${web_module}.Prototypes do
      pipe_through :browser

      live_session :prototypes do
        live \"/prototypes\", IndexLive
        live \"/prototypes/frame\", FrameLive
      end
    end

    scope \"/design-system\", ${web_module}.DesignSystem do
      pipe_through :browser

      live_session :design_system do
        live \"/\", Live
      end

      live_session :design_system_preview, root_layout: {${web_module}.DesignSystem.PreviewLayout, :root} do
        live \"/preview/:screen\", PreviewLive
      end

      get \"/files/fonts/:name\", FileController, :font
      get \"/files/logo/:name\", FileController, :logo
    end
  end
"
perl -0pi -e 's/(forward "\/mailbox", Plug.Swoosh.MailboxPreview,\n.*?\n    end\n  end\n)/$1$ENV{PROTOTYPE_ROUTES}/s' "$router"
grep -q 'live_session :prototypes do' "$router" || die "Could not add the prototype routes to $router."
# the URLs the app builds, like the links of its emails, use the port published on the host
# (docker-compose.yaml passes it), not the one the server listens on inside the container
export HOST_URL_CONFIG="  # URLs built by the app, like the links of its emails, use the port published on the host
  # (APP_HOST_PORT in .env); the server listens on PORT, inside the container
  if port = System.get_env(\"APP_HOST_PORT\") do
    config :${project_name}, ${web_module}.Endpoint, url: [port: String.to_integer(port)]
  end

"
perl -0pi -e 's/^(if config_env\(\) == :dev do\n)/$1$ENV{HOST_URL_CONFIG}/m' config/runtime.exs
grep -qF 'System.get_env("APP_HOST_PORT")' config/runtime.exs \
    || die "Could not set the port of the URLs in config/runtime.exs."
live_reload_line=$(grep -n '(controllers|live|components)' config/runtime.exs | cut -d: -f1)
[[ -n "$live_reload_line" ]] || die "Could not find the live_reload patterns in config/runtime.exs."
sed -i "${live_reload_line}s/\$/,/" config/runtime.exs
sed -i "${live_reload_line}a\\        # Screen prototypes\\n        ~r\"dev/.*\\\\.(ex|heex)\$\"E" config/runtime.exs
grep -qF '~r"dev/.*\.(ex|heex)$"E' config/runtime.exs \
    || die "Could not add the prototypes to the live_reload patterns."
sed -i "s|^@source \"../../lib/${project_name}_web\";\$|&\n@source \"../../dev\";|" assets/css/app.css
grep -qx '@source "../../dev";' assets/css/app.css || die "Could not add dev/ to the Tailwind sources."
sed -i 's|"{config,lib,test}/\*\*/\*.{heex,ex,exs}"|"{config,dev,lib,test}/**/*.{heex,ex,exs}"|' .formatter.exs
grep -qF '{config,dev,lib,test}' .formatter.exs || die "Could not add dev/ to .formatter.exs."
cp templates/credo.exs .credo.exs
mkdir -p "dev/${project_name}_web/prototypes"
for file in prototypes.ex prototypes/index_live.ex prototypes/frame_live.ex; do
    sed "s/__APP_WEB_MODULE__/$web_module/g" "templates/prototypes/$(basename "$file")" \
        > "dev/${project_name}_web/$file"
done
sed "s/__APP_WEB_MODULE__/$web_module/g" templates/prototypes/prototypes_test.exs \
    > "test/${project_name}_web/prototypes_test.exs"
mkdir -p "dev/${project_name}_web/design_system" "test/${project_name}_web/design_system" \
    "lib/${project_name}_web/components/ui"
# the name shown when there is no logo: my_app -> My App
app_title=$(sed -E 's/_+/ /g; s/(^| )([a-z])/\1\u\2/g' <<< "$project_name")
render() {
    sed "s/__APP_WEB_MODULE__/$web_module/g; s/__APP__/$project_name/g; s/__APP_TITLE__/$app_title/g" "$1" > "$2"
}
for file in templates/design_system/*.ex; do
    render "$file" "dev/${project_name}_web/design_system/$(basename "$file")"
done
for file in templates/design_system/tests/*.exs; do
    render "$file" "test/${project_name}_web/design_system/$(basename "$file")"
done
# mix precommit fails on a screen that does not use the components or the colors of the theme
render templates/interface_rules_test.exs "test/${project_name}_web/interface_rules_test.exs"

# the home page of phx.new is an English page about Phoenix: a plain one, with the components
render templates/pages/home.html.heex "lib/${project_name}_web/controllers/page_html/home.html.heex"
swap "test/${project_name}_web/controllers/page_controller_test.exs" \
    '"Peace of mind from prototype to production"' '"Esta página inicial ainda não tem conteúdo."'

# the components of the application (see templates/components), imported in every template
for file in templates/components/ui/*.ex; do
    render "$file" "lib/${project_name}_web/components/ui/$(basename "$file")"
done
render templates/components/ui.ex "lib/${project_name}_web/components/ui.ex"
# amounts in reais, typed and shown as "1.234,56": the :decimal of Ecto does not read the comma
if [[ "$use_ecto" == y ]]; then
    mkdir -p "lib/${project_name}" "test/${project_name}"
    sed "s/__APP_MODULE__/$app_module/g" templates/money.ex > "lib/${project_name}/money.ex"
    sed "s/__APP_MODULE__/$app_module/g" templates/money_test.exs > "test/${project_name}/money_test.exs"
fi
web_file="lib/${project_name}_web.ex"
sed -i -E "s/^( *)import ${web_module}\.CoreComponents\$/&\n\1use ${web_module}.UI/" "$web_file"
grep -q "use ${web_module}.UI" "$web_file" || die "Could not import the components in $web_file."

# the button of core_components gets the colors, styles and sizes of daisyUI, and the header
# wraps its actions and long words (like an e-mail in the title) on narrow screens
# (the third wrap-anywhere counted below is the one of the flash)
BUTTON_COMPONENT=$(<templates/components/button.ex) perl -0pi -e \
    's/  \@doc """\n  Renders a button with navigation support\..*?\n  def button\(.*?\n  end\n/$ENV{BUTTON_COMPONENT}\n/s' \
    "$core_components"
grep -q 'attr :size, :string, values: ~w(xs sm md lg xl)' "$core_components" \
    || die "Could not replace the button component in $core_components."
perl -pi -e 's/(<h1 class="text-lg font-semibold leading-8)"/$1 wrap-anywhere"/; s/(\@subtitle != \[\]\} class="text-sm text-base-content\/70)"/$1 wrap-anywhere"/; s/\@actions != \[\] && "flex items-center justify-between gap-6", "pb-4"/\@actions != [] && "flex flex-wrap items-center justify-between gap-x-6 gap-y-2", "pb-4"/; s/<div class="flex-none">\{render_slot\(\@actions\)\}<\/div>/<div class="flex flex-wrap gap-2">{render_slot(\@actions)}<\/div>/' \
    "$core_components"
grep -qF 'flex flex-wrap items-center justify-between gap-x-6' "$core_components" \
    && grep -qF '<div class="flex flex-wrap gap-2">{render_slot(@actions)}</div>' "$core_components" \
    && [[ $(grep -c 'wrap-anywhere' "$core_components") == 3 ]] \
    || die "Could not change the header component in $core_components."

# and the table gets a frame, numeric columns, stacked rows on narrow screens and selection
TABLE_COMPONENT=$(<templates/components/table.ex) perl -0pi -e \
    's/  \@doc """\n  Renders a table with generic styling\..*?\n  def table\(assigns\) do\n.*?\n  end\n/$ENV{TABLE_COMPONENT}\n/s' \
    "$core_components"
grep -qF 'attr :selected, :list' "$core_components" \
    || die "Could not replace the table component in $core_components."

# a row of a stream that leaves (deleted here or in another tab) must not take the focus with it
cp templates/components/row_focus.js assets/js/row_focus.js
topbar='import topbar from "../vendor/topbar"'
swap assets/js/app.js "$topbar" "$topbar
import rowFocus from \"./row_focus\""
hooks='  hooks: {...colocatedHooks},'
swap assets/js/app.js "$hooks" "$hooks
  dom: rowFocus,"

# with novalidate (see the generators), a number or date typed wrong would reach the server empty
cp templates/components/bad_input.js assets/js/bad_input.js
swap assets/js/app.js "$topbar" "$topbar
import \"./bad_input\""

# the focus of a radio or checkbox that a patch moves, which LiveView only gives back to other fields
cp templates/components/choice_focus.js assets/js/choice_focus.js
swap assets/js/app.js "$topbar" "$topbar
import choiceFocus from \"./choice_focus\""
swap assets/js/app.js '  dom: rowFocus,' '  dom: choiceFocus(rowFocus),'

# after a save that fails, the focus goes to the <.error_summary>, which may be off the screen
cp templates/components/error_focus.js assets/js/error_focus.js
swap assets/js/app.js "$topbar" "$topbar
import \"./error_focus\""

# one stop of Tab for the days of the <.calendar>, and the arrows between them
cp templates/components/calendar_keys.js assets/js/calendar_keys.js
swap assets/js/app.js "$topbar" "$topbar
import \"./calendar_keys\""

# Layouts.app limits the width only when asked to: forms and settings keep a readable one
WIDTH_ATTR='  attr :width, :string,
    default: "full",
    values: ~w(sm xl 2xl full),
    doc: "of the content: sm for log in, xl for forms, 2xl for settings"

' WIDTH_CLASS='    widths = %{"sm" => "max-w-sm", "xl" => "max-w-xl", "2xl" => "max-w-2xl", "full" => nil}
    assigns = assign(assigns, width_class: widths[assigns.width])

' perl -0pi -e 's/^(  slot :inner_block, required: true\n\n  def app\(assigns\) do\n)/$ENV{WIDTH_ATTR}  slot :inner_block, required: true\n\n  def app(assigns) do\n$ENV{WIDTH_CLASS}/m; s/<div class="mx-auto max-w-2xl space-y-4">/<div class={["mx-auto space-y-4", \@width_class]}>/' "$layouts"
grep -qF 'attr :width, :string' "$layouts" && grep -qF 'width_class: widths' "$layouts" \
    && grep -qF '<div class={["mx-auto space-y-4", @width_class]}>' "$layouts" \
    || die "Could not add the width option to $layouts."

# log in, sign up and confirmation show only their card when there is no session: Layouts.app can
# leave out the header, and the account menu of phx.gen.auth hides itself on such a page (by CSS:
# the root layout is only drawn on a page load, not on a LiveView navigation)
HEADER_ATTR='  attr :header, :boolean,
    default: true,
    doc: "false on a page with only its content, as the ones to log in and sign up"

' perl -0pi -e 's/^(  slot :inner_block, required: true\n\n  def app\(assigns\) do\n)/$ENV{HEADER_ATTR}$1/m' "$layouts"
sed -i 's/<header class="navbar/<header :if={@header} class="navbar/; s/<main id="main-content"/& data-no-header={!@header}/' "$layouts"
grep -qF 'attr :header, :boolean' "$layouts" && grep -qF '<header :if={@header}' "$layouts" \
    && grep -qF '<main id="main-content" data-no-header={!@header}' "$layouts" \
    || die "Could not add the header option to $layouts."
if [[ "$use_auth" == y ]]; then
    swap "$root_layout" '<ul class="menu menu-horizontal ' \
        '<ul class="[body:has([data-no-header])_&]:hidden menu menu-horizontal '
fi

# daisyUI is the base here: drop the Phoenix guideline against it
sed -i '/^- \*\*Always\*\* manually write your own tailwind-based components instead of using daisyUI/d' AGENTS.md
! grep -q 'instead of using daisyUI' AGENTS.md || die "Could not remove the daisyUI guideline from AGENTS.md."

# production image (Dockerfile; the development one is Dockerfile.dev) and release scripts
docker compose run --rm --no-deps app_service sh -c "mix phx.gen.release --docker" </dev/null
[[ -f Dockerfile ]] || die "Could not generate the production Dockerfile."
# upgrade the Debian packages of the final stage (the runner image is pinned to a date and
# Trivy fails the CI on its fixed CVEs)
sed -i '/AS final/,/apt-get install/ s/^RUN apt-get update \\$/RUN apt-get update \\\n  \&\& apt-get upgrade -y \\/' Dockerfile
sed -n '/AS final/,$p' Dockerfile | grep -A1 '^RUN apt-get update' | grep -q 'apt-get upgrade -y' \
    || die "Could not add apt-get upgrade to the production Dockerfile."

# development and the CI use the image of the builder stage, so they run the same Elixir, OTP
# and Debian as production; scripts/check-images.sh keeps the three aligned in the CI
dev_image=$(bash templates/check-images.sh --print) \
    || die "Could not read the builder image from the production Dockerfile."
elixir_version=$(sed -nE 's/^ARG ELIXIR_VERSION="?([^"]+)"?$/\1/p' Dockerfile)
otp_version=$(sed -nE 's/^ARG OTP_VERSION="?([^"]+)"?$/\1/p' Dockerfile)
sed "s|__DEV_IMAGE__|$dev_image|" templates/Dockerfile.dev > Dockerfile.dev
sed -i "s|__DEV_IMAGE__|$dev_image|" .github/workflows/ci.yml
mkdir -p scripts
cp templates/check-images.sh scripts/check-images.sh
cp templates/skill-signals.sh scripts/skill-signals.sh
chmod +x scripts/check-images.sh scripts/skill-signals.sh
scripts/check-images.sh >/dev/null || die "Dockerfile.dev and ci.yml do not use the builder image."

# format the changed files
docker compose run --rm --no-deps app_service sh -c "mix format"

# warn about icons missing from templates/icons/icons.map (e.g. after a Phoenix upgrade);
# hero-content and hero-overlay are classes of daisyUI's hero component, not icons
missing_icons=$(grep -rhoE 'hero-[a-z0-9-]+' lib priv/templates AGENTS.md | grep -vxE 'hero-(content|overlay)' | sort -u)
if [[ -n "$missing_icons" ]]; then
    printf "Warning: Heroicons without a Lucide equivalent in templates/icons/icons.map:\n%s\n" "$missing_icons"
fi

# rebuild the app image from the project's Dockerfile.dev. _build was compiled in the template's
# image (Alpine, musl): compile it again in the new one
rm -rf _build
docker compose build app_service

# from here on the template folder is renamed
restore_hint="The project was created at $new_project_path, but the last steps did not finish."

# rename current folder with project's name, and point the registry to it: both
# under the lock, or another run could take this project as deleted in between
lock_registry
mv "$(pwd)" "$new_project_path"
cd "$new_project_path"
register_ports "$new_project_path"
unlock_registry

mv dev.sh scripts/

# the template's own files (its license, CI and Dependabot config are not the project's)
rm run.sh
rm docker.sh
rm e2e.sh
rm LICENSE
rm .github/workflows/template.yml
rm -rf templates
# design context (/impeccable) and browser output (playwright-cli) of the template itself
rm -rf PRODUCT.md DESIGN.md .impeccable .playwright-cli
# the Haiku subagent of the template itself
rm -rf .claude/agents

# the template version this project comes from (see "Trazer melhorias do template" in README.md)
yes_no_flag() { if [[ $1 == y ]]; then echo "--$2"; else echo "--no-$2"; fi; }
cat > .phx_dev_env <<EOF
# phx_dev_env template this project was generated from (see "Trazer melhorias do template" in README.md)
template_commit=$template_commit
generated_at=$(date +%F)
flags=$(yes_no_flag "$use_ecto" ecto) $(yes_no_flag "$use_uuid" uuid) $(yes_no_flag "$use_auth" auth)
phx_new=$phx_version
elixir=$elixir_version
otp=$otp_version
lucide=$lucide_version
mattpocock_skills_tested=$mattpocock_skills_tested
EOF

# delete old git files
rm -rf .git
# the default branch is main; git older than 2.28 has no -b and ignores init.defaultBranch,
# so symbolic-ref sets it there (the config only silences the hint on newer versions)
git -c init.defaultBranch=main init
git symbolic-ref HEAD refs/heads/main
git config core.hooksPath .githooks

printf "\nProject created at %s\n" "$new_project_path"
if [[ "$use_ecto" == y ]]; then
    printf "App: http://localhost:%s | Database: localhost:%s\n" "$APP_HOST_PORT" "$DB_HOST_PORT"
else
    printf "App: http://localhost:%s\n" "$APP_HOST_PORT"
fi
printf "Run: cd %s && ./scripts/dev.sh\n" "$new_project_path"
