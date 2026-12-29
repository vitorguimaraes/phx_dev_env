// Browser test of assets/js/choice_focus.js, run by e2e.sh on the page of choice_focus_live.ex,
// which has to be open in the session:
//   playwright-cli -s=<session> --raw run-code --filename=choice_focus.js
// Returns one line per case, "ok|<case>" or "FAIL|<case>|<what was found>".
async page => {
  const base = page.url().split("?")[0]
  page.setDefaultTimeout(15000)

  // as another tab would cause it: the event is pushed without taking the focus from the field
  const patch = async event => {
    const before = await page.textContent("#state")
    await page.evaluate(
      js => window.liveSocket.execJS(document.getElementById("state"), js),
      JSON.stringify([["push", {event}]]))
    await page.waitForFunction(text => document.getElementById("state").textContent !== text, before)
  }
  const focused = () => page.evaluate(() => {
    const el = document.activeElement
    return el.tagName === "INPUT" ? `${el.name}=${el.value}` : el.tagName.toLowerCase()
  })
  const radio = 'input[value="boleto"]'
  const checkbox = 'input[name="gift"]'

  const results = []
  // a case that breaks does not stop the others
  const test = async (name, selector, events, expected) => {
    try {
      await page.goto(base)
      await page.waitForSelector("[data-phx-main].phx-connected")
      await page.focus(selector)
      for (const event of events) await patch(event)
      const found = await focused()
      results.push(found === expected ? `ok|${name}` : `FAIL|${name}|the focus is on ${found}`)
    } catch (error) {
      results.push(`FAIL|${name}|${error.message.split("\n")[0]}`)
    }
  }

  await test("a radio keeps it when a warning appears above it", radio, ["warn"], "payment=boleto")
  await test("a radio keeps it when the warning leaves", radio, ["warn", "warn"], "payment=boleto")
  await test("a checkbox keeps it when a warning appears above it", checkbox, ["warn"], "gift=yes")
  await test("a radio drawn again gets it back", radio, ["redraw"], "payment=boleto")
  await test("a checkbox drawn again gets it back", checkbox, ["redraw"], "gift=yes")
  await test("a radio that leaves gives it to no other field", radio, ["remove"], "body")

  return results.join("\n")
}
