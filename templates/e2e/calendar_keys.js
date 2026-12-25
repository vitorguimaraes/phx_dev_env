// Browser test of assets/js/calendar_keys.js, run by e2e.sh on the page of calendar_keys_live.ex,
// which has to be open in the session:
//   playwright-cli -s=<session> --raw run-code --filename=calendar_keys.js
// Returns one line per case, "ok|<case>" or "FAIL|<case>|<what was found>".
async page => {
  const base = page.url().split("?")[0]
  page.setDefaultTimeout(15000)

  // the focus: the date of a day, or else the id or the name of the control
  const where = () => page.evaluate(() => {
    const el = document.activeElement
    if (!el || el === document.body) return "BODY"
    if (el.matches("[data-calendar] tbody button")) return el.getAttribute("phx-value-date")
    return el.id || el.getAttribute("aria-label") || el.tagName
  })
  const open = async (query = "") => {
    await page.goto(`${base}?${query}`)
    await page.waitForSelector("[data-phx-main].phx-connected")
  }
  // until the server has answered what the page sent
  const settle = async () => {
    await page.waitForFunction(() => !document.querySelector(".phx-click-loading"))
    await page.waitForTimeout(100)
  }
  const press = async (...keys) => {
    for (const key of keys) {
      await page.keyboard.press(key)
      await settle()
    }
  }
  // from the button before the calendar, past the two arrows of the header
  const enter = async () => {
    await page.focus("#before")
    await press("Tab", "Tab", "Tab")
  }

  const results = []
  // a case that breaks does not stop the others
  const test = async (name, query, run) => {
    const expect = async (wanted, step) => {
      const found = await where()
      const label = step ? `${name}, ${step}` : name
      results.push(found === wanted ? `ok|${label}` : `FAIL|${label}|"${found}", not "${wanted}"`)
    }
    try {
      await open(query)
      await enter()
      await run(expect)
    } catch (error) {
      results.push(`FAIL|${name}|${error.message.split("\n")[0]}`)
    }
  }

  await test("one stop of Tab", "", async is => {
    await is("2026-01-15", "the selected day")
    await press("Tab")
    await is("after", "Tab leaves the days")
    await press("Shift+Tab")
    await is("2026-01-15", "Shift+Tab comes back")
  })

  await test("the arrows, Home and End", "", async is => {
    await press("ArrowRight")
    await is("2026-01-16", "right")
    await press("ArrowDown")
    await is("2026-01-23", "down")
    await press("ArrowLeft")
    await is("2026-01-22", "left")
    await press("ArrowUp")
    await is("2026-01-15", "up")
    await press("Home")
    await is("2026-01-11", "Home")
    await press("End")
    await is("2026-01-17", "End")
    const scrolled = await page.evaluate(() => window.scrollY)
    results.push(scrolled === 0 ? "ok|the keys do not scroll" : `FAIL|the keys do not scroll|${scrolled}px`)
    await press("Tab")
    await is("after", "Tab leaves from the day reached")
    await press("Shift+Tab")
    await is("2026-01-17", "and Shift+Tab comes back to it")
  })

  await test("after a patch", "", async is => {
    await press("ArrowRight", "Enter")
    await is("2026-01-16", "Enter selects and stays")
    await press("ArrowRight", "Tab")
    await is("after", "Tab leaves after the selection")
    await press("Shift+Tab", "ArrowRight")
    const tick = await page.textContent("#tick")
    await page.evaluate(js => window.liveSocket.execJS(document.getElementById("tick"), js),
      JSON.stringify([["push", {event: "ping"}]]))
    await page.waitForFunction(before => document.getElementById("tick").textContent !== before, tick)
    await press("Tab")
    await is("after", "Tab leaves after a change of the server")
  })

  await test("another month", "", async is => {
    await press("PageDown")
    await is("2026-02-15", "Page Down")
    await press("PageUp")
    await is("2026-01-15", "Page Up")
    await press("ArrowDown", "ArrowDown", "ArrowDown")
    await is("2026-02-05", "down from the last week")
    await press("ArrowUp")
    await is("2026-01-29", "up from the first week")
    await press("End", "ArrowRight")
    await is("2026-02-01", "right from the last day")
    await press("ArrowLeft")
    await is("2026-01-31", "left from the first day")
    await press("PageDown")
    await is("2026-02-28", "to a shorter month")
    await press("Tab")
    await is("after", "Tab leaves the new month")
  })

  await test("the arrows of the header", "", async is => {
    await press("Shift+Tab", "Enter", "Tab")
    await is("2026-02-01", "the first day of the month shown is the stop")
  })

  await test("a month that the server does not show", "stuck=true", async is => {
    await press("PageDown")
    await is("2026-01-15", "the focus stays")
    await press("ArrowRight")
    await is("2026-01-16", "the arrows still answer")
  })

  // a slow connection, to act before the month arrives
  await test("while the month is on its way", "", async is => {
    await page.evaluate(() => window.liveSocket.enableLatencySim(500))
    try {
      await page.keyboard.press("PageDown")
      await page.keyboard.press("PageDown")
      await page.waitForTimeout(700)
      await settle()
      await is("2026-02-15", "a second key does not skip a month")
      await page.keyboard.press("PageDown")
      await page.focus("#after")
      await page.waitForTimeout(700)
      await settle()
      await is("after", "the focus taken elsewhere stays there")
    } finally {
      await page.evaluate(() => window.liveSocket.disableLatencySim())
    }
  })

  return results.join("\n")
}
