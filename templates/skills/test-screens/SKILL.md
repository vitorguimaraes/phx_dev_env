---
name: test-screens
description: Test the built screens together in the browser with playwright-cli, looking for bugs and for inconsistencies between them, and report each problem with its severity, steps to reproduce and a screenshot, for the developer to choose what to fix. Use when the developer asks to test, QA or review the screens of a spec, one screen or all of them, typically after the last ticket of a spec and before its pull request.
argument-hint: <spec, screen name or route>
---

# Test the screens

The "Browser check" of `AGENTS.md` is done by whoever builds a screen, on that screen. This is
the second look: it starts from what the screens should do, tries to break them and compares
them with each other. It reports first, and fixes only what the developer chooses.

It belongs in a new conversation. When this one built the screens, say so, recommend `/clear`
and go on only if the developer prefers to.

## 1. Read what the screens should do

- `docs/ui/screens.md`: the argument is a spec, a screen name or a route. Without one, every
  screen `implemented` or `reviewed`. Say which screens of the scope are not built yet, and
  stop when none is. With a narrow scope, still compare it with one built screen of the same
  kind (list, form, detail) outside it
- The spec of each screen (the `Specs` field) with its Given/When/Then criteria, and the flows
  in `docs/ui/flows/`
- `design/DESIGN.md`, the files of `design/padroes/` and `design/componentes/` for what the
  screens use, and `GLOSSARY.md`

Do not start from the LiveViews: testing what the code does only confirms the code. Read it
after seeing a problem, to find the cause.

## 2. Prepare

- The app at `http://localhost:__APP_HOST_PORT__`. When it does not answer, ask the developer
  to start it (`make app`)
- The `playwright-cli` skill (`.claude/skills/playwright-cli/SKILL.md`). When the command is
  missing, say how to install it (see "Ferramentas" in `README.md`) and stop
- Only this local app, never a shared or production address
- With authentication, register test accounts at `/users/register` and open the access link in
  `/dev/mailbox`. Use two accounts, in separate browser sessions (`playwright-cli -s=<name>`),
  to try one user against the other's records
- Create the data the criteria need through the screens; when no screen creates it, with the
  context functions, in the dev database. Delete only records that you created

## 3. Test each screen

One screen at a time. Prefer `snapshot`, and take screenshots of the problems and for the
comparison of step 4.

- Every acceptance criterion, done in the browser: it passes or fails
- Try to break it: empty submit; invalid, very long and special-character values; a double
  click on submit (no duplicate record); browser back and reload in the middle of a flow; the
  address of a record that does not exist and of another user's record; an action without
  permission; no rows, one row and many rows
- The "Browser check" of `AGENTS.md` (widths, themes, keyboard, console), and also 768 px

## 4. Compare the screens

Look for differences that no criterion or design file explains:

- Titles and headers: position, size and wording
- Actions: place and style of the primary one; the same action has the same word everywhere
  ("Salvar" on one screen and "Gravar" on another is a problem)
- Empty, loading and error states, flash messages and confirmations of destructive actions:
  the same pattern and tone
- Dates, numbers, money and status names: the same format
- The terms of `GLOSSARY.md`, and no text left in English
- Components and patterns of `design/`: a one-off variation is a problem
- Navigation: every screen of a flow can be reached and left, and no link goes to a prototype

## 5. Report

In Brazilian Portuguese, one numbered list, the most severe first. Each problem has:

- Severity: `bloqueia` (the main path cannot be finished, or data is lost or exposed), `alta`
  (a criterion fails, or the screen breaks at a width or theme) or `baixa` (inconsistency or
  finishing)
- Screen, route and state, and the steps to reproduce it
- What was expected, with its source (criterion, design file or the other screen), and what
  happened
- The screenshot (in `.playwright-cli/`, which git ignores)

Then say how many criteria passed on each screen, what could not be tested and why, and which
test data you left in the dev database. Report no matter of taste: every problem cites one of
those sources or a reproducible error.

Stop here: change no code and no status, and ask which problems to fix.

## 6. Fix what the developer chooses

- A behavior bug: `/tdd`, with a LiveView test that fails first, when it can be reproduced
  there (layout and JavaScript cannot; say so)
- The same problem on several screens: fix the shared component, not screen by screen. A new
  component or variant needs the developer's approval
- When no criterion says what is right, it is a rule to decide: ask, and update the spec and
  the screen's entry before fixing
- Check the fixes in the browser again, run `mix precommit` and commit
- Offer to open tickets for the problems left for later, where
  `docs/agents/issue-tracker.md` says
- Record `Tested: <commit>` (the last commit tested) in the entry of each screen tested, also
  when nothing was found, and commit. Only the developer sets `reviewed`

Then tell the developer what comes next: check the screens in the browser, mark them
`reviewed` and ask for the pull request in this conversation.
