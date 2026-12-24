defmodule __APP_WEB_MODULE__.UI.Actions do
  @moduledoc """
  Actions: dropdown, floating action button, modal, swap and theme controller. The button is
  `CoreComponents.button/1`.
  """
  use Phoenix.Component

  import __APP_WEB_MODULE__.CoreComponents, only: [icon: 1]

  alias Phoenix.LiveView.JS

  attr :id, :string, required: true
  attr :label, :string, required: true
  attr :align, :string, default: "start", values: ~w(start center end)
  attr :direction, :string, default: "bottom", values: ~w(bottom top left right)
  attr :open, :boolean, default: false, doc: "shown open, and a click outside does not close it"

  slot :item, required: true, doc: "one menu entry, such as a link or a button" do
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
        <li :for={item <- @item} class={item[:class]}>{render_slot(item)}</li>
      </ul>
    </details>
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

  attr :id, :string, required: true
  attr :title, :string, required: true
  attr :close_label, :string, default: "Fechar"

  attr :inline, :boolean,
    default: false,
    doc: "drawn in the page, always visible: to show how it looks, it does not block anything"

  slot :inner_block, required: true
  slot :actions

  def modal(%{inline: true} = assigns) do
    ~H"""
    <div id={@id} role="group" aria-labelledby={"#{@id}-title"}>
      <div class="modal-box mx-auto scale-100 opacity-100">
        <h2 id={"#{@id}-title"} class="text-lg font-bold">{@title}</h2>
        <div class="py-3">{render_slot(@inner_block)}</div>
        <div class="modal-action">
          {render_slot(@actions)}
          <button type="button" class="btn">{@close_label}</button>
        </div>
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
      phx-hook=".Modal"
      phx-mounted={JS.ignore_attributes(["open"])}
    >
      <div class="modal-box">
        <h2 id={"#{@id}-title"} class="text-lg font-bold">{@title}</h2>
        <div class="py-3">{render_slot(@inner_block)}</div>
        <div class="modal-action">
          {render_slot(@actions)}
          <form method="dialog"><button class="btn">{@close_label}</button></form>
        </div>
      </div>
    </dialog>
    <script :type={Phoenix.LiveView.ColocatedHook} name=".Modal">
      export default {
        mounted() {
          this.el.addEventListener("ui:show-modal", () => this.el.showModal())
          this.el.addEventListener("ui:hide-modal", () => this.el.close())
        }
      }
    </script>
    """
  end

  @doc """
  Opens a `modal/1`: `phx-click={show_modal("confirm")}`.
  """
  def show_modal(js \\ %JS{}, id), do: JS.dispatch(js, "ui:show-modal", to: "##{id}")

  def hide_modal(js \\ %JS{}, id), do: JS.dispatch(js, "ui:hide-modal", to: "##{id}")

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
