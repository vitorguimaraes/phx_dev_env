---
name: phx_dev_env /design-system
description: A neutral bench for choosing the theme of another interface.
colors:
  command-blue: "oklch(48% 0.2 265)"
  command-blue-content: "oklch(98% 0.01 265)"
  paper: "oklch(100% 0 0)"
  mist: "oklch(97% 0.002 265)"
  rule: "oklch(91% 0.004 265)"
  ink: "oklch(24% 0.01 265)"
  graphite: "oklch(27% 0.02 265)"
  graphite-content: "oklch(98% 0 0)"
  info: "oklch(48% 0.14 245)"
  info-content: "oklch(98% 0 0)"
  success: "oklch(48% 0.12 150)"
  success-content: "oklch(98% 0 0)"
  warning: "oklch(80% 0.15 80)"
  warning-content: "oklch(22% 0.04 80)"
  error: "oklch(50% 0.2 25)"
  error-content: "oklch(98% 0 0)"
typography:
  dialog-title:
    fontFamily: "ui-sans-serif, system-ui, sans-serif"
    fontSize: "1.125rem"
    fontWeight: 700
    lineHeight: 1.55
  title:
    fontFamily: "ui-sans-serif, system-ui, sans-serif"
    fontSize: "1rem"
    fontWeight: 700
    lineHeight: 1.5
  body:
    fontFamily: "ui-sans-serif, system-ui, sans-serif"
    fontSize: "0.875rem"
    fontWeight: 400
    lineHeight: 1.43
  action:
    fontFamily: "ui-sans-serif, system-ui, sans-serif"
    fontSize: "0.875rem"
    fontWeight: 600
    lineHeight: 1.5
  control:
    fontFamily: "ui-sans-serif, system-ui, sans-serif"
    fontSize: "0.75rem"
    fontWeight: 600
    lineHeight: 1.5
  section-heading:
    fontFamily: "ui-sans-serif, system-ui, sans-serif"
    fontSize: "0.75rem"
    fontWeight: 600
    lineHeight: 1.34
  label:
    fontFamily: "ui-sans-serif, system-ui, sans-serif"
    fontSize: "0.75rem"
    fontWeight: 400
    lineHeight: 1.34
  value:
    fontFamily: "ui-monospace, SFMono-Regular, Menlo, monospace"
    fontSize: "0.75rem"
    fontWeight: 400
    lineHeight: 1.34
  micro:
    fontFamily: "ui-sans-serif, system-ui, sans-serif"
    fontSize: "0.6875rem"
    fontWeight: 400
    lineHeight: 1.5
rounded:
  selector: "8px"
  field: "8px"
  md: "6px"
  box: "12px"
spacing:
  "1": "4px"
  "2": "8px"
  "3": "12px"
  "4": "16px"
  "5": "20px"
  "6": "24px"
components:
  button:
    backgroundColor: "{colors.mist}"
    textColor: "{colors.ink}"
    typography: "{typography.control}"
    rounded: "{rounded.field}"
    height: "32px"
    padding: "0 12px"
  button-hover:
    backgroundColor: "oklch(90.2% 0.0019 265)"
  button-save:
    backgroundColor: "{colors.command-blue}"
    textColor: "{colors.command-blue-content}"
    typography: "{typography.action}"
    rounded: "{rounded.field}"
    height: "40px"
    padding: "0 16px"
  button-save-hover:
    backgroundColor: "oklch(44.6% 0.186 265)"
  button-selected:
    backgroundColor: "{colors.graphite}"
    textColor: "{colors.graphite-content}"
  button-disabled:
    backgroundColor: "oklch(24% 0.01 265 / 0.1)"
    textColor: "oklch(24% 0.01 265 / 0.2)"
  button-ghost:
    backgroundColor: "transparent"
    textColor: "{colors.ink}"
    size: "32px"
  input:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    typography: "{typography.label}"
    rounded: "{rounded.field}"
    height: "32px"
    padding: "0 12px"
  menu-item:
    backgroundColor: "transparent"
    textColor: "{colors.ink}"
    typography: "{typography.label}"
    rounded: "{rounded.field}"
    height: "32px"
    padding: "4px 10px"
  menu-item-selected:
    backgroundColor: "{colors.graphite}"
    textColor: "{colors.graphite-content}"
  rail-item:
    backgroundColor: "transparent"
    textColor: "oklch(24% 0.01 265 / 0.7)"
    typography: "{typography.label}"
    rounded: "{rounded.field}"
    width: "64px"
  board-tab-selected:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    typography: "{typography.control}"
    rounded: "9999px"
    height: "28px"
  swatch:
    rounded: "{rounded.field}"
    height: "56px"
  dialog:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    rounded: "{rounded.box}"
    padding: "24px"
    width: "672px"
---

# Design System: phx_dev_env /design-system

This documents the panel of the `/design-system` page: the top bar, the rail of tools and their
panel, the list of example screens and the dialogs. The preview inside the iframe shows the theme
being edited and is not part of this system. The generated application's own system lives in its
`design/` folder.

## Overview

**Creative North Star: "The Neutral Bench"**

The panel is a plain workbench under even light. What sits on it, the theme being edited, is the
only thing meant to have a personality. The bench is white and cool gray, set in the system font
of the machine, so that a color, a typeface or a corner radius in the preview reads as a choice
and never as part of the tool.

It is arranged like a design studio: what acts on the whole design system in one bar, the tools in
a labeled rail, one of them open at a time, and the rest of the window for the preview. The tool
speaks in plain words ("Principal", "Legível") and keeps the measures one step away.

It is not a marketing page, not a dashboard loaded with cards, not a step-by-step wizard, and
never a mirror of the theme under edit.

**Key Characteristics:**

- One light appearance of its own, whatever theme is edited or saved.
- A top bar, a rail of tools, one collapsible panel and a preview that takes what is left.
- Flat surfaces divided by 1px lines and two tones of gray.
- Compact type (12px for most of it) and 32px controls.
- Plain names and answers, with state spelled out in words or icons.

### Named Rules

**The Own Light Rule.** The panel never takes colors, fonts, sizes or corners from the theme being
edited.

**The One Click Rule.** Tools, boards and example screens are all in sight and one click away.
Nothing is split into steps, and no list of screens hides in a dropdown.

## Colors

Cool near-neutrals at hue 265, one saturated blue and three state colors. The values are set on
the panel's root element, apart from the theme of the application.

### Primary

- **Command Blue** (oklch(48% 0.2 265)): today it fills **Salvar**, its confirmation in the save
  dialog and **Importar** in the import dialog.

### Neutral

- **Paper** (oklch(100% 0 0)): the top bar, the rail, the panel, the screen list, inputs and
  dialogs.
- **Mist** (oklch(97% 0.002 265)): default buttons, the board tabs, slider wells and lists inside
  dialogs.
- **Rule** (oklch(91% 0.004 265)): region borders, section hairlines and the preview frame. Half
  of it, over Paper, is the background of the preview area.
- **Ink** (oklch(24% 0.01 265)): all text. Secondary text is Ink at 70%.
- **Graphite** (oklch(27% 0.02 265)): the open tool, the selected theme, example screen, width and
  comparison, the logo mark of the top bar and the border-width badge.

### Status

- **Success** (oklch(48% 0.12 150)): the dot of "Salvo" and the "Legível" answer under a color.
- **Warning** (oklch(80% 0.15 80)): the unsaved dot, **Corrigir leitura** and the solid contrast
  warning in the save dialog, with dark brown text.
- **Error** (oklch(50% 0.2 25)): field errors, error alerts and a theme name not applied.
- **Info** (oklch(48% 0.14 245)): informational toasts.

The panel also declares a secondary and an accent color; its own controls don't use them.

## Typography

**Body Font:** the system sans (ui-sans-serif, system-ui, sans-serif), for text and headings.
**Mono Font:** the system mono (ui-monospace, SFMono-Regular, Menlo, monospace), for color tokens
and values, CSS and file paths. The panel sets it for itself, so the code font of the saved theme
doesn't reach it. Neither does the saved base size: the root of this page stays at the browser's
size.

The scale is small and close: hierarchy comes from weight more than from size.

### Hierarchy

- **Dialog title** (700, 1.125rem): the heading of each dialog.
- **Title** (700, 1rem): the name of the open tool.
- **Body** (400, 0.875rem): running text in dialogs, the status and the screen list.
- **Action** (600, 0.875rem): **Salvar** and the theme menu button.
- **Control** (600, 0.75rem): every small button and the selected board.
- **Section heading** (600, 0.75rem): Fontes, Raio, the color groups and the screen groups.
- **Label** (400, 0.75rem): rail items, board tabs, field labels, help text, menu items and inputs.
- **Value** (400, 0.75rem, mono): color tokens, values and paths.
- **Micro** (400, 0.6875rem): the size illustrations.

## Layout

From 1024px up, the page is the height of the window. The top bar spans it; under it, from left to
right: the rail (80px), the panel (320px, 16px padding), the preview (the rest) and, on Telas, the
screen list (208px). The panel, the preview and the screen list scroll on their own.

The **top bar** holds, from left to right: the theme menu, undo, redo and restore; the board tabs,
centered; widths, comparison, the save status, help and **Salvar**. Below 1440px the board tabs
move to a second row of the bar.

The **panel** collapses from its own button or from the rail button of the open tool, and the
preview takes its place. Collapsed, it stays in the page, so an upload under way is not lost.

Below 1024px the regions stack: the rail becomes a row whose buttons share the width, the panel
follows with its controls in a column of at most 384px, then the screen list, as wrapping rows,
and the preview takes a full screen height. The top bar wraps and the board tabs scroll sideways.

Nothing absolutely positioned may stretch the document: the panel is a positioned container and
the page clips at the window from 1024px up.

Spacing steps are multiples of 4px. Widths of 320, 768 and 1280px are scaled down to fit, never
up. Two skip links, "Ir para o editor" and "Ir para a prévia", come first in the tab order.

## Elevation & Depth

Flat. Depth and noise are off, so buttons and fields cast no visible shadow. Regions are told
apart by 1px Rule lines and by Paper against the gray of the preview area. Only what covers the
page is lifted.

### Shadow Vocabulary

- **Dialog** (`box-shadow: 0 25px 50px -12px oklch(0% 0 0 / 0.25)`): dialogs, over a 40% black
  backdrop.
- **Menu** (Tailwind's `shadow-xl`): the theme menu.
- **Skip link** (Tailwind's large shadow): only while the link has focus.
- **Board tab** (Tailwind's small shadow): the selected tab inside its Mist track.
- **Frame ring** (`box-shadow: 0 0 0 1px` in Rule): the preview at a fixed width.

## Shapes

Softly rounded and consistent: 8px on buttons, inputs, menu rows, rail items and color tiles; 12px
on boxes, dialogs and the preview frame; full circles on the board tabs and color dots. Borders
are 1px; the radius options use a 2px corner stroke to draw the shape they set.

## Components

Icons are Lucide, 16px by default, 20px in the rail and 12px inside small buttons.

### Buttons

Compact and quiet.

- **Default** (32px, 12px side padding, Mist): most actions, with an icon and a label.
- **Save** (40px, Command Blue): at the end of the top bar. While it checks the files its label
  reads "Conferindo..." and it ignores the pointer.
- **Selected** (Graphite): the open tool and the comparison and width with `aria-pressed`, the
  example screen with `aria-current`.
- **Ghost and square** (32px; 24px in font rows): undo, redo, restore, help, widths, close and
  remove, each with an accessible name.
- **States:** hover darkens the fill by 7%; press nudges it 0.5px down; keyboard focus draws a
  2px outline offset by 2px; disabled is Ink at 10% with text at 20%. Color changes take 0.2s,
  ease-out.

### Theme menu

A button in the top bar with a four-dot thumbnail, "Tema" and the name. It opens a popover with
the themes (the selected one in Graphite, "padrão" and "escuro" written beside them), the name of
the current one, Novo, Duplicar, Importar and Remover, and the daisyUI themes to copy from. A name
that was not applied keeps a warning icon on the button.

### Rail of tools

Labeled icons in a column: Cores, Forma, Fontes, Logo, Opções and, at the foot, CSS. The open tool
is Graphite; a second click closes it.

### Board tabs

Rounded tabs in a Mist track; the current one is Paper with a small shadow.

### Color tiles

Two columns, grouped as Marca, Estados and Fundo e texto. Each tile shows the color with its name
in the text color it is read with; an "Aa" in the corner picks that text color. Under it, one
answer: **Legível** with a check, or a warning button, **Corrigir leitura** (the text on the color)
and **Corrigir como texto** (the color used as text, followed by what happens if it stays). The
ratio and the change are in the button's title; the ratio also shows in the color picker.

### Inputs and selects

Paper with a 1px border in Ink at 50% (3:1 or more), 32px tall, 8px corners. Placeholders are
Ink at 70% and unchecked checkboxes take the same border. Keyboard focus adds a 2px Ink outline.
Errors are Error-colored text below the field, announced as alerts, and the field keeps what was
typed. A font family with no 600 or 700 file says what shows instead, under its select.

### Screen list

Every example screen in sight, grouped as No app, Venda and Estados; the current one is Graphite.
Above the preview, its title and when to use it.

### Section heading

A 16px icon at 60% Ink, the name and a hairline running to the edge of the column.

### Sliders, toggles and checkboxes

Extra-small range sliders inside Mist wells that show the value in pixels; small toggles (33 by
20px) at the right of a two-line row; extra-small checkboxes for font weights.

### Save status

The answer to "did I save?", beside **Salvar**: a dot and "Salvo", "Não salvo" or "Nunca salvo".
The full sentence is its title and what screen readers hear, and a help button beside it explains
how saving works.

### Dialogs

Paper, 12px corners, 24px padding, a title with a close button. 672px wide by default and 896px
for font files. They trap focus, close with Escape or the backdrop, hand the focus back to the
button that opened them and open in 0.3s, ease-out.

### Color picker

Not modal, so the preview stays in sight and usable. It takes the place of the panel's controls;
below 1024px it is a sheet at the foot of the window, at most 60% of its height, with the dialog
shadow cast upwards. The title (the color's name, with its token), the fields and the contrast
stay put, and the palette scrolls under them, one row per hue and one column per shade, in round
dots of up to 24px. It closes with its button or Escape, and the focus returns to the tile.

## Do's and Don'ts

### Do:

- **Do** keep the panel's own values on its root element, apart from the application theme.
- **Do** keep the preview as the largest thing on the screen.
- **Do** answer in words ("Legível") and keep the number at hand (title, picker, save dialog).
- **Do** pair a state color with words or an icon, as the color answers and the status do.
- **Do** keep interface text in Brazilian Portuguese.
- **Do** keep a visible 2px outline on keyboard focus.

### Don't:

- **Don't** let the panel inherit colors, fonts, sizes or corners from the theme being edited.
- **Don't** make it look like a marketing page: no gradients, huge headings, illustrations or
  sales copy.
- **Don't** load it with nested cards, shadows or ornaments that compete with the preview.
- **Don't** hide controls behind a step-by-step wizard, or screens behind a dropdown.
- **Don't** change a user's color without them asking for it.
