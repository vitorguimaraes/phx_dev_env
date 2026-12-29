defmodule __APP_WEB_MODULE__.UI.Actions do
  @moduledoc """
  Actions: dropdown, bulk actions, floating action button, modal, swap and theme controller. The
  button is `CoreComponents.button/1`.
  """
  use Phoenix.Component
  use Gettext, backend: __APP_WEB_MODULE__.Gettext

  import __APP_WEB_MODULE__.CoreComponents, only: [button: 1, icon: 1]

  alias Phoenix.LiveView.JS

  attr :id, :string, required: true
  attr :label, :string, required: true
  attr :align, :string, default: "start", values: ~w(start center end)
  attr :direction, :string, default: "bottom", values: ~w(bottom top left right)
  attr :open, :boolean, default: false, doc: "shown open, and a click outside does not close it"

  slot :item, required: true, doc: "one action or link of the menu" do
    attr :on_click, :any, doc: "the event or JS command of an action"
    attr :navigate, :string
    attr :patch, :string
    attr :href, :string
    attr :method, :string, doc: "of href, such as delete"
    attr :danger, :boolean, doc: "deletes or cancels: set apart and in the error color"
    attr :class, :any
  end

  def dropdown(assigns) do
    aligns = %{
      "start" => "dropdown-start",
      "center" => "dropdown-center",
      "end" => "dropdown-end"
    }

    directions = %{
      "bottom" => "dropdown-bottom",
      "top" => "dropdown-top",
      "left" => "dropdown-left",
      "right" => "dropdown-right"
    }

    assigns =
      assign(assigns,
        align_class: aligns[assigns.align],
        direction_class: directions[assigns.direction]
      )

    ~H"""
    <details
      id={@id}
      class={["dropdown", @align_class, @direction_class]}
      phx-mounted={JS.ignore_attributes(["open"])}
      phx-click-away={!@open && JS.remove_attribute("open")}
      open={@open}
    >
      <summary class="btn">
        {@label} <.icon name="lucide-chevron-down" class="size-4" />
      </summary>
      <ul class="menu dropdown-content z-10 my-1 w-52 rounded-box border border-base-300 bg-base-100 p-2 shadow-sm">
        <li
          :for={item <- @item}
          class={[item[:danger] && "mt-1 border-t border-base-300 pt-1", item[:class]]}
        >
          <%= cond do %>
            <% item[:navigate] || item[:patch] || item[:href] -> %>
              <.link
                navigate={item[:navigate]}
                patch={item[:patch]}
                href={item[:href]}
                method={item[:method] || "get"}
                class={item[:danger] && "text-error"}
              >
                {render_slot(item)}
              </.link>
            <% item[:on_click] -> %>
              <button
                type="button"
                phx-click={choose(item[:on_click], @id)}
                class={item[:danger] && "text-error"}
              >
                {render_slot(item)}
              </button>
            <% true -> %>
              {render_slot(item)}
          <% end %>
        </li>
      </ul>
    </details>
    """
  end

  # an action also closes the menu: it may open a modal
  defp choose(%JS{} = js, id), do: JS.remove_attribute(js, "open", to: "##{id}")
  defp choose(event, id), do: event |> JS.push() |> choose(id)

  attr :count, :integer, required: true, doc: "how many items are selected; 0 hides the bar"

  attr :on_clear, :any,
    default: "clear-selection",
    doc: "the event or JS command that empties the selection"

  slot :inner_block, required: true, doc: "the actions on the selected items"

  def bulk_actions(assigns) do
    ~H"""
    <div
      data-bulk-actions
      class={
        if @count > 0,
          do:
            "flex flex-wrap items-center justify-between gap-2 rounded-box border border-base-300 bg-base-200 px-4 py-2",
          else: "sr-only"
      }
    >
      <%!-- always in the page, so screen readers hear the count change --%>
      <p aria-live="polite" class="text-sm font-semibold">
        {if @count > 0,
          do: ngettext("%{count} item selecionado", "%{count} itens selecionados", @count)}
      </p>
      <div :if={@count > 0} class="flex flex-wrap gap-2">
        {render_slot(@inner_block)}
        <.button variant="ghost" size="sm" phx-click={@on_clear}>
          {gettext("Limpar seleção")}
        </.button>
      </div>
    </div>
    """
  end

  attr :label, :string, required: true, doc: "the name of the main button, for screen readers"
  attr :icon, :string, default: "lucide-plus"
  attr :class, :any, default: nil
  slot :action, required: true, doc: "the buttons that open, each with its own label"

  def fab(assigns) do
    ~H"""
    <div class={["fab", @class]}>
      <div tabindex="0" role="button" aria-label={@label} class="btn btn-circle btn-primary btn-lg">
        <.icon name={@icon} />
      </div>
      <div :for={action <- @action}>{render_slot(action)}</div>
    </div>
    """
  end

  # the default stays a literal in attr, which the reference of /design-system shows
  defp close_label("Fechar"), do: gettext("Fechar")
  defp close_label(label), do: label

  attr :id, :string, required: true
  attr :title, :string, required: true
  attr :close_label, :string, default: "Fechar"

  attr :variant, :string,
    default: "default",
    values: ~w(default danger),
    doc: "danger is for what removes or cancels something"

  attr :icon, :string,
    default: nil,
    doc: "a literal Lucide name; a danger modal without one shows the warning sign"

  attr :subject, :string,
    default: nil,
    doc: "the name of what a confirmation is about, set apart from the sentences around it"

  attr :inline, :boolean,
    default: false,
    doc: "drawn in the page, always visible: to show how it looks, it does not block anything"

  slot :inner_block, required: true
  slot :actions

  def modal(%{inline: true} = assigns) do
    ~H"""
    <div id={@id} role="group" aria-labelledby={"#{@id}-title"}>
      <div class={["mx-auto scale-100 opacity-100", modal_box_class(@variant)]}>
        <.modal_content
          id={@id}
          title={@title}
          subject={@subject}
          variant={@variant}
          icon={@icon}
        >
          <:close>
            <button type="button" class="btn btn-outline">{close_label(@close_label)}</button>
          </:close>
          <:actions>{render_slot(@actions)}</:actions>
          {render_slot(@inner_block)}
        </.modal_content>
      </div>
    </div>
    """
  end

  def modal(assigns) do
    ~H"""
    <dialog
      id={@id}
      class="modal modal-bottom sm:modal-middle"
      aria-labelledby={"#{@id}-title"}
      aria-describedby={@subject && "#{@id}-subject"}
      phx-hook=".Modal"
      phx-mounted={JS.ignore_attributes(["open"])}
    >
      <div class={modal_box_class(@variant)}>
        <.modal_content
          id={@id}
          title={@title}
          subject={@subject}
          variant={@variant}
          icon={@icon}
        >
          <:close>
            <form method="dialog" class="contents">
              <button class="btn btn-outline" data-close>{close_label(@close_label)}</button>
            </form>
          </:close>
          <:actions>{render_slot(@actions)}</:actions>
          {render_slot(@inner_block)}
        </.modal_content>
      </div>
    </dialog>
    <script :type={Phoenix.LiveView.ColocatedHook} name=".Modal">
      export default {
        mounted() {
          this.el.addEventListener("ui:show-modal", () => {
            this.el.showModal()
            // with no field to fill in, the focus goes to the button that closes: Enter must not
            // confirm what cannot be undone
            if (!this.el.querySelector("input:not([type=hidden]), select, textarea")) {
              this.el.querySelector("[data-close]").focus()
            }
          })
          this.el.addEventListener("ui:hide-modal", () => this.el.close())
          // sent by push_hide_modal/2 to every modal of the page
          this.handleEvent("ui:hide-modal", ({id}) => id === this.el.id && this.el.close())
        }
      }
    </script>
    """
  end

  defp modal_box_class("default"), do: "modal-box p-0 text-left text-base font-normal"

  defp modal_box_class("danger"),
    do: "modal-box border-t-4 border-error p-0 text-left text-base font-normal"

  attr :id, :string, required: true
  attr :title, :string, required: true
  attr :subject, :string, required: true
  attr :variant, :string, required: true
  attr :icon, :string, required: true
  slot :close, required: true
  slot :actions, required: true
  slot :inner_block, required: true

  # title, content and a footer set apart. On a phone the buttons take the whole width, with the
  # one that concludes on top; the one that closes comes first for the keyboard
  defp modal_content(assigns) do
    assigns =
      assign(assigns,
        sign: assigns.icon || (assigns.variant == "danger" && "lucide-triangle-alert")
      )

    ~H"""
    <div class="flex flex-col items-center gap-3 px-4 pt-5 text-center sm:flex-row sm:px-6 sm:text-left">
      <span
        :if={@sign}
        aria-hidden="true"
        class={[
          "grid size-12 shrink-0 place-items-center rounded-field",
          if(@variant == "danger",
            do: "bg-error text-error-content",
            else: "bg-neutral text-neutral-content"
          )
        ]}
      >
        <.icon name={@sign} class="size-6" />
      </span>
      <h2 id={"#{@id}-title"} class="font-display text-xl font-bold text-balance">{@title}</h2>
    </div>
    <div class="px-4 py-4 sm:px-6">
      <p
        :if={@subject}
        id={"#{@id}-subject"}
        class="mb-3 rounded-field border border-base-300 bg-base-200 px-3 py-2 text-center font-display text-lg font-bold text-balance text-primary sm:text-left"
      >
        {@subject}
      </p>
      {render_slot(@inner_block)}
    </div>
    <div class="modal-action mt-0 flex-col-reverse gap-2 border-t border-base-300 bg-base-200 px-4 py-3 sm:flex-row sm:justify-end sm:px-6">
      {render_slot(@close)}
      {render_slot(@actions)}
    </div>
    """
  end

  @doc """
  Opens a `modal/1`: `phx-click={show_modal("confirm")}`.
  """
  def show_modal(js \\ %JS{}, id), do: JS.dispatch(js, "ui:show-modal", to: "##{id}")

  def hide_modal(js \\ %JS{}, id), do: JS.dispatch(js, "ui:hide-modal", to: "##{id}")

  @doc """
  Closes a `modal/1` from the LiveView, such as after its form is saved:
  `{:noreply, push_hide_modal(socket, "edit-order")}`.
  """
  def push_hide_modal(socket, id),
    do: Phoenix.LiveView.push_event(socket, "ui:hide-modal", %{id: id})

  attr :label, :string, required: true
  attr :checked, :boolean, default: false
  attr :effect, :string, default: "rotate", values: ~w(rotate flip none)
  attr :rest, :global, include: ~w(name value)
  slot :on, required: true
  slot :off, required: true

  def swap(assigns) do
    effects = %{"rotate" => "swap-rotate", "flip" => "swap-flip", "none" => nil}
    assigns = assign(assigns, effect_class: effects[assigns.effect])

    ~H"""
    <label class={["swap btn btn-ghost btn-square", @effect_class]}>
      <input type="checkbox" checked={@checked} aria-label={@label} {@rest} />
      <span class="swap-on">{render_slot(@on)}</span>
      <span class="swap-off">{render_slot(@off)}</span>
    </label>
    """
  end

  attr :theme, :string, required: true, doc: "the name of a theme of design/tokens.json"
  attr :label, :string, required: true

  def theme_controller(assigns) do
    ~H"""
    <label class="flex min-h-6 cursor-pointer items-center gap-2 text-sm">
      <input type="checkbox" value={@theme} class="toggle theme-controller" />
      {@label}
    </label>
    """
  end
end
