// A row of a stream that leaves the page (deleted here or in another tab) takes the focus with it,
// and the browser gives it to <body>: give it to the same control of a row that stays, or else to
// the title of the page. With the focus anywhere else, nothing changes
const controls = "a[href], button, input, select, textarea"
const controlsOf = row => [...row.querySelectorAll(controls)].filter(el => !el.closest("dialog"))
// without scrolling: the next row takes the place of the one that left, and who had scrolled away
// from it stays where they are
const focus = el => el.focus({preventScroll: true})
let held

export default {
  onPatchStart() {
    const focused = document.activeElement
    const row = focused.closest("[data-phx-stream]")
    if (!row) return (held = null)
    // from a modal of the row, go to the control that opens it
    const control = focused.closest("dialog") ? row.querySelector("[data-delete]") : focused
    const after = [], before = []
    for (let el = row.nextElementSibling; el; el = el.nextElementSibling) after.push(el)
    for (let el = row.previousElementSibling; el; el = el.previousElementSibling) before.push(el)
    held = {row, index: controlsOf(row).indexOf(control), others: [...after, ...before]}
  },

  onPatchEnd() {
    if (!held || held.row.isConnected || document.activeElement !== document.body) return
    const next = document.getElementById(held.row.id) || held.others.find(el => el.isConnected)
    const target = next && (controlsOf(next)[held.index] || controlsOf(next)[0])
    if (target) return focus(target)
    const title = document.querySelector("h1")
    if (!title) return
    title.setAttribute("tabindex", "-1")
    focus(title)
  }
}
