defmodule __APP_WEB_MODULE__.ChoiceFocusLive do
  @moduledoc """
  The page of the browser test of assets/js/choice_focus.js (templates/e2e/choice_focus.js). It is
  not part of the generated project: e2e.sh adds it to the one it tests.

  A radio group and a checkbox with a condition above them, and `#redraw`, a counter in the id of
  the fields that draws them again as new elements.
  """
  use __APP_WEB_MODULE__, :live_view

  @impl true
  def mount(_params, _session, socket),
    do: {:ok, assign(socket, warning: false, redraw: 0, gone: false)}

  @impl true
  def handle_event("warn", _params, socket), do: {:noreply, update(socket, :warning, &(!&1))}
  def handle_event("redraw", _params, socket), do: {:noreply, update(socket, :redraw, &(&1 + 1))}
  def handle_event("remove", _params, socket), do: {:noreply, assign(socket, gone: true)}
  def handle_event("validate", _params, socket), do: {:noreply, socket}

  @impl true
  def render(assigns) do
    ~H"""
    <main class="space-y-4 p-4">
      <h1>Escolhas</h1>
      <p id="state">{@warning} {@redraw} {@gone}</p>

      <form id="choices" phx-change="validate">
        <p :if={@warning} role="alert">Confira o pagamento.</p>
        <div :if={!@gone} id={"fields-#{@redraw}"}>
          <.radio_group
            name="payment"
            legend="Pagamento"
            options={[{"Pix", "pix"}, {"Boleto", "boleto"}]}
            value="pix"
          />
          <label><input type="checkbox" name="gift" value="yes" /> Para presente</label>
        </div>
      </form>
    </main>
    """
  end
end
