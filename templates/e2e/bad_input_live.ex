defmodule __APP_WEB_MODULE__.BadInputLive do
  @moduledoc """
  The page of the browser test of assets/js/bad_input.js (templates/e2e/bad_input.js). It is not
  part of the generated project: e2e.sh adds it to the one it tests.

  Two forms with `novalidate`, as the generated ones: one of LiveView, as of phx.gen.live, and
  one that the browser sends by itself, as of phx.gen.html. `#saved` tells how many times the
  server got the first one, and with what values.
  """
  use __APP_WEB_MODULE__, :live_view

  @stored %{"price" => "10", "date" => "2026-01-31"}

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, form: to_form(@stored, as: :item), stored: @stored, saves: 0, tick: 0)}
  end

  @impl true
  def handle_event("validate", %{"item" => params}, socket),
    do: {:noreply, assign(socket, form: to_form(params, as: :item))}

  def handle_event("save", %{"item" => params}, socket) do
    socket = assign(socket, form: to_form(params, as: :item), stored: params)
    {:noreply, update(socket, :saves, &(&1 + 1))}
  end

  def handle_event("ping", _params, socket), do: {:noreply, update(socket, :tick, &(&1 + 1))}

  @impl true
  def render(assigns) do
    ~H"""
    <main class="space-y-4 p-4">
      <h1>Formulários</h1>
      <p id="tick">{@tick}</p>
      <p id="saved">{Enum.join([@saves, @stored["price"], @stored["date"]], " ")}</p>

      <.form for={@form} id="live" phx-change="validate" phx-submit="save" novalidate>
        <.input field={@form[:price]} type="number" label="Preço" />
        <.input field={@form[:date]} type="date" label="Data" />
        <.button>Salvar</.button>
      </.form>

      <form id="plain" action="/bad-input" method="get" novalidate>
        <input type="number" name="price" value="10" aria-label="Preço sem LiveView" />
        <button>Enviar</button>
      </form>
    </main>
    """
  end
end
