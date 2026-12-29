// A patch can take the focus from a row of a stream or table, and the browser gives it to <body>:
// the row left (deleted here or in another tab), or it stayed and its controls were drawn again (a
// stream_insert of a row that exists replaces the ones without an id, as <.link> and <.button>).
// Give it to the same control of the row, or of a row that stays, or else to the title of the page.
// The same for the button of an <.empty_state>, as "Limpar busca", that leaves with it or is hidden
// by the rows that arrived: to the title. And for a button of <.bulk_actions>, as "Limpar seleção",
// that leaves with the selection: to the "Selecionar todos" of the table after the bar, or else to the
// title. The same place when a <.modal> closes and the button of the bar that opened it is gone. With
// the focus anywhere else, nothing changes
const controls = "a[href], button, input, select, textarea, summary"
const all = el => [...el.querySelectorAll(controls)]
const controlsOf = row => all(row).filter(el => !el.closest("dialog"))
// without scrolling: the next row takes the place of the one that left, and who had scrolled away
// from it stays where they are
const focus = el => el.focus({preventScroll: true})
let held, modals, emptied, bar

// the weeks of a <.calendar> are not rows of data: calendar_keys.js moves the focus between its days
const rowOf = el =>
  el.closest("[data-phx-stream]") || el.closest("tbody > tr:not([data-calendar] tr)")
// the other rows, the ones after it first, each side from the nearest
const neighbors = row => {
  const after = [], before = []
  for (let el = row.nextElementSibling; el; el = el.nextElementSibling) after.push(el)
  for (let el = row.previousElementSibling; el; el = el.previousElementSibling) before.push(el)
  return [...after, ...before]
}

// to the control in the same place of the row, or of a row that stays, or else to the title of the page
function focusRow(row, others, index) {
  // a row of a list without an id stays in its place, and then shows the next item
  const next = row.isConnected
    ? row
    : document.getElementById(row.id) || others.find(el => el.isConnected)
  const target = next && (controlsOf(next)[index] || controlsOf(next)[0])
  if (target) return focus(target)
  focusTitle()
}

function focusTitle() {
  const title = document.querySelector("h1")
  if (!title) return
  title.setAttribute("tabindex", "-1")
  focus(title)
}

// the "Selecionar todos" of the table after the bar of <.bulk_actions>, or else the title of the page
function focusSelectAll(bar) {
  const box = [...document.querySelectorAll("thead input[type=checkbox]")]
    .find(el => bar.compareDocumentPosition(el) & Node.DOCUMENT_POSITION_FOLLOWING)
  // hidden with its table when no row is left
  box?.checkVisibility() ? focus(box) : focusTitle()
}

// what opened each <.modal>, to find it again when a patch draws it anew
const opened = new WeakMap()
document.addEventListener("ui:show-modal", ({target, detail}) => {
  const control = detail?.dispatcher
  if (!control) return
  const row = rowOf(control)
  opened.set(target, {
    control, row, bar: control.closest("[data-bulk-actions]"), command: control.getAttribute("phx-click"),
    // where to go if the row leaves while the modal is open
    others: row && neighbors(row), index: row && controlsOf(row).indexOf(control)
  })
}, true)

// the control that opened a <.modal>, or else the one with the same show_modal(id), in the same row
const openerOf = modal => {
  const {control, row, command} = opened.get(modal) || {}
  if (control?.isConnected) return control
  const sameRow = row && (row.isConnected ? row : document.getElementById(row.id))
  // never the button of another item: a modal outside the list can be opened by every row
  if (row && !sameRow) return
  const openers = [...(sameRow || document).querySelectorAll("[phx-click]")].filter(el => {
    const click = el.getAttribute("phx-click")
    return click.includes("ui:show-modal") && click.includes(`"#${modal.id}"`)
  })
  return openers.find(el => el.getAttribute("phx-click") === command) || openers[0]
}

// the focus of a <.modal> that is gone: to what opened it or, with the row gone with its item or
// without the button, to another one, as in focusRow, or, with the bar of <.bulk_actions> emptied,
// where "Limpar seleção" leads
function giveBack(modal) {
  const opener = openerOf(modal)
  if (opener) return focus(opener)
  const {row, others, index, bar} = opened.get(modal)
  if (row) return focusRow(row, others, index)
  if (bar) focusSelectAll(bar)
}

// on close, the browser gives the focus back to what had it on open. When a patch drew that control
// again in the meantime, there is nothing to give it to. "close" does not bubble
document.addEventListener("close", ({target}) => {
  if (!opened.has(target) || target.open) return
  // the browser may not have moved the focus to <body> yet
  if (document.activeElement !== document.body && !target.contains(document.activeElement)) return
  giveBack(target)
}, true)

// a patch that moves an open modal (a control before it was drawn again) stops it from being one:
// it stays open, but the page behind answers again and Escape does not close it. Open it again, with
// the focus where it was
function reopen({modal, focused, index}) {
  // one that left with its row is not opened again
  if (!modal.isConnected || !modal.open || modal.matches(":modal")) return
  // on close, the browser gives the focus back to what had it on open
  const opener = openerOf(modal)
  if (opener) focus(opener)
  // nothing may read the styles between these two, or the opening animation plays again
  modal.removeAttribute("open")
  modal.showModal()
  const target = focused?.isConnected
    ? focused
    : all(modal)[index] || modal.querySelector("[data-close]")
  // here with scrolling: a long modal that was moved is back at its top
  target?.focus()
}

export default {
  onPatchStart() {
    const focused = document.activeElement
    modals = [...document.querySelectorAll("dialog:modal")].map(modal =>
      ({modal, focused: modal.contains(focused) ? focused : null, index: all(modal).indexOf(focused)}))
    // one in a modal is left to the modal
    bar = focused.closest("[data-bulk-actions]")
    emptied = (bar || focused.closest("[data-empty-state]")) && !focused.closest("dialog") && focused
    const row = rowOf(focused)
    if (!row) return (held = null)
    const dialog = focused.closest("dialog")
    // from a modal that leaves with its row, go to the control that opens it
    const control = dialog ? row.querySelector("[data-delete]") : focused
    held = {
      focused, row, dialog,
      index: controlsOf(row).indexOf(control),
      inDialog: dialog && all(dialog).indexOf(focused),
      others: neighbors(row)
    }
  },

  onPatchEnd() {
    modals.forEach(reopen)
    // hidden by CSS, it may still be the active element here
    if (emptied && !emptied.checkVisibility() &&
      [document.body, emptied].includes(document.activeElement))
      return bar ? focusSelectAll(bar) : focusTitle()
    if (document.activeElement !== document.body) return
    // a modal outside the rows that the patch takes out of the page, as one per item, fires no
    // "close"
    if (!held) {
      return modals.forEach(({modal}) => !modal.isConnected && opened.has(modal) && giveBack(modal))
    }
    const {focused, row, dialog, index, inDialog, others} = held
    // the patch only moved it. With an id in the row, a control without one can be moved to the row
    // of another item
    if (focused.isConnected && (!row.id || row.contains(focused))) return focus(focused)
    // a modal that stays open covers the page: the focus can only go to a control of it
    if (dialog?.isConnected && dialog.open) {
      const same = all(dialog)[inDialog]
      return same && focus(same)
    }
    focusRow(row, others, index)
  }
}
