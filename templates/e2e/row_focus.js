// Browser test of assets/js/row_focus.js, run by e2e.sh on the page of row_focus_live.ex, which
// has to be open in the session:
//   playwright-cli -s=<session> --raw run-code --filename=row_focus.js
// Returns one line per case, "ok|<case>" or "FAIL|<case>|<what was found>". The number of a case
// is the fix that it covers.
async page => {
  const base = page.url().split("?")[0]
  page.setDefaultTimeout(15000)

  // the focus, as "<dialog>(<modal or open>) <text of the control> <item>"
  const where = () => page.evaluate(() => {
    const el = document.activeElement
    if (!el || el === document.body) return "BODY"
    if (el.tagName === "H1") return "H1"
    const dialog = el.closest("dialog")
    const state = dialog && `${dialog.id}(${dialog.matches(":modal") ? "modal" : "open"})`
    const name = el.getAttribute("aria-label") || el.textContent.trim()
    return [state, name, el.dataset.item].filter(Boolean).join(" ")
  })

  const open = async query => {
    await page.goto(`${base}?${query}`)
    await page.waitForSelector("[data-phx-main].phx-connected")
  }
  // the events that a patch leaves behind, as the "close" of a dialog
  const settle = () => page.waitForTimeout(100)
  // waits for the patch of the event that act causes
  const patch = async act => {
    const tick = await page.textContent("#tick")
    await act()
    await page.waitForFunction(before => document.getElementById("tick").textContent !== before, tick)
    await settle()
  }
  // a change that comes from the server, as from another tab: it takes no click or focus
  const server = (event, value = {}) => patch(() => page.evaluate(
    js => window.liveSocket.execJS(document.getElementById("tick"), js),
    JSON.stringify([["push", {event, value}]])))

  const press = async (selector, key = "Enter") => {
    await page.focus(selector)
    await page.keyboard.press(key)
  }
  const del = item => `a[data-item="${item}"]`
  const edit = item => `button[data-item="${item}"]`
  const check = item => `input[aria-label="Selecionar ${item}"]`
  const top = "[id^=top-] button"
  const openModal = async selector => {
    await press(selector)
    await page.waitForSelector("dialog:modal")
  }
  // the modal that every row shares learns its item from the server, after it is open
  const openShared = async item => {
    await patch(() => press(del(item)))
    await page.waitForSelector("dialog:modal")
  }
  const escape = async () => {
    await page.keyboard.press("Escape")
    await page.waitForSelector("dialog[open]", {state: "detached"})
    await settle()
  }
  const confirm = () => patch(() => press("dialog[open] [data-ok]"))

  const results = []
  const expect = async (name, wanted) => {
    const found = await where()
    results.push(found === wanted ? `ok|${name}` : `FAIL|${name}|focus on "${found}", not "${wanted}"`)
  }
  // a case that breaks does not stop the others
  const test = async (name, query, run) => {
    try {
      await open(query)
      await run((wanted, step) => expect(step ? `${name}, ${step}` : name, wanted))
    } catch (error) {
      results.push(`FAIL|${name}|${error.message.split("\n")[0]}`)
    }
  }

  // a row of a stream leaves, deleted in another tab
  await test("1.27 the next row", "list=stream", async is => {
    await page.focus(del(2))
    await server("delete", {id: 2})
    await is("Excluir 3")
  })
  await test("1.27 the last row: the previous one", "list=stream", async is => {
    await page.focus(edit(3))
    await server("delete", {id: 3})
    await is("Editar 2")
  })
  await test("1.27 the only row: the title", "list=stream&count=1", async is => {
    await page.focus(del(1))
    await server("delete", {id: 1})
    await is("H1")
  })
  await test("1.27 a row with its modal open", "list=stream&modal=row", async is => {
    await openModal(del(2))
    await server("delete", {id: 2})
    await is("Excluir 3")
  })
  await test("1.27 the focus elsewhere stays", "list=stream", async is => {
    await page.focus(top)
    await server("delete", {id: 2})
    await is("Topo")
  })

  // the row stays, but LiveView replaces its controls or moves it
  await test("1.28 the row is updated", "list=stream", async is => {
    await page.focus(edit(2))
    await server("update", {id: 2})
    await is("Editar 2")
  })
  await test("1.28 the row is moved", "list=stream", async is => {
    await page.focus(del(3))
    await server("move_to_top", {id: 3})
    await is("Excluir 3")
  })
  await test("1.28 the stream is reset", "list=stream", async is => {
    await page.focus(edit(2))
    await server("reset")
    await is("Editar 2")
  })

  await test("1.32 the modal of an updated row stays a modal", "list=stream&modal=row", async is => {
    await openModal(del(2))
    await server("update", {id: 2})
    await is("delete-2(modal) Cancelar")
    await escape()
    await is("Excluir 2", "closed with Escape")
  })

  // a list that is not a stream
  await test("1.33 row_id: the next row", "list=rows", async is => {
    await page.focus(del(2))
    await server("delete", {id: 2})
    await is("Excluir 3")
  })
  await test("1.33 row_id: the last row", "list=rows", async is => {
    await page.focus(del(3))
    await server("delete", {id: 3})
    await is("Excluir 2")
  })
  await test("1.33 items without id: the last row", "list=noid", async is => {
    await page.focus(del("Caio"))
    await server("delete", {id: "Caio"})
    await is("Excluir Bruno")
  })
  await test("1.33 items without id: the only row", "list=noid&count=1", async is => {
    await page.focus(del("Ana"))
    await server("delete", {id: "Ana"})
    await is("H1")
  })

  // on close, the control that opened the modal is no longer the one that was drawn
  await test("1.35 the row of the opener is updated", "list=stream&modal=shared", async is => {
    await openShared(2)
    await server("update", {id: 2})
    await escape()
    await is("Excluir 2")
  })
  await test("1.35 the button at the top is drawn again", "list=stream", async is => {
    await openModal(top)
    await server("redraw_top")
    await escape()
    await is("Topo")
  })

  // a list without row_id: without the one that table.ex gives, the rows are reused by position
  await test("1.36 a row above leaves", "list=list", async is => {
    await page.focus(del(2))
    await server("delete", {id: 1})
    await is("Excluir 2")
  })
  await test("1.36 the checkbox of a row", "list=list&select=1", async is => {
    await page.focus(check(2))
    await server("delete", {id: 1})
    await is("Selecionar 2")
  })

  // one modal for every row, outside the list: the row that opened it is deleted through it
  const shared = "list=stream&modal=shared"
  await test("1.41 closed by the server: the next row", `${shared}&close=server`, async is => {
    await openShared(2)
    await confirm()
    await is("Excluir 3")
  })
  await test("1.41 closed by the client: the next row", `${shared}&close=client`, async is => {
    await openShared(2)
    await confirm()
    await is("Excluir 3")
  })
  await test("1.41 left open, then Escape", shared, async is => {
    await openShared(2)
    await confirm()
    await escape()
    await is("Excluir 3")
  })
  await test("1.41 the last row", `${shared}&close=server`, async is => {
    await openShared(3)
    await confirm()
    await is("Excluir 2")
  })
  await test("1.41 the only row: the title", `${shared}&close=server&count=1`, async is => {
    await openShared(1)
    await confirm()
    await is("H1")
  })
  await test("1.41 a list with row_id", "list=rows&modal=shared&close=server", async is => {
    await openShared(2)
    await confirm()
    await is("Excluir 3")
  })

  // one modal per item, outside the list: a patch removes it, with no "close"
  await test("1.44 deleted through its modal", "list=stream&modal=each", async is => {
    await openModal(del(2))
    await confirm()
    await is("Excluir 3")
  })
  await test("1.44 deleted elsewhere with the modal open", "list=rows&modal=each", async is => {
    await openModal(del(2))
    await server("delete", {id: 2})
    await is("Excluir 3")
  })
  await test("1.44 the only row: the title", "list=stream&modal=each&count=1", async is => {
    await openModal(del(1))
    await confirm()
    await is("H1")
  })
  await test("1.44 the modal leaves and the row stays", "list=stream&modal=each", async is => {
    await openModal(del(2))
    await server("drop_modal", {id: 2})
    await is("Excluir 2")
  })
  await test("1.44 the modal of the button at the top leaves", "list=stream", async is => {
    await openModal(top)
    await server("drop_modal", {id: "top"})
    await is("Topo")
  })

  // the arrows of <.pagination> at the ends, and the buttons of an <.empty_state>
  const arrow = name => `button[aria-label="${name}"]`
  await test("3.3.7 the last page: the focus stays on the arrow", "extra=1", async is => {
    await patch(() => press(arrow("Próxima página")))
    await patch(() => press(arrow("Próxima página")))
    await is("Próxima página")
  })
  await test("3.3.7 the first page: the focus stays on the arrow", "extra=1", async is => {
    await patch(() => press(arrow("Próxima página")))
    await patch(() => press(arrow("Página anterior")))
    await is("Página anterior")
  })
  await test("3.3.7 the button of an empty state that leaves: the title", "extra=1", async is => {
    await patch(() => press("#clear-filter"))
    await is("H1")
  })
  await test("3.3.7 the button of an empty state hidden by rows: the title", "extra=1", async is => {
    await patch(() => press("#find"))
    await is("H1")
  })

  // the button of <.bulk_actions> leaves with the selection
  await test("1.51 Limpar seleção: the checkbox of all", "list=list&select=all", async is => {
    await patch(() => press('button:has-text("Limpar seleção")'))
    await is("Selecionar todos")
  })
  // the modal stays open after the button that opened it left with the selection
  await test("1.51 the modal of a button of the bar, then Escape", "list=list&select=all", async is => {
    await openModal('button:has-text("Arquivar")')
    await server("clear_selection")
    await escape()
    await is("Selecionar todos")
  })

  return results.join("\n")
}
