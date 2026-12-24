# Product

<!-- impeccable:product-schema 1 -->

Scope: the `/design-system` page only. The rest of phx_dev_env, the Phoenix project generator
that ships it, appears here only as context.

## Platform

web

## Users

Mainly the template's own author: a developer starting a Phoenix application and building it
with Claude Code. Others may use the public template, but their needs don't drive decisions.

The job: set up the project's whole design system once, at the start, save it, and move on to
building screens.

## Product Purpose

`/design-system` lets the developer choose themes, colors, shape, fonts, typography and logo,
see them on real components and sample screens, and save them into the project. The developer
makes these choices; the AI agent never chooses colors, fonts or a logo.

Success: one sitting ends with a saved design system that the app uses and the agent follows.

## Positioning

The saved design system is one the AI obeys. **Salvar** writes the theme the app runs on
(`assets/css/theme.css`), the source of truth (`design/tokens.json`), the rules, component and
screen-pattern files under `design/`, and the "Interface" section of `AGENTS.md` that makes the
agent read them before building a screen.

It also carries the template's other commitments:

- It is step 1 of a guided AI workflow (design system, spec, screens, prototypes, tickets,
  implementation, pull request).
- It runs inside Docker, with no Elixir, Phoenix or Node needed on the host.
- It is checked and safe by default: values are validated, low contrast needs confirmation, a
  save whose CSS doesn't compile is rolled back, and the page works under a strict CSP.

## Operating Context

- A LiveView inside each generated project, compiled in dev and test only, never in the release.
- Used before the first screen exists: no screen is prototyped or built before the first save.
- Controls on one side, and on the other a preview in an iframe that restyles on every change.
  Preview boards: Visão geral, Cores, Tipografia, Forma e espaço, Componentes, Telas. Preview
  widths: fit, 320, 768 and 1280 px, with a light and dark comparison.
- After saving, the developer reviews the changes with `git diff` and commits them.
- Source lives in this repository as `templates/design_system/`; `run.sh` copies it into the
  generated project.

## Capabilities and Constraints

- Themes: create, rename, duplicate, remove, import, start from a daisyUI preset, randomize,
  set the default and the dark-mode theme.
- Colors in OKLCH or hex, each with its `-content` pair. Below 4.5:1 the page offers a
  suggestion; no color changes without the developer accepting it.
- Fonts: system, Google Fonts (downloaded and served by the project) or uploaded WOFF2.
- Logo: SVG, PNG, JPG or WebP, stored exactly as uploaded.
- Undo and redo. There is no draft: unsaved changes are lost on leaving the page.
- Built with Phoenix LiveView, Tailwind CSS and daisyUI 5. Strict Content-Security-Policy with
  a nonce: no inline handlers and no external assets or CDNs.
- The editor works on desktop and stays usable when narrow (side-by-side columns from
  1024 px, stacked below). The 320 px floor applies to the generated app's screens, not to the
  editor itself.

## Brand Commitments

- Interface text in Brazilian Portuguese, including the action name **Salvar**.
- The editor's own panel keeps one look, whatever theme is being edited or saved.

## Evidence on Hand

- Editor source and tests: `templates/design_system/` and `templates/design_system/tests/`.
- The components the preview shows: `templates/components/`.
- How it is used: "Construção da aplicação" in `templates/README.development.md`.
- No screenshots, user research, usage data or testimonials. Don't invent any.

## Product Principles

1. The developer decides; the tool informs and suggests, and never changes a choice on its own.
2. The preview shows the real thing: the components and classes the generated app uses.
3. What is saved is what the app runs and what the agent reads; the two never diverge.
4. Saving is safe: say which files will change, validate them, and restore on failure.
5. One sitting is enough: get to a complete, saved system without detours.

## Accessibility & Inclusion

The editor itself targets WCAG 2.2 AA: contrast, full keyboard use, labeled controls and
announced status messages. This is the target, not a verified claim about the current page.
