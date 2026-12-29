// Browser test of assets/js/error_focus.js, run by e2e.sh on the page of error_focus_live.ex, which
// has to be open in the session:
//   playwright-cli -s=<session> --raw run-code --filename=error_focus.js
// Returns one line per case, "ok|<case>" or "FAIL|<case>|<what was found>".
async page => {
  const base = page.url().split("?")[0]
  page.setDefaultTimeout(15000)
  await page.setViewportSize({width: 320, height: 568})

  const open = async () => {
    await page.goto(base)
    await page.waitForSelector("[data-phx-main].phx-connected")
  }
  const save = async form => {
    await page.focus(`${form} button`)
    await page.keyboard.press("Enter")
  }
  // the focus on the summary of that form, and the summary on the screen
  const onSummary = async name => {
    await page.waitForFunction(
      name => document.activeElement.dataset.errorSummary === name, name, {timeout: 5000})
      .catch(() => {})
    return page.evaluate(name => {
      const el = document.activeElement
      if (el.dataset.errorSummary !== name) return `the focus is on ${el.tagName} ${el.id}`
      // the focus is what says the summary: the group needs the name its texts give
      const texts = (el.getAttribute("aria-labelledby") || "").split(" ")
        .map(id => document.getElementById(id)?.textContent.trim())
      if (el.getAttribute("role") !== "group" || !texts.every(Boolean)) {
        return `the summary has no name (${el.getAttribute("aria-labelledby")})`
      }
      const {top, bottom} = el.getBoundingClientRect()
      if (top < 0 || bottom > innerHeight) return `the summary is out of the screen (${top})`
    }, name)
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

  await test("a save that fails takes the focus to the summary above the form", async () => {
    await save("#above")
    return onSummary("above")
  })
  await test("a second save that fails takes it there again", async () => {
    await save("#above")
    await onSummary("above")
    await save("#above")
    return onSummary("above")
  })
  await test("the summary inside a form takes the focus too", async () => {
    await save("#inside")
    return onSummary("inside")
  })
  await test("typing does not take the focus to the summary", async () => {
    await save("#above")
    await onSummary("above")
    await page.focus("#above_name")
    await page.keyboard.type("a")
    await page.keyboard.press("Backspace")
    await page.waitForSelector("[data-error-summary=above]")
    await page.waitForTimeout(500)
    const id = await page.evaluate(() => document.activeElement.id)
    if (id !== "above_name") return `the focus is on "${id}"`
  })

  return results.join("\n")
}
