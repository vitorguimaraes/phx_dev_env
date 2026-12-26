## Development environment (Docker)

Elixir, Erlang and Mix are **not installed on the host**. They only exist inside the
`__APP_CONTAINER__` container. Files are shared with the host through a volume, so edit
them normally, but run every `mix`, `iex` and `make` command inside the container:

- Start the services: `docker compose up -d`
- Run a command: `docker exec __APP_CONTAINER__ mix <task>` (e.g. `docker exec __APP_CONTAINER__ mix test`)
- After changing dependencies in `mix.exs`: `docker exec __APP_CONTAINER__ mix deps.get`
- Before committing: `docker exec __APP_CONTAINER__ mix precommit`
- **Never** run `mix` on the host or install Elixir/Erlang locally
- **Never** use `./scripts/dev.sh` (it opens an interactive shell)
- The dev server is started by the developer with `make app` (interactive); check if it is
  running with `curl -s -o /dev/null -w "%{http_code}" http://localhost:__APP_HOST_PORT__`
<!-- db:start -->
- `mix precommit` and `mix test` require the database running (`docker compose up -d`)
- The database host is `db_service` (Docker network); **do not** change it to `localhost`
  in `config/dev.exs` or `config/test.exs`
- Database credentials come from `.env`, which is not committed
<!-- db:end -->
- When adding a new variable to `.env` (not committed), also add it to `.env.example`
- `Dockerfile.dev` is the development image (used by `docker-compose.yaml`); `Dockerfile` is
  the production release image (`mix phx.gen.release --docker`). When adding a system package
  needed at runtime, add it to both
- `Dockerfile.dev` and the CI container (`.github/workflows/ci.yml`) use the image of the builder
  stage of `Dockerfile`, so development, CI and production run the same Elixir, OTP and Debian.
  When upgrading them, change the three files in the same commit and run
  `scripts/check-images.sh` (the CI runs it too); then rebuild the image with
  `docker compose build app_service`

## Dependency docs

- Before using a function or option of a dependency (Phoenix, LiveView, Ecto and others), read
  its docs in the source under `deps/<package>/lib`, which is the version in `mix.lock` (e.g.
  `grep -n "def stream_async" -B60 deps/phoenix_live_view/lib/phoenix_live_view.ex`). `deps/` is
  shared with the host, so read it with the normal tools. Do not rely on memory for APIs that
  may have changed
<!-- db:start -->
- Ecto.Repo functions are callbacks: look for `@callback insert_all` in
  `deps/ecto/lib/ecto/repo.ex`
<!-- db:end -->

## Scope of changes

- Change only what the task needs: do not rename, restructure or "improve" the code, comments
  or files next to it, and follow the style of the code around the change. Every changed line
  should trace back to the task. A refactoring is a task of its own (e.g. from
  `/improve-codebase-architecture`), never a side effect of another one
- Remove the imports, aliases, variables and functions that your change left unused. When you
  notice dead code that was already there, tell the developer instead of deleting it

## Commits

- Commit at the end of each completed task, only after
  `docker exec __APP_CONTAINER__ mix precommit` passes. Never commit with failing checks.
  It compiles with warnings as errors, formats, runs Credo, Sobelow, `mix deps.audit`
  (dependencies with known vulnerabilities; needs internet), `mix hex.audit` (dependencies
  retired by their authors) and the tests
- CI (`.github/workflows/ci.yml`) runs the same checks on every push and pull request;
  when adding a check to `mix precommit`, add it to the CI too
- Make atomic commits: one logical change per commit; split independent changes
- Format (enforced by `.githooks/commit-msg`): `<gitmoji> <type>(<scope>): <description>`
  - `<scope>` is optional; use the context name (e.g. `accounts`, `blog`)
  - `<description>`: English, imperative mood, lowercase, no trailing period
  - Subject line up to 72 characters
  - Types: ✨ feat, 🐛 fix, ♻️ refactor, ⚡️ perf, ✅ test, 📝 docs, 🎨 style,
    📦 build, 👷 ci, 🔧 chore, ⏪ revert
  - Examples: `✨ feat(accounts): add password reset via email`,
    `🐛 fix(blog): prevent duplicate slugs on post update`
- Add a body only when the reason for the change is not obvious; explain why, not what
- Breaking changes: add `!` after the type/scope and a `BREAKING CHANGE:` line in the body
- **Never** push unless the developer explicitly asks
- **Never** commit `.env`, use `--no-verify`, `push --force` or amend pushed commits

## Tests

- Every new feature ships with tests in the same commit
- Every bug fix starts with a failing test that reproduces the bug; only then fix it
- Required tests:
  - Contexts: every public function, covering success and error paths
    (invalid changeset, record not found)
  - LiveViews: rendering, events (`phx-click`, `phx-submit`, `phx-change`) and navigation
  - Controllers and JSON APIs: status, response body and authorization
  - Authorization: always test that a user cannot access another user's data
- Test data: use and extend the fixtures in `test/support/fixtures`; do not add ExMachina
- External HTTP calls: stub them with `Req.Test`; tests must never hit real external services
- Run the tests with `docker exec __APP_CONTAINER__ mix test` (or `mix test <file>`)
- There is no coverage threshold; use `mix test --cover` only to inspect coverage

## UI

- daisyUI is the base of the interface: build screens with the components of
  `__APP_MODULE__Web.UI` (`__APP_WEB__/components/ui/`) and of `core_components.ex`, which use
  daisyUI classes with the theme of the project
- Use **only theme colors**: `primary`, `secondary`, `accent`, `neutral`, `base-100/200/300`,
  `base-content`, `info`, `success`, `warning`, `error` (and their `-content` variants; opacity
  modifiers like `bg-primary/10` are fine)
- **Never** use palette colors (`bg-blue-500`, `text-gray-700`) or hex values
- Reuse a component before writing markup. A new component or variant needs the developer's
  approval, `attr` and `slot` with `values:`, and a file `design/componentes/<name>.md`
- Reusable UI goes in function components with `attr` and `slot` in
  `__APP_WEB__/components/`; never duplicate markup between pages
- Write every class in full: Tailwind does not generate classes built at run time, such as
  `"btn-#{color}"`
- Mobile-first and responsive on every page
- Prefer what the browser does natively (`<dialog>`, the `popover` attribute, CSS transitions
  and scroll features) over a JS hook written by hand. When the `modern-web-guidance` skill is
  available, search it before writing JS or CSS for a UI behavior, and apply its guides within
  these rules (theme colors only, no inline event handlers)
<!-- db:start -->
- Amounts in reais use the type `__APP_MODULE__.Money` (`lib/__APP__/money.ex`), never a bare
  `:decimal` field, which does not read "12,50": `field :price, __APP_MODULE__.Money` in the schema
  (`add :price, :decimal` in the migration; a generator takes `price:decimal`, then change the type
  of the field), a text input with `value={__APP_MODULE__.Money.input_value(@form[:price].value)}`
  and `inputmode="decimal"`, and `__APP_MODULE__.Money.format/1` to show it ("R$ 1.234,56")
<!-- db:end -->
- Accessibility: every input has a `label`, icon-only buttons have `aria-label`
- When reviewing with the `web-design-guidelines` skill (optional), these conventions win over
  its rules, which assume React and English text:
  - Text is Brazilian Portuguese: use sentence case ("Novo pedido", not Title Case), keep
    first-person labels such as "Meus pedidos" and write "e", not "&"
  - This is LiveView, not React: skip the hydration and `useState` rules; read `<Link>` as
    `<.link>`, `onKeyDown` as `phx-keydown`, state in the URL as `handle_params/3` with `patch`,
    and virtualized lists (`virtua`) as `stream/3` or pagination
  - Format dates and numbers in Elixir (e.g. `Calendar.strftime/3`), not with a JS hook for
    `Intl.*`; dates are dd/mm/aaaa, with the time dd/mm/aaaa HH:MM
  - Do not add `preconnect` or any other external origin (see "Security")
- Icons: always `<.icon name="lucide-...">` with a **literal, full name**
  (e.g. `lucide-shopping-cart`); never build icon names dynamically, because
  Tailwind only generates CSS for names it finds in the source code
- Before using an icon, check that `deps/lucide/icons/<name>.svg` exists; to find
  icons by meaning, search the tags in the JSON files
  (e.g. `grep -l '"cart"' deps/lucide/icons/*.json`)
- Heroicons are not installed; generators already produce Lucide icons through the
  custom templates in `priv/templates/`
- When upgrading Phoenix, compare `priv/templates/` with the new generator templates

## Browser check (usability and UI)

LiveView tests do not see the layout or run JavaScript. After building or changing a screen or
a prototype, and before handing it to the developer, use it in the browser with the
`playwright-cli` skill (`.claude/skills/playwright-cli/SKILL.md`), with the app running at
`http://localhost:__APP_HOST_PORT__`:

- Every state in scope, at a mobile (320 px) and a desktop (1280 px) width: nothing cut,
  overlapping or scrolling sideways
- Light and dark themes: text and focus stay visible
- Keyboard only: logical Tab order, visible focus, `Esc` closes dialogs and focus returns
- The main flow as a user would do it, including a wrong input: each action gives feedback and
  each error says how to recover
- No errors in the browser console (CSP violations show up there)
- For a ticket, the real route looks like the prototype states it lists

Fix what you find, and say what you checked and what you could not. Prefer `snapshot`, which
is cheaper; take a screenshot only to judge something visual. This check replaces neither the
tests nor the developer's review: only the developer sets `approved` and `reviewed`. If the
`playwright-cli` command is missing, tell the developer how to install it (see "Ferramentas"
in `README.md`); never install it yourself.
<!-- auth:start -->

To reach a screen behind the login, register a test account at `/users/register` and open the
access link in `/dev/mailbox`.
<!-- auth:end -->

This check is of the screen you built. Once the last ticket of a spec is done, tell the
developer that `/test-screens <spec>`, in a new conversation, comes before the pull request: it
tests the screens together, for bugs and inconsistencies
(`.claude/skills/test-screens/SKILL.md`; agents without skills follow that file).

## Security

- Fix the issues reported by Credo and Sobelow; **never** disable a check, add
  `# sobelow_skip` or change `.sobelow-skips` without asking the developer
- When `mix deps.audit` reports a vulnerable dependency, or `mix hex.audit` a retired one,
  update it (`mix deps.update <dep>`); if there is no fixed version yet, tell the developer
  instead of ignoring it
- Before a pull request (or a direct push), run the `/security-review` skill when the changes
  touch `lib/`, `config/` or `priv/repo/migrations/`; fix what it finds, and ask the developer
  when a fix changes a rule. `/implement-spec` runs it once, at the end
- When the `security-audit` skill (Cloudflare) is installed, it also matches requests for the
  security review of a change: for the pull request, run `/security-review` instead. Run a
  `security-audit` full audit only when the developer asks for one, and never fix its findings
  directly: each confirmed finding becomes a ticket (`/to-tickets`)
- When the `lgpd-skills` (LGPD) skills are installed, use them to diagnose and to write the
  documents (e.g. the privacy policy). Each gap that needs code becomes a ticket
  (`/to-tickets`), built with this project's stack, not with the Prisma examples of the skills
- **Never** commit secrets (API keys, tokens, passwords): they go in `.env` and are read in
  `config/runtime.exs`. When the CI's gitleaks job finds one, tell the developer to revoke it
  first (it is already on GitHub), and only then remove it from the code
- The CI also scans the production image with Trivy (on `main` and weekly). When it fails,
  update the base images of the `Dockerfile` (the `ELIXIR_VERSION`, `OTP_VERSION` and
  `DEBIAN_VERSION` args), together with `Dockerfile.dev` and the CI container (see "Development
  environment"); when there is no fixed version yet, tell the developer
<!-- db:start -->
- When Dependabot updates the Postgres image of `docker-compose.yaml`, update the `db_service`
  image of `.github/workflows/ci.yml` in the same pull request
<!-- db:end -->
- The Content-Security-Policy is set by `__APP_WEB__/plugs/content_security_policy.ex`, with a
  new nonce per request. Inline scripts need `nonce={@csp_nonce}`; prefer code in
  `assets/js` (or LiveView colocated hooks) and **never** use inline event handlers
  (`onclick=`) or `javascript:` URLs, which the policy blocks
- When adding an external resource (CDN script, font, image host, analytics, iframe), add only
  that origin to the matching directive, and only after the developer agrees to use it
<!-- nologin:start -->
- This project was created without authentication. If the developer asks for it, run
  `mix phx.gen.auth Accounts User users --live` and `mix deps.get`. `mix precommit` fails
  right after, and the same task fixes it:
  - the screens of `__APP_WEB__/live/user_live/` come with plain HTML and English text: rewrite
    them with the UI components and in Portuguese, following the "Interface" section, and update
    their tests
  - add a `@moduledoc` to `__APP_WEB__/user_auth.ex` and `lib/__APP__/accounts/user_notifier.ex`
  - in the generated tests, expect the Ecto errors in pt_BR, as in `errors.po`
  - in `__APP_WEB__/components/layouts/root.html.heex`, move the account menu after the
    "Pular para o conteúdo" link, which must stay the first focus

  Its messages and e-mails also come in English, which no check catches: translate them, with
  their tests, in the same task (see "Language")
<!-- nologin:end -->
<!-- auth:start -->
- Authentication was generated by `mix phx.gen.auth` (`Accounts` context, `User` schema,
  LiveView pages). Protect new routes with the `:require_authenticated_user` pipeline and
  the `{__APP_MODULE__Web.UserAuth, :require_authenticated}` `on_mount` hook, and scope every
  query to `current_scope.user` (see the authentication rules below)
- Its screens, messages and e-mails are already in Brazilian Portuguese, through `gettext`
  (see "Language")
<!-- auth:end -->

## Domain, specs and screens

- `GLOSSARY.md`, when it exists, is the source of the domain terms: use them in the names of
  contexts, schemas and functions. Each entry has the term in Portuguese, its English name in
  the code and a definition in Portuguese (e.g. "**Pedido** (`Order`): ..."). When a new term
  appears, or one conflicts with the glossary, ask the developer before using it and record
  the answer there. Architectural decisions go in `docs/adr/`
- Every screen comes from the user stories of a spec (an issue or a file in `docs/`). Before
  adding a screen to `docs/ui/screens.md`, find its spec; when there is none, ask the
  developer instead of inventing requirements
- List the screens of a spec with the `screens` skill (`.claude/skills/screens/SKILL.md`;
  agents without skills follow that file):
  - every story with a user interface has Given/When/Then acceptance criteria for the main
    path and, when they can happen, the empty and error states
  - specs with two or more screens get a flow in `docs/ui/flows/<spec-slug>.md`
  - the developer decides which screens are `Prototype: required`
- A spec is defined once its screens are listed. Its `required` screens are then prototyped
  and approved, and only after that is it broken into tickets
- Every acceptance criterion of a screen has a LiveView test
- When the developer asks what to do next or where the project stands, use the `next-step`
  skill (`.claude/skills/next-step/SKILL.md`): it reads the state and recommends one skill

## Tickets (tracer bullets)

- Every ticket is a tracer bullet: a thin path through every layer it needs (migration,
  schema and changeset, context function, route and LiveView rendering the approved
  component, and the LiveView tests of its criteria), landed with `mix precommit` green and
  visible in the browser. Never slice by layer (one ticket for the schemas, another for the
  LiveViews). The only exceptions are prefactoring (make the change easy first) and wide
  refactors, sequenced as expand, migrate and contract
- The first ticket of a spec is its skeleton: the main path of its central screen, with the
  smallest context function that feeds it and the test of the main criterion. It blocks the
  other tickets of that screen
- The tickets of a screen are sliced by its acceptance criteria, which are also its prototype
  states: each ticket points to the screen's entry in `docs/ui/screens.md`, lists the
  Given/When/Then criteria it closes and, for `Prototype: required`, the states to compare
  (`/dev/prototypes/<path>?state=<state>`). Every criterion belongs to exactly one ticket
- A ticket is done when its criteria pass as LiveView tests and the real route looks like the
  prototype states it lists
- A screen moves to `implemented` only when the last ticket that covers it is closed; until
  then it keeps its status
- Build each ticket test-first with `/tdd`: one test at an agreed seam (the context's public
  functions and the LiveView), the minimal code that passes it, then the next test. The first
  cycle is the ticket's tracer bullet; refactoring belongs to `/code-review`

<!-- design-system:inicio -->
## Interface
- DEVE ler design/DESIGN.md antes de criar ou alterar uma tela.
- DEVE ler o arquivo do componente antes de usá-lo.
- DEVE reutilizar os componentes e padrões existentes.
- NUNCA usar cor, fonte, espaçamento ou sombra fora do tema.
- NUNCA criar componente ou variante sem aprovação.
- NUNCA alterar o logo.
- DEVE tratar carregando, vazio e erro em telas com dados.
- DEVE funcionar a partir de 320 px de largura.
- DEVE definir o `page_title` de toda tela nova: é o nome que aparece na aba do navegador.
- DEVE ligar toda tela nova do app às que já existem: a de criar, ao botão do topo e ao do estado
  vazio da lista; sem lista, e as outras telas, a um link onde a pessoa vai procurá-las.
- NUNCA declarar uma tela pronta sem rodar mix precommit.

### Qual tela seguir

Antes de criar uma tela, leia o arquivo do modelo e siga a estrutura dele.

- Entrar, cadastrar ou recuperar o acesso → design/padroes/login.md
- Números e resumo → design/padroes/painel.md
- Vários registros → design/padroes/lista.md
- Um registro → design/padroes/detalhe.md
- Criar ou editar → design/padroes/formulario.md
- Edição curta ou exclusão → design/padroes/modal.md
- Tarefa longa com ordem fixa → design/padroes/etapas.md
- Fim de um fluxo → design/padroes/sucesso.md
- Preferências → design/padroes/configuracoes.md
- Página pública → design/padroes/landing.md
- Um produto à venda → design/padroes/produto.md
- Planos e preços → design/padroes/precos.md
- A conexão caiu → design/padroes/offline.md

Toda tela com dados trata: vazio, busca sem resultado, carregando, erro e sem permissão
(design/padroes/vazio.md, design/padroes/lista-sem-resultado.md, design/padroes/carregando.md,
design/padroes/erro.md, design/padroes/sem-permissao.md).

Nenhum modelo serve? Pergunte antes de inventar um padrão.
<!-- design-system:fim -->

## Design system and screens

- The developer chooses the design system at `/design-system` (dev and test only): themes,
  colors, shape, fonts, typography and logo. Its **Salvar** writes `design/tokens.json` (the
  source of truth), `assets/css/theme.css`, the fonts, the logo and the files of `design/`
- While `design/DESIGN.md` does not exist, the first UI task is the developer saving at
  `/design-system`: no screen is prototyped or built before it, and agents never choose colors,
  fonts or a logo for them
- **Never** edit by hand `design/tokens.json`, `assets/css/theme.css`, the generated files of
  `design/` or the marked sections of `app.css` and `AGENTS.md`: change them at `/design-system`
- Use only the theme's fonts (`font-sans`, `font-display`, `font-mono` and the others listed in
  `design/DESIGN.md`) and the text sizes `text-xs` to `text-6xl`
- Text contrast is at least 4.5:1: `design/DESIGN.md` says which colors can be used as text
- Never load fonts or images from external origins (the Content-Security-Policy blocks them):
  `/design-system` downloads Google Fonts and serves them from the project
- Every screen is listed in `docs/ui/screens.md` before it is built:
  - `Prototype: none`: build it from the specs, the screen entry and the model of its `Pattern`
    (`design/padroes/`), set it to `implemented` and ask the developer to review it in the
    browser; only the developer sets `reviewed`
  - `Prototype: required`: its prototype is built and approved before the screen is built
    (see "Prototypes"); only the developer sets `approved`, and only approved screens are
    implemented. Once implemented, it follows the same review as `Prototype: none`
  - Keep the status up to date

## Prototypes

- A prototype is a screen built with fake data, for the developer to review in the browser
  before the real one is built. Build and change them with the `prototype-screen` skill
  (`.claude/skills/prototype-screen/SKILL.md`; agents without skills follow that file)
- Never use the UI branch of Matt Pocock's `prototype` skill (throwaway `?variant=` pages) for
  a screen. That skill is only for logic questions (a business rule, a state model) during the
  domain step, and its answer goes back to the spec as a decision
- Prototypes live in `dev/__APP___web/prototypes/` (compiled in dev and test only, never in
  the release), use `__APP_MODULE__Web.Prototypes` and are routed in the `:prototypes` live
  session of the router, under `/dev/prototypes`; their `render/1` has `@impl true`
- Fake data in plain maps inside the prototype: never call contexts, `Repo` or schemas
- States (`?state=`) come from the screen's acceptance criteria; variants (`?v=`) only to
  compare layouts, and the rejected ones are deleted after the choice
- Only the design system's resources, and the screen's text in Brazilian Portuguese through
  `gettext`. The prototype pages (the index, the frames and the toolbar) and `/design-system`
  are dev tools, in Portuguese without `gettext`
- After the approval, the screen's markup becomes a function component in
  `__APP_WEB__/components/<feature>_components.ex`: the real LiveView renders it with the
  real data and the prototype with its fake data. The real LiveView never copies the markup
- A prototype never decides a rule: when a change requested in its review alters an
  acceptance criterion, update the spec and the screen's entry before the approval
- When a screen changes, change its component and keep the prototype's states in sync with
  the acceptance criteria

## Language

- English for code (modules, functions, variables, database tables and columns, routes),
  comments, `@moduledoc`/`@doc`, commit messages, this file and the skills in `.claude/skills/`
- Brazilian Portuguese, with correct accents, for every other document: `README.md`,
  `GLOSSARY.md`, the ADRs in `docs/adr/`, the specs and their acceptance criteria, and
  `docs/ui/` (screens and flows) and `design/`. They cite code, modules, functions, commands,
  paths, field names and status values by their original English names, never translated
  (e.g. "a tela chama `Orders.list_orders/1`", "status `approved`")
- Brazilian domain terms without a natural English translation (e.g. `cnpj`) may be kept as is
- User-facing text is in Brazilian Portuguese and **always** goes through Gettext,
  with the Portuguese text as the message id: `gettext("Meus pedidos")`.
  This includes page titles, labels, placeholders, buttons and flash messages
- The default locale is `pt_BR`; Ecto validation errors are translated in
  `priv/gettext/pt_BR/LC_MESSAGES/errors.po`
- Generated code follows the same rules. `mix phx.gen.live` and `mix phx.gen.html` write their
  fixed texts in Portuguese, but the names given to the generator stay in English ("Adicionar
  product", the label "Name"). Any other generator, including `mix phx.gen.auth` run after the
  project was created, writes English. Translate what is in English, put through `gettext` what
  is not there yet, and update the generated tests that assert on those texts
