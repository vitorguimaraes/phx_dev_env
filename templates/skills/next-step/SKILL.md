---
name: next-step
description: Read the state of the project (design system, glossary, specs, screens, prototypes, tickets and the git branch) and tell the developer which step of the building workflow comes next and which skill to run. It also judges and suggests the optional skills the project may need now. Use when the developer asks what to do next, where the project stands, which skill to use or install, or is picking the project up after a break.
argument-hint: <optional spec, to look only at it>
---

# Next step

A read-only check of where the project stands in the building workflow of the `README.md`
("Construção da aplicação"). It runs no other skill and makes no commit: it reports and
recommends, and the developer runs the next skill. The only file it may change is
`.claude/skill-suggestions` (see "Optional skills").

## 1. Read the state

Read only what exists; a missing file is information, not an error.

- The design system: `defined` when `design/DESIGN.md` exists (written by the developer with
  "Salvar" on `/design-system`), `not defined` otherwise
- `GLOSSARY.md` and `docs/adr/`: whether the domain was ever discussed
- The specs: where `/setup-matt-pocock-skills` put them (GitHub issues, with
  `gh issue list --state open`, or files in `docs/`); with an argument, only that spec
- `docs/ui/screens.md` and `docs/ui/flows/`: every screen with its `Specs`, `Prototype`,
  `Status` and `Tested`
- The tickets of each spec (issues or files, as above) and which ones are open or blocked
- `git status` and `git log --oneline -10`: uncommitted work and the current branch
- Matt Pocock's skills: whether they are among your available skills (e.g. `grill-with-docs`),
  and whether `docs/agents/issue-tracker.md` exists (written by `/setup-matt-pocock-skills`)

## 2. Find the step

For each spec, the first rule that matches is its step:

| State | Step | Skill |
|---|---|---|
| No spec, no glossary | Domain | `/grill-with-docs <idea>`, then `/to-spec` and `/screens` in the same conversation |
| A spec without entries in `screens.md` | Screens | `/screens <spec>` (with `/grill-with-docs` first when there is no `GLOSSARY.md`) |
| `required` screens `specified` and the design system `not defined` | Design system | none: the developer chooses it at `http://localhost:__APP_HOST_PORT__/design-system` and clicks "Salvar" (the screens wait for it) |
| `required` screens `specified` or `prototyped` | Prototype | `/prototype-screen <screen>`, one conversation per screen; `prototyped` ones wait for the developer's review |
| All `required` screens `approved` (or none `required`), no tickets | Tickets | `/to-tickets <spec>` |
| Open tickets | Implementation | `/implement <ticket>` for the first unblocked one (the skeleton first), or `/implement-spec <spec>` |
| Screens `implemented` without `Tested`, or whose LiveView or components changed after that commit | Screen test | `/test-screens <spec>`, in a new conversation |
| Screens `implemented` and tested | Review | the developer checks them in the browser and sets `reviewed` (optionally after `/web-design-guidelines`) |
| All tickets closed, branch not merged | Pull request | `/pr` |
| All screens `reviewed` and merged | Retrospective / next feature | `/retro` in the implementation conversation, then `/grill-with-docs` for the next feature; after a few merged features, or when a retro pointed to code that is hard to change or test, `/improve-codebase-architecture` first |

Before any spec, check Matt Pocock's skills, which steps 2 to 10 depend on:

- Not available: the plugin is enabled in `.claude/settings.json` but not installed. Tell the
  developer to accept the install offer or run
  `/plugin install mattpocock-skills@claude-plugins-official`, then restart Claude Code
- Available, but no `docs/agents/issue-tracker.md`: the next step is
  `/setup-matt-pocock-skills`, before any other skill of steps 2 to 10. It does not block the
  design system

When every screen is `reviewed` and merged and the `security-audit` skill (Cloudflare) is among
your available skills, add that a full audit with it fits before the first deploy or a release
(see "Skills de apoio" in the `README.md`). Only mention it: the audit costs money and runs
for hours, so the developer decides when to start it.

Independently of the specs, the design system is a step of its own while it is `not defined`:
recommend it in parallel with the domain and screens steps, never after the prototypes. It is
the developer's step, on the `/design-system` page: never choose colors, fonts or a logo for
them.

For each screen with tickets, report its progress (e.g. "Lista de pedidos: 2 de 4 tickets
fechados, faltam os critérios de vazio e de autorização").

Flag what breaks the workflow instead of skipping it: a screen past `specified` without a
spec, a `required` screen being implemented without `approved`, tickets created before every
`required` screen was approved, tickets sliced by layer (e.g. "create the schemas", "build
the LiveViews") instead of tracer bullets, a spec without a skeleton ticket, an acceptance
criterion that no ticket covers, a screen `implemented` while one of its tickets is open,
uncommitted work, or `assets/css/theme.css` edited after `design/tokens.json` (the page writes
both together).

## Optional skills

`scripts/skill-signals.sh` lists the optional skills whose scenario has arrived and that are not
installed, one `<skill> | <evidence> | <when>` line each (no output: nothing to suggest). Run it
without arguments. A line is a signal, not a decision: check it first, and suggest at most one.

| Skill | Suggest it when |
|---|---|
| `modern-web-guidance` | there are screens to build or review |
| `web-design-guidelines` | there are screens waiting for the developer's review |
| `security-audit` | the app is about to go to production or to a release. Say that it costs money and runs for hours |
| `lgpd-skills` | the columns hold data of real people (not only of the developer's test accounts). Each gap it finds becomes a ticket |
| `graphify` | finding code is already slow, not only because `lib/` is large. Ask the developer, or check whether a `/retro` pointed at navigation. Then try what needs no install first: `docker exec __APP_CONTAINER__ mix xref graph --format stats` (and `--format cycles`; a new project already reports one cycle, among the router, the layouts and the pages) and `/improve-codebase-architecture`. Its graph does not read HEEx templates |
| `context-mode` | the compactions came from large tool output (logs, data, web pages). When they came from long conversations, recommend `/handoff` and smaller tickets instead |

The install command of each one is in "Ferramentas", in the `README.md`: give it to the
developer and do not run it. When the developer refuses one, add a line to
`.claude/skill-suggestions`: `<skill> never`, or `<skill> <YYYY-MM-DD>` to stay quiet until that
date (for "not now", three months from today). The same applies to a suggestion that started
from the session start hook. When your check shows that a signal does not apply yet, say nothing
and leave the file as it is.

## 3. Report

In Brazilian Portuguese, short:

1. One line per spec: its step and the status of its screens (e.g. "#12 Pedidos: protótipo,
   2 de 3 telas `approved`")
2. The design system status
3. The screens by status, in one compact table with a column per status in the workflow
   order and the screens' names in the cells (`Prototype: required` ones marked with `*`);
   leave out the columns with no screen, and skip the table when there is no screen yet:

   | specified | prototyped | approved | implemented | reviewed |
   |---|---|---|---|---|
   | Novo pedido* | Lista de pedidos* | Detalhe do pedido* (tickets 1/3) | Lista de clientes | Entrar |
   | Cadastro de cliente | | | Painel de vendas* ⚠ | |

   Next to a screen, add its ticket progress when it has tickets, and ⚠ when it has a
   problem listed below. List the entries of `docs/ui/screens.md` that could not be read
   (missing `Route` or `Status`, or an unknown status) under the table, never drop them
4. The problems found, if any
5. **The next step**: one skill, with its argument, and whether it needs a new conversation
   (`/clear`). When two steps can run in parallel (the design system and a spec), say so
6. At most one optional skill to install, with its evidence (see "Optional skills"); skip the
   item when there is none

Then stop and wait for the developer.
