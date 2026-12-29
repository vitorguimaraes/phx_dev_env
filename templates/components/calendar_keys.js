// The days of a <.calendar> are one stop of Tab, and the keys move between them: the arrows by a
// day or a week, Home and End to the ends of the week, Page Up and Page Down by a month. For a day
// of another month, this asks the server for it, as the arrows of the header do
const daysOf = calendar => [...calendar.querySelectorAll("tbody button")]
const dayOf = el => el.closest?.("[data-calendar] tbody button")
// the day that Tab reaches. A patch puts it back where the server has it, so this runs on each key
const setStop = day => daysOf(day.closest("[data-calendar]"))
  .forEach(el => el.tabIndex = el === day ? 0 : -1)
const go = day => {
  setStop(day)
  day.focus()
}

// in UTC, so that no time zone moves a date to another day
const addDays = (date, days) => new Date(date.getTime() + days * 24 * 60 * 60 * 1000)
// the same day of another month, or else its last one
const addMonths = (date, months) => {
  const last = new Date(Date.UTC(date.getUTCFullYear(), date.getUTCMonth() + months + 1, 0))
  last.setUTCDate(Math.min(date.getUTCDate(), last.getUTCDate()))
  return last
}
const moves = {
  ArrowLeft: date => addDays(date, -1),
  ArrowRight: date => addDays(date, 1),
  ArrowUp: date => addDays(date, -7),
  ArrowDown: date => addDays(date, 7),
  Home: date => addDays(date, -date.getUTCDay()),
  End: date => addDays(date, 6 - date.getUTCDay()),
  PageUp: date => addMonths(date, -1),
  PageDown: date => addMonths(date, 1)
}

// the calendars that wait for the server to draw another month
const waiting = new WeakSet()

function showMonth(calendar, which, find) {
  const button = calendar.querySelector(`[data-month=${which}]`)
  const loading = () => button.classList.contains("phx-click-loading")
  button.click()
  // without a connection the click does nothing, and there is nothing to wait for
  if (!loading()) return
  waiting.add(calendar)
  const observer = new MutationObserver(() => {
    const day = find()
    // nothing drawn yet. Without the day and without loading, the server did not show that month
    if (!day && loading()) return
    observer.disconnect()
    waiting.delete(calendar)
    // never take the focus from who has left the calendar in the meantime
    const focused = document.activeElement
    if (day && (focused === document.body || calendar.contains(focused))) go(day)
  })
  observer.observe(calendar, {subtree: true, childList: true, attributes: true})
}

document.addEventListener("focusin", ({target}) => {
  if (dayOf(target)) setStop(target)
})

document.addEventListener("keydown", event => {
  const day = dayOf(event.target)
  if (!day) return
  // before the browser moves the focus on Tab, too
  setStop(day)
  const move = moves[event.key]
  if (!move || event.altKey || event.ctrlKey || event.metaKey || event.shiftKey) return
  event.preventDefault()
  const calendar = day.closest("[data-calendar]")
  // a repeated key would count from the month that is leaving
  if (waiting.has(calendar)) return
  const from = day.getAttribute("phx-value-date")
  const date = move(new Date(`${from}T00:00:00Z`)).toISOString().slice(0, 10)
  const find = () => daysOf(calendar).find(el => el.getAttribute("phx-value-date") === date)
  const target = find()
  if (target) return go(target)
  showMonth(calendar, date < from ? "previous" : "next", find)
})
