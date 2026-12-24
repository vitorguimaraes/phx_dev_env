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
  selector: "4px"
  field: "4px"
  md: "6px"
  box: "8px"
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
  status-saved:
    backgroundColor: "oklch(48% 0.12 150 / 0.1)"
    textColor: "{colors.ink}"
    rounded: "{rounded.box}"
    padding: "12px"
  status-unsaved:
    backgroundColor: "oklch(80% 0.15 80 / 0.15)"
    textColor: "{colors.ink}"
    rounded: "{rounded.box}"
    padding: "12px"
  swatch:
    rounded: "{rounded.box}"
    size: "66px"
  dialog:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    rounded: "{rounded.box}"
    padding: "24px"
    width: "672px"
---

# Design System: phx_dev_env /design-system

This documents the panel of the `/design-system` page: the theme list, the controls, the preview
toolbar and the dialogs. The preview inside the iframe shows the theme being edited and is not
part of this system. The generated application's own system lives in its `design/` folder.

## Overview

**Creative North Star: "The Neutral Bench"**

The panel is a plain workbench under even light. What sits on it, the theme being edited, is the
only thing meant to have a personality. The bench is white and cool gray, set in the system font
of the machine, so that a color, a typeface or a corner radius in the preview reads as a choice
and never as part of the tool.

It is a tool for one sitting, so it is dense and flat: small type, compact controls, hairline
separators and everything in view at once. Each choice shows its measure next to it, a contrast
ratio or a size in pixels, and the tool reports rather than decides.

It is not a marketing page, not a dashboard loaded with cards, not a step-by-step wizard, and
never a mirror of the theme under edit.

**Key Characteristics:**

- One light appearance of its own, whatever theme is edited or saved.
- Three columns on a single screen: themes, controls, preview.
- Flat surfaces divided by 1px lines and two tones of gray.
- Compact type (12px for most of it) and 32px controls.
- Measures next to choices, with state spelled out in words or icons.

### Named Rules

**The Own Light Rule.** The panel never takes colors, fonts or corners from the theme being
edited.

**The One Screen Rule.** Every control stays on one screen. Nothing is split into steps.

## Colors

Cool near-neutrals at hue 265, one saturated blue and three state colors. The values are set on
the panel's root element, apart from the theme of the application.

### Primary

- **Command Blue** (oklch(48% 0.2 265)): today it fills **Salvar**, its confirmation in the save
  dialog and **Importar** in the import dialog.

### Neutral

- **Paper** (oklch(100% 0 0)): the theme list, the controls column, inputs and dialogs.
- **Mist** (oklch(97% 0.002 265)): the preview area, default buttons, slider wells and lists
  inside dialogs.
- **Rule** (oklch(91% 0.004 265)): column borders, section hairlines and the preview frame.
- **Ink** (oklch(24% 0.01 265)): all text. Secondary text is Ink at 70%.
- **Graphite** (oklch(27% 0.02 265)): today it marks the selected theme, preview board, width and
  comparison, and also fills the border-width badge.

### Status

- **Success** (oklch(48% 0.12 150)): the "Salvo." box, as a border and a 10% tint.
- **Warning** (oklch(80% 0.15 80)): the unsaved boxes as a border and a 15% tint, and the solid
  contrast warning in the save dialog, with dark brown text.
- **Error** (oklch(50% 0.2 25)): failing contrast ratios, field errors and error alerts.
- **Info** (oklch(48% 0.14 245)): informational toasts.

The panel also declares a secondary and an accent color; its own controls don't use them.

How blue and graphite are split is a description of the page today, not a rule for new work.

## Typography

**Body Font:** the system sans (ui-sans-serif, system-ui, sans-serif), for text and headings.
**Mono Font:** the system mono (ui-monospace, SFMono-Regular, Menlo, monospace), for contrast
ratios, color values, CSS and file paths. The panel sets it for itself, so the code font of the
saved theme doesn't reach it.

The scale is small and close: hierarchy comes from weight more than from size.

### Hierarchy

- **Dialog title** (700, 1.125rem): the heading of each dialog.
- **Title** (700, 1rem): "Temas" at the top of the theme list.
- **Body** (400, 0.875rem): running text in dialogs.
- **Action** (600, 0.875rem): **Salvar**.
- **Control** (600, 0.75rem): every small button and tab.
- **Section heading** (600, 0.75rem): Cores, Raio, Efeitos and the other control groups.
- **Label** (400, 0.75rem): field labels, help text, menu items and inputs.
- **Value** (400, 0.75rem, mono): ratios, color values and paths.
- **Micro** (400, 0.6875rem): suggestion buttons and the size illustrations.

## Layout

From 1024px up, the page is three full-height columns that scroll on their own: the theme list
(192px wide, 12px padding), the controls (320px, 16px padding, 20px between groups) and the
preview, which takes the rest on Mist with 12px padding.

The controls column has two parts. The **save bar** (Salvar, the history row and the status box,
16px by 12px padding, a 1px Rule line under it) holds what acts on the whole design system and
never scrolls. Below it scroll the theme's name, Aleatório and CSS, and the control groups.

Below 1024px the columns stack: the theme list is capped at 384px and scrolls, the controls
follow in a left-aligned column of at most 384px, so the swatches stay small, and the preview
takes a full screen height. The save bar sticks to the top while the controls are on screen,
if the viewport is at least 40rem tall.

Nothing absolutely positioned may stretch the document: the columns are positioned containers
and the page clips at the window from 1024px up.

Spacing steps are multiples of 4px. Related buttons sit 8px apart and share the row. The history
row (Desfazer, Refazer, Restaurar) wraps rather than squeeze its icons.
The preview toolbar is two wrapping rows: the board tabs, then widths, comparison and, on Telas,
the sample screen. Widths of 320, 768 and 1280px are scaled down to fit, never up. A skip link,
"Ir para a prévia", jumps past the controls.

## Elevation & Depth

Flat. Depth and noise are off, so buttons and fields cast no visible shadow. Regions are told
apart by 1px Rule lines and by Paper against Mist. Only what covers the page is lifted.

### Shadow Vocabulary

- **Dialog** (`box-shadow: 0 25px 50px -12px oklch(0% 0 0 / 0.25)`): dialogs, over a 40% black
  backdrop.
- **Skip link** (Tailwind's large shadow): only while the link has focus.
- **Frame ring** (`box-shadow: 0 0 0 1px` in Rule): the preview at a fixed width.

## Shapes

Gently rounded and consistent: 4px on buttons, inputs, menu rows and selectors; 8px on boxes,
dialogs, swatches and the preview frame; 6px on the radius options and theme thumbnails. Circles
are kept for color dots. Borders are 1px; the radius options use a 2px corner stroke to draw the
shape they set.

## Components

Icons are Lucide, 16px by default and 12px beside text in lists and ratios.

### Buttons

Compact and quiet.

- **Default** (32px, 12px side padding, Mist): most actions, with an icon and a label.
- **Save** (40px, full width, Command Blue): the largest target in the controls. While it checks
  the files its label reads "Conferindo..." and it ignores the pointer.
- **Selected** (Graphite): board tabs with `aria-current`, widths and comparison with
  `aria-pressed`. Widths are joined into one segmented group.
- **Ghost and square** (32px; 24px in font rows): close, remove and icon-only actions, each with
  an accessible name.
- **States:** hover darkens the fill by 7%; press nudges it 0.5px down; keyboard focus draws a
  2px outline offset by 2px; disabled is Ink at 10% with text at 20%. Color changes take 0.2s,
  ease-out.

### Inputs and selects

Paper with a 1px border in Ink at 50% (3:1 or more), 32px tall, 4px corners. Placeholders are
Ink at 70% and unchecked checkboxes take the same border. Keyboard focus adds a 2px Ink outline.
Errors are Error-colored text below the field, announced as alerts, and the field keeps what was
typed.

### Theme list

Rows of 32px with a four-dot thumbnail of the theme, its name and marks for the default and dark
themes. The selected row is Graphite. Keyboard focus adds a 2px inner outline.

### Section heading

A 16px icon at 60% Ink, the name and a hairline running to the edge of the column.

### Color swatches

Square buttons showing the color itself, with an "A" set in the paired text color. Under each
pair: the name, the contrast ratio in mono (bold Error with a triangle below 4.5:1) and, when it
fails, a **Sugestão** button previewing the fixed pair. A second row, "como texto", gives the
ratio of the color used as text; below 4.5:1 it says what follows ("A IA não usará como texto.")
in bold Ink with the triangle, since the choice is allowed. Neutral reads "cor de superfície".

### Sliders, toggles and checkboxes

Extra-small range sliders inside Mist wells that show the value in pixels; small toggles (33 by
20px) at the right of a two-line row; extra-small checkboxes for font weights.

### Status box

The answer to "did I save?": a tinted, bordered box under the actions saying "Ainda não salvo.",
"Há alterações não salvas." or "Salvo.", with a link explaining how saving works. It keeps one
height (86px) for the three messages, so the controls below don't move.

### Dialogs

Paper, 8px corners, 24px padding, a title with a close button. 672px wide by default and 896px
for font files. They trap focus, close with Escape or the backdrop, hand the focus back to the
button that opened them and open in 0.3s, ease-out.

### Color picker

Not modal, so the preview stays in sight and usable. It takes the place of the scrolling controls,
under the save bar; below 1024px it is a sheet at the foot of the window, at most 60% of its
height, with the dialog shadow cast upwards. The title ("Title" style), the fields and the
contrast stay put, and the palette scrolls under them, one row per hue and one column per shade,
in round dots of up to 24px. It closes with its button or Escape, and the focus returns to the
swatch.

## Do's and Don'ts

### Do:

- **Do** keep the panel's own values on its root element, apart from the application theme.
- **Do** keep every control on one screen, grouped under section headings.
- **Do** show the measure next to the choice: the ratio beside the color, pixels beside the size.
- **Do** pair a state color with words or an icon, as the ratios and status box do.
- **Do** keep interface text in Brazilian Portuguese.
- **Do** keep a visible 2px outline on keyboard focus.

### Don't:

- **Don't** let the panel inherit colors, fonts or corners from the theme being edited.
- **Don't** make it look like a marketing page: no gradients, huge headings, illustrations or
  sales copy.
- **Don't** load it with nested cards, shadows or ornaments that compete with the preview.
- **Don't** hide controls behind a step-by-step wizard.
- **Don't** change a user's color without them accepting the suggestion.
