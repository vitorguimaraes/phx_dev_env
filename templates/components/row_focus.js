// A patch can take the focus from a row of a stream or table, and the browser gives it to <body>:
// the row left (deleted here or in another tab), or it stayed and its controls were drawn again (a
// stream_insert of a row that exists replaces the ones without an id, as <.link> and <.button>).
// Give it to the same control of the row, or of a row that stays, or else to the title of the page.
// With the focus anywhere else, nothing changes
const controls = "a[href], button, input, select, textarea, summary"
const all = el => [...el.querySelectorAll(controls)]
const controlsOf = row => all(row).filter(el => !el.closest("dialog"))
// without scrolling: the next row takes the place of the one that left, and who had scrolled away
// from it stays where they are
const focus = el => el.focus({preventScroll: true})
let held, modals

// the control that opens a <.modal>, by its show_modal(id)
const openerOf = modal => [...document.querySelectorAll("[phx-click]")].find(el => {
  const command = el.getAttribute("phx-click")
  return command.includes("ui:show-modal") && command.includes(`"#${modal.id}"`)
})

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
    const row = focused.closest("[data-phx-stream]") || focused.closest("tbody > tr")
    if (!row) return (held = null)
    const dialog = focused.closest("dialog")
    // from a modal that leaves with its row, go to the control that opens it
    const control = dialog ? row.querySelector("[data-delete]") : focused
    const after = [], before = []
    for (let el = row.nextElementSibling; el; el = el.nextElementSibling) after.push(el)
    for (let el = row.previousElementSibling; el; el = el.previousElementSibling) before.push(el)
    held = {
      focused, row, dialog,
      index: controlsOf(row).indexOf(control),
      inDialog: dialog && all(dialog).indexOf(focused),
      others: [...after, ...before]
    }
  },

  onPatchEnd() {
    modals.forEach(reopen)
    if (!held || document.activeElement !== document.body) return
    const {focused, row, dialog, index, inDialog, others} = held
    // the patch only moved it. With an id in the row, a control without one can be moved to the row
    // of another item
    if (focused.isConnected && (!row.id || row.contains(focused))) return focus(focused)
    // a modal that stays open covers the page: the focus can only go to a control of it
    if (dialog?.isConnected && dialog.open) {
      const same = all(dialog)[inDialog]
      return same && focus(same)
    }
    // a row of a list without an id stays in its place, and then shows the next item
    const next = row.isConnected
      ? row
      : document.getElementById(row.id) || others.find(el => el.isConnected)
    const target = next && (controlsOf(next)[index] || controlsOf(next)[0])
    if (target) return focus(target)
    const title = document.querySelector("h1")
    if (!title) return
    title.setAttribute("tabindex", "-1")
    focus(title)
  }
}
