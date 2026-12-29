// A save that fails shows the <.error_summary> at the top of the form, but the focus stays on the
// button and the summary may be above what is on the screen. Take the focus to it, which scrolls
// there and leaves the next Tab on the way to the fields.

// of this form: inside it, or above it and named after the fields it sums up
const summaryOf = form =>
  form.querySelector("[data-error-summary]") ||
    [...document.querySelectorAll("[data-error-summary]")].find(el =>
      form.querySelector(`[name^="${CSS.escape(el.dataset.errorSummary)}["]`))

// LiveView marks the form while the server has not answered the save, and patches the page before
// taking the mark off. Only after a save: the summary that typing changes does not take the focus
let waiting
window.addEventListener("submit", ({target: form}) => {
  waiting?.disconnect()
  let sent = false
  waiting = new MutationObserver(() => {
    if (form.classList.contains("phx-submit-loading")) return sent = true
    if (!sent) return
    waiting.disconnect()
    // LiveView gives the focus back to the button right after taking the mark off: go after that
    setTimeout(() => summaryOf(form)?.focus())
  })
  waiting.observe(form, {attributeFilter: ["class"]})
}, true)

// without LiveView, the form that failed comes back as a new page. On a page of LiveView, a summary
// there from the start is not the answer to a save
if (!document.querySelector("[data-phx-session]")) {
  document.querySelector("[data-error-summary]")?.focus()
}
