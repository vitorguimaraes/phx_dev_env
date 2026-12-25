// Browser test of assets/js/bad_input.js, run by e2e.sh on the page of bad_input_live.ex, which
// has to be open in the session:
//   playwright-cli -s=<session> --raw run-code --filename=bad_input.js
// Returns one line per case, "ok|<case>" or "FAIL|<case>|<what was found>".
async page => {
  const base = page.url().split("?")[0]
  page.setDefaultTimeout(15000)

  const open = async () => {
    await page.goto(base)
    await page.waitForSelector("[data-phx-main].phx-connected")
  }
  // a round trip to the server: what the page sent before it has been handled by then
  const ping = async () => {
    const tick = await page.textContent("#tick")
    await page.evaluate(
      js => window.liveSocket.execJS(document.getElementById("tick"), js),
      JSON.stringify([["push", {event: "ping"}]]))
    await page.waitForFunction(before => document.getElementById("tick").textContent !== before, tick)
  }

  // as a person types: fill() refuses a value that is not a number
  const type = async (selector, keys) => {
    await page.focus(selector)
    await page.keyboard.press("Control+A")
    await page.keyboard.type(keys)
  }
  // by the button, so the focus is back on the field only if the browser was told to show it
  const send = async form => {
    await page.focus(`${form} button`)
    await page.keyboard.press("Enter")
  }
  const field = selector => page.$eval(selector, el => ({
    badInput: el.validity.badInput,
    focused: document.activeElement === el,
  }))
  const saved = () => page.textContent("#saved")

  // the requests of a new page that act causes
  const navigations = async act => {
    const found = []
    const listen = request => request.isNavigationRequest() && found.push(request.url())
    page.on("request", listen)
    await act()
    await page.waitForTimeout(500)
    page.off("request", listen)
    return found
  }
  // the form of LiveView: the server is not told, and the field is shown
  const heldByLiveView = async selector => {
    // without this, a browser that takes the keys another way would test nothing
    if (!(await field(selector)).badInput) return "the value typed is not a wrong one"
    const pages = await navigations(() => send("#live"))
    if (pages.length) return `the browser went to ${pages[0]}`
    await ping()
    const found = await saved()
    if (found !== "0 10 2026-01-31") return `the server got the form: "${found}"`
    const {badInput, focused} = await field(selector)
    if (!badInput) return "what was typed is gone"
    if (!focused) return "the focus is not on the field"
  }

  const results = []
  // a case that breaks does not stop the others
  const test = async (name, run) => {
    try {
      await open()
      const found = await run()
      results.push(found ? `FAIL|${name}|${found}` : `ok|${name}`)
    } catch (error) {
      results.push(`FAIL|${name}|${error.message.split("\n")[0]}`)
    }
  }

  await test("a number typed wrong does not leave a form of LiveView", async () => {
    await type("#item_price", "1e")
    return heldByLiveView("#item_price")
  })
  await test("an incomplete date does not leave a form of LiveView", async () => {
    // erases the part where the focus lands, and the two others stay
    await page.focus("#item_date")
    await page.keyboard.press("Delete")
    return heldByLiveView("#item_date")
  })
  // without this, a form that never sends anything would pass the two above
  await test("a right value leaves a form of LiveView", async () => {
    await type("#item_price", "25")
    await send("#live")
    await ping()
    const found = await saved()
    if (found !== "1 25 2026-01-31") return `the server has "${found}"`
  })

  const price = "#plain input"

  await test("a number typed wrong does not leave a form without LiveView", async () => {
    await type(price, "1e")
    if (!(await field(price)).badInput) return "the value typed is not a wrong one"
    const found = await navigations(() => send("#plain"))
    if (found.length) return `the browser went to ${found[0]}`
    if (!(await field(price)).focused) return "the focus is not on the field"
  })
  await test("a right value leaves a form without LiveView", async () => {
    await type(price, "25")
    const found = await navigations(() => send("#plain"))
    if (!found.some(url => url.endsWith("?price=25"))) return `the browser went to "${found}"`
  })

  return results.join("\n")
}
