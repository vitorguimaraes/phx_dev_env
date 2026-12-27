defmodule __APP_WEB_MODULE__.ErrorFocusLive do
  @moduledoc """
  The page of the browser test of assets/js/error_focus.js (templates/e2e/error_focus.js). It is
  not part of the generated project: e2e.sh adds it to the one it tests.

  Two forms taller than the screen: one with the summary above it, one with the summary inside, as
  the generators write. Saving fails while the name is empty.
  """
  use __APP_WEB_MODULE__, :live_view

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, above: form(:above, ""), inside: form(:inside, ""), submitted: [])}
  end

  @impl true
  def handle_event("validate", params, socket), do: {:noreply, check(socket, params)}

  def handle_event("save", params, socket) do
    [{key, _}] = Map.to_list(Map.take(params, ["above", "inside"]))
    {:noreply, socket |> check(params) |> update(:submitted, &[key | &1])}
  end

  defp check(socket, %{"above" => %{"name" => name}}),
    do: assign(socket, above: form(:above, name))

  defp check(socket, %{"inside" => %{"name" => name}}),
    do: assign(socket, inside: form(:inside, name))

  defp form(as, name) do
    errors = if name == "", do: [name: {"não pode ficar em branco", []}], else: []
    to_form(%{"name" => name}, as: as, errors: errors)
  end

  @impl true
  def render(assigns) do
    ~H"""
    <main class="space-y-4 p-4">
      <h1>Resumo</h1>

      <.error_summary :if={"above" in @submitted} form={@above} fields={[name: "Nome"]} />
      <.form for={@above} id="above" phx-change="validate" phx-submit="save" novalidate>
        <.input field={@above[:name]} label="Nome" />
        <div style="height: 1000px"></div>
        <.button phx-disable-with="Salvando…">Salvar</.button>
      </.form>

      <.form for={@inside} id="inside" phx-change="validate" phx-submit="save" novalidate>
        <.error_summary :if={"inside" in @submitted} form={@inside} fields={[name: "Nome"]} />
        <.input field={@inside[:name]} label="Nome" />
        <div style="height: 1000px"></div>
        <.button phx-disable-with="Salvando…">Salvar</.button>
      </.form>
    </main>
    """
  end
end
