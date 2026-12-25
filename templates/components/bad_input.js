// The forms have novalidate, so the server validates them and says the error under the field. But a
// number or a date typed wrong has no value to send: the server would get the field empty, and
// saving would erase what was there. Hold the form and let the browser say what is wrong with that
// field. In the capture phase on window, this runs before the listeners of LiveView
window.addEventListener("submit", event => {
  const field = [...(event.target.elements || [])].find(el => el.willValidate && el.validity.badInput)
  if (!field) return
  event.preventDefault()
  event.stopPropagation()
  field.reportValidity()
}, true)
