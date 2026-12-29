defmodule __APP_WEB_MODULE__.CalendarKeysLive do
  @moduledoc """
  The page of the browser test of assets/js/calendar_keys.js (templates/e2e/calendar_keys.js). It
  is not part of the generated project: e2e.sh adds it to the one it tests.

  A `<.calendar>` of January 2026, with the 15th selected, between two buttons. `#tick` counts the
  patches asked by the test. With `?stuck=true`, the server does not show another month.
  """
  use __APP_WEB_MODULE__, :live_view

  @impl true
  def mount(params, _session, socket) do
    {:ok,
     assign(socket,
       month: ~D[2026-01-15],
       selected: ~D[2026-01-15],
       stuck: params["stuck"] == "true",
       tick: 0
     )}
  end

  @impl true
  def handle_event("show-month", _params, %{assigns: %{stuck: true}} = socket),
    do: {:noreply, socket}

  def handle_event("show-month", %{"date" => date}, socket),
    do: {:noreply, assign(socket, month: Date.from_iso8601!(date))}

  def handle_event("select-date", %{"date" => date}, socket),
    do: {:noreply, assign(socket, selected: Date.from_iso8601!(date))}

  def handle_event("ping", _params, socket), do: {:noreply, update(socket, :tick, &(&1 + 1))}

  @impl true
  def render(assigns) do
    ~H"""
    <main class="space-y-4 p-4">
      <h1>Calendário</h1>
      <p id="tick">{@tick}</p>
      <button type="button" id="before">Antes</button>
      <.calendar month={@month} selected={@selected} />
      <button type="button" id="after">Depois</button>
      <%!-- something to scroll: the arrows on a day must not --%>
      <div class="h-screen"></div>
    </main>
    """
  end
end
