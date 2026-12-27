// A patch that moves a radio or a checkbox, or draws it again (a condition that appears above the
// group), takes the focus from it, and the browser gives it to <body>. LiveView gives it back to
// text fields and selects only. Wraps the `dom` callbacks of liveSocket, and runs after them: where
// row_focus.js already chose a place for the focus, nothing changes
const choice = "input[type=radio], input[type=checkbox]"
let held

// the one that is in the page: the same element, or the one drawn in its place
const current = input =>
  input.isConnected
    ? input
    : [...document.querySelectorAll(choice)].find(el =>
        el.type === input.type && el.name === input.name && el.value === input.value &&
          el.form?.id === input.formId)

export default function choiceFocus(dom) {
  return {
    ...dom,
    onPatchStart(container) {
      dom.onPatchStart?.(container)
      const input = document.activeElement
      held = input.matches(choice) && input
      // a removed element has no form anymore
      if (held) held.formId = held.form?.id
    },
    onPatchEnd(container) {
      dom.onPatchEnd?.(container)
      // without scrolling: the focus did not move for who is looking
      if (held && document.activeElement === document.body) current(held)?.focus({preventScroll: true})
    }
  }
}
