defmodule __APP_WEB_MODULE__.RowFocusLive do
  @moduledoc """
  The page of the browser test of assets/js/row_focus.js (templates/e2e/row_focus.js). It is not
  part of the generated project: e2e.sh adds it to the one it tests.

  Query parameters:

    * `list`: "stream"; "rows", a list with `row_id`; "list", a list without it; "noid", a list
      of items without an id
    * `modal`: "row", one in each row; "shared", one for every row, outside the list; "each", one
      per item, outside the list
    * `close`: what closes the shared modal after a delete: "server", "client" or nothing
    * `count`: how many items, 3 unless given
    * `select`: with checkboxes, for the lists that are not a stream; "all" comes with every item
      marked, under the bar of <.bulk_actions>
    * `extra`: a pagination of 3 pages and two empty states, one whose button leaves with it and one
      hidden by the rows of its table
  """
  use __APP_WEB_MODULE__, :live_view

  @impl true
  def mount(params, _session, socket) do
    list = Map.get(params, "list", "stream")

    items =
      ~w(Ana Bruno Caio)
      |> Enum.take(String.to_integer(Map.get(params, "count", "3")))
      |> Enum.with_index(1)
      |> Enum.map(fn {name, id} -> item(list, id, name) end)

    socket =
      assign(socket,
        list: list,
        modal: params["modal"],
        close: params["close"],
        selected: selected(params["select"], items),
        items: items,
        picked: nil,
        top: 0,
        top_modal: true,
        extra: params["extra"],
        page: 1,
        filtered: true,
        tick: 0
      )

    socket = stream(socket, :found, [])

    {:ok, if(list == "stream", do: stream(socket, :items, items), else: socket)}
  end

  defp item("noid", _id, name), do: %{name: name, version: 0, modal: true}
  defp item(_list, id, name), do: %{id: id, name: name, version: 0, modal: true}

  defp selected(nil, _items), do: nil
  defp selected("all", items), do: Enum.map(items, &key/1)
  defp selected(_select, _items), do: []

  # what names an item in the events and in the buttons
  defp key(item), do: Map.get(item, :id, item.name)

  @impl true
  def handle_event(event, params, socket) do
    {:noreply, event |> change(params, socket) |> update(:tick, &(&1 + 1))}
  end

  defp change("delete", %{"id" => id}, socket) do
    {[item], items} = Enum.split_with(socket.assigns.items, &(key(&1) == id))
    socket = assign(socket, items: items)

    socket =
      if socket.assigns.list == "stream", do: stream_delete(socket, :items, item), else: socket

    if socket.assigns.close == "server", do: push_hide_modal(socket, "shared"), else: socket
  end

  defp change("update", %{"id" => id}, socket),
    do: change_item(socket, id, &%{&1 | version: &1.version + 1})

  defp change("drop_modal", %{"id" => "top"}, socket), do: assign(socket, top_modal: false)

  defp change("drop_modal", %{"id" => id}, socket),
    do: change_item(socket, id, &%{&1 | modal: false})

  defp change("move_to_top", %{"id" => id}, socket) do
    item = Enum.find(socket.assigns.items, &(key(&1) == id))
    socket |> stream_delete(:items, item) |> stream_insert(:items, item, at: 0)
  end

  defp change("reset", _params, socket) do
    items = Enum.map(socket.assigns.items, &%{&1 | version: &1.version + 1})
    socket |> assign(items: items) |> stream(:items, items, reset: true)
  end

  defp change("clear_selection", _params, socket), do: assign(socket, selected: [])
  defp change("redraw_top", _params, socket), do: update(socket, :top, &(&1 + 1))
  defp change("page", %{"page" => page}, socket),
    do: assign(socket, page: String.to_integer(page))

  defp change("clear_filter", _params, socket), do: assign(socket, filtered: false)
  defp change("find", _params, socket), do: stream_insert(socket, :found, %{id: 1})
  defp change("pick", %{"id" => id}, socket), do: assign(socket, picked: id)
  defp change(_event, _params, socket), do: socket

  defp change_item(socket, id, change) do
    items = Enum.map(socket.assigns.items, &if(key(&1) == id, do: change.(&1), else: &1))
    socket = assign(socket, items: items)

    if socket.assigns.list == "stream",
      do: stream_insert(socket, :items, Enum.find(items, &(key(&1) == id))),
      else: socket
  end

  # no id in the controls of the rows: LiveView replaces them when the row is drawn again
  @impl true
  def render(assigns) do
    ~H"""
    <main class="space-y-4 p-4">
      <h1>Itens</h1>
      <p id="tick">{@tick}</p>

      <div id={"top-#{@top}"}>
        <button type="button" phx-click={show_modal("top")}>Topo</button>
      </div>
      <.modal :if={@top_modal} id="top" title="Do topo" close_label="Cancelar">Aviso.</.modal>

      <.bulk_actions :if={@selected} count={length(@selected)} on_clear="clear_selection">
        <.button phx-click="noop">Exportar</.button>
        <.button phx-click={show_modal("bulk")}>Arquivar</.button>
      </.bulk_actions>
      <.modal :if={@selected} id="bulk" title="Arquivar?" close_label="Cancelar">Aviso.</.modal>

      <.table
        id="items"
        rows={if @list == "stream", do: @streams.items, else: @items}
        row_id={row_id(@list)}
        row_item={if @list == "stream", do: fn {_id, item} -> item end, else: &Function.identity/1}
        selected={@selected}
      >
        <:col :let={item} label="Nome">{item.name} v{item.version}</:col>
        <:action :let={item}>
          <.button data-item={key(item)} phx-click="noop">Editar</.button>
          <.link data-item={key(item)} data-delete phx-click={ask(@modal, key(item))}>Excluir</.link>
          <.delete_modal :if={@modal == "row"} id={"delete-#{key(item)}"} item={key(item)} />
        </:action>
      </.table>

      <%= if @modal == "each" do %>
        <%= for item <- @items, item.modal do %>
          <.delete_modal id={"delete-#{key(item)}"} item={key(item)} />
        <% end %>
      <% end %>

      <.delete_modal
        :if={@modal == "shared"}
        id="shared"
        item={@picked}
        close={@close == "client"}
      />

      <div :if={@extra} class="space-y-4">
        <.pagination page={@page} total_pages={3} />
        <.empty_state :if={@filtered} title="Nada com esse filtro">
          Nenhum item.
          <:actions><.button id="clear-filter" phx-click="clear_filter">Limpar filtro</.button></:actions>
        </.empty_state>
        <.table id="found" rows={@streams.found}>
          <:col label="Nome">Achado</:col>
          <:empty>
            <.empty_state title="Nada encontrado">
              Nenhum item.
              <:actions><.button id="find" phx-click="find">Limpar busca</.button></:actions>
            </.empty_state>
          </:empty>
        </.table>
      </div>
    </main>
    """
  end

  defp row_id("rows"), do: fn item -> "item-#{item.id}" end
  defp row_id(_list), do: nil

  defp ask("shared", key), do: "pick" |> JS.push(value: %{id: key}) |> show_modal("shared")
  defp ask(nil, _key), do: JS.push("noop")
  defp ask(_modal, key), do: show_modal("delete-#{key}")

  attr :id, :string, required: true
  attr :item, :any, required: true
  attr :close, :boolean, default: false

  defp delete_modal(assigns) do
    ~H"""
    <.modal id={@id} title="Excluir?" close_label="Cancelar">
      Essa ação não pode ser desfeita.
      <:actions>
        <button type="button" data-ok phx-click={confirm(@id, @item, @close)}>Confirmar</button>
      </:actions>
    </.modal>
    """
  end

  defp confirm(id, item, close?) do
    push = JS.push("delete", value: %{id: item})
    if close?, do: hide_modal(push, id), else: push
  end
end
