  @doc """
  Renders a table in a frame that scrolls sideways. On a narrow screen each row is stacked,
  with the column label beside each value.

  ## Examples

      <.table id="users" rows={@users}>
        <:col :let={user} label="Nome">{user.name}</:col>
        <:col :let={user} label="Total" numeric>{user.total}</:col>
      </.table>

  With `selected` each row gets a checkbox. It works with the list of a page, not with a stream:
  the rows of a stream are not drawn again when the selection changes.

      <.table id="users" rows={@users} selected={@selected}>

  Without `row_id`, each row of a list is named by the id of its item, unless one has none or
  two have the same.

  What is in the `:empty` slot takes the place of the table while it has no rows, with a stream
  too.

      <.table id="users" rows={@users}>
        <:col :let={user} label="Nome">{user.name}</:col>
        <:empty><.empty_state title="Nenhum usuário ainda">Convide o primeiro.</.empty_state></:empty>
      </.table>
  """
  attr :id, :string, required: true
  attr :rows, :list, required: true
  attr :row_id, :any, default: nil, doc: "the function for generating the row id"
  attr :row_click, :any, default: nil, doc: "the function for handling phx-click on each row"

  attr :row_item, :any,
    default: &Function.identity/1,
    doc: "the function for mapping each row before calling the :col and :action slots"

  attr :selected, :list, default: nil, doc: "the ids of the selected rows; nil for no checkboxes"
  attr :select_id, :any, default: nil, doc: "the function that gives the id of an item, or `.id`"
  attr :select_label, :any, default: nil, doc: "the function that names an item, or its id"
  attr :on_select, :string, default: "select-row", doc: "the event, sent with the id of the row"
  attr :on_select_all, :string, default: "select-all", doc: "the event of the header checkbox"

  slot :col, required: true do
    attr :label, :string
    attr :numeric, :boolean, doc: "aligned to the right, with digits of the same width"
  end

  slot :action, doc: "the slot for showing user actions in the last table column"
  slot :empty, doc: "what takes the place of the table while it has no rows"

  def table(assigns) do
    stream? = is_struct(assigns.rows, Phoenix.LiveView.LiveStream)

    if stream? && assigns.selected do
      raise ArgumentError, "<.table selected={...}> needs a list in rows, not a stream"
    end

    assigns =
      if stream?,
        do: assign(assigns, row_id: assigns.row_id || fn {id, _item} -> id end),
        else: name_rows(assigns)

    assigns = assigns |> assign(stream?: stream?) |> table_selection()

    ~H"""
    <div class={[
      "overflow-x-auto rounded-box border-base-300",
      if(@empty == [], do: "border", else: "has-[>table>tbody>tr]:border")
    ]}>
      <table
        role="table"
        class={[
          "table table-zebra max-sm:block",
          @empty != [] && "peer [&:not(:has(>tbody>tr))]:hidden"
        ]}
      >
        <thead role="rowgroup" class={if @selectable?, do: "max-sm:block", else: "max-sm:sr-only"}>
          <tr role="row" class="max-sm:block">
            <th :if={@selectable?} role="columnheader" class="w-0 max-sm:block max-sm:w-auto">
              <label class="flex min-h-6 cursor-pointer items-center gap-2">
                <input
                  type="checkbox"
                  class="checkbox checkbox-sm"
                  checked={@all_selected?}
                  phx-click={@on_select_all}
                  aria-label={gettext("Selecionar todos")}
                />
                <span class="sm:hidden" aria-hidden="true">{gettext("Selecionar todos")}</span>
              </label>
            </th>
            <th
              :for={col <- @col}
              role="columnheader"
              class={[col[:numeric] && "text-right", @selectable? && "max-sm:sr-only"]}
            >
              {col[:label]}
            </th>
            <th :if={@action != []} role="columnheader" class={@selectable? && "max-sm:sr-only"}>
              <span class="sr-only">{gettext("Ações")}</span>
            </th>
          </tr>
        </thead>
        <tbody id={@id} role="rowgroup" class="max-sm:block" phx-update={@stream? && "stream"}>
          <tr
            :for={row <- @rows}
            id={@row_id && @row_id.(row)}
            role="row"
            class="max-sm:block max-sm:py-2"
          >
            <td :if={@selectable?} role="cell" class="w-0 max-sm:block max-sm:w-auto max-sm:py-1">
              <input
                type="checkbox"
                class="checkbox checkbox-sm"
                checked={MapSet.member?(@selected_ids, @row_value.(row))}
                phx-click={@on_select}
                phx-value-id={@row_value.(row)}
                aria-label={gettext("Selecionar %{name}", name: @row_name.(@row_item.(row)))}
              />
            </td>
            <td
              :for={col <- @col}
              role="cell"
              phx-click={@row_click && @row_click.(row)}
              class={[
                "max-sm:flex max-sm:items-center max-sm:justify-between max-sm:gap-4 max-sm:py-1",
                col[:numeric] && "text-right tabular-nums",
                @row_click && "hover:cursor-pointer"
              ]}
            >
              <span :if={col[:label]} class="shrink-0 font-semibold sm:hidden" aria-hidden="true">
                {col[:label]}
              </span>
              <div class="min-w-0 max-sm:ml-auto max-sm:text-right max-sm:wrap-anywhere">
                {render_slot(col, @row_item.(row))}
              </div>
            </td>
            <td
              :if={@action != []}
              role="cell"
              class="w-0 font-semibold max-sm:block max-sm:w-auto max-sm:py-1"
            >
              <div class="flex gap-4 max-sm:justify-end">
                <%= for action <- @action do %>
                  {render_slot(action, @row_item.(row))}
                <% end %>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
      <%!-- the rows of a stream are only in the page: CSS tells whether there is one --%>
      <div :if={@empty != [] && (@stream? || @rows == [])} class="peer-has-[>tbody>tr]:hidden">
        {render_slot(@empty)}
      </div>
    </div>
    """
  end

  # without an id in the rows, row_focus.js cannot follow the one with the focus: when a row above
  # it leaves, the focus stays in the same place, now on the button of another item
  defp name_rows(%{row_id: nil, id: table, row_item: row_item} = assigns) do
    item_id = assigns.select_id || (&own_id/1)
    row_id = &item_id.(row_item.(&1))
    ids = Enum.map(assigns.rows, row_id)

    # a repeated id in the page is worse than a row without one
    if Enum.all?(ids, &(is_binary(&1) or is_integer(&1))) and ids == Enum.uniq(ids),
      do: assign(assigns, row_id: &"#{table}-row-#{row_id.(&1)}"),
      else: assigns
  end

  defp name_rows(assigns), do: assigns

  defp own_id(%{id: id}), do: id
  defp own_id(_item), do: nil

  # what the checkboxes need; row_value and row_name take a row as it comes in rows
  defp table_selection(assigns) do
    item_id = assigns.select_id || (& &1.id)
    row_value = &to_string(item_id.(assigns.row_item.(&1)))
    selected_ids = MapSet.new(assigns.selected || [], &to_string/1)

    all_selected? =
      assigns.selected != nil && assigns.rows != [] &&
        Enum.all?(assigns.rows, &MapSet.member?(selected_ids, row_value.(&1)))

    assign(assigns,
      selectable?: assigns.selected != nil,
      selected_ids: selected_ids,
      all_selected?: all_selected?,
      row_value: row_value,
      row_name: assigns.select_label || (& &1.id)
    )
  end
