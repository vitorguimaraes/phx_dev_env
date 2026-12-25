// A patch can take the focus from a row of a stream, and the browser gives it to <body>: the row
// left (deleted here or in another tab), or it stayed and its controls were drawn again (a
// stream_insert of a row that exists replaces the ones without an id, as <.link> and <.button>).
// Give it to the same control of the row, or of a row that stays, or else to the title of the page.
// With the focus anywhere else, nothing changes
const controls = "a[href], button, input, select, textarea, summary"
const all = el => [...el.querySelectorAll(controls)]
const controlsOf = row => all(row).filter(el => !el.closest("dialog"))
// without scrolling: the next row takes the place of the one that left, and who had scrolled away
// from it stays where they are
const focus = el => el.focus({preventScroll: true})
let held

export default {
  onPatchStart() {
    const focused = document.activeElement
    const row = focused.closest("[data-phx-stream]")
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
    if (!held || document.activeElement !== document.body) return
    const {focused, row, dialog, index, inDialog, others} = held
    // the patch only moved it
    if (focused.isConnected) return focus(focused)
    // a modal that stays open covers the page: the focus can only go to a control of it
    if (dialog?.isConnected && dialog.open) {
      const same = all(dialog)[inDialog]
      return same && focus(same)
    }
    const next = document.getElementById(row.id) || others.find(el => el.isConnected)
    const target = next && (controlsOf(next)[index] || controlsOf(next)[0])
    if (target) return focus(target)
    const title = document.querySelector("h1")
    if (!title) return
    title.setAttribute("tabindex", "-1")
    focus(title)
  }
}
