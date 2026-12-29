defmodule __APP_WEB_MODULE__.DesignSystem.Kit do
  @moduledoc """
  The pieces the design system page is made of: the heading of a section, the canvas where the
  design system being edited is applied and a value that can be copied.
  """
  use __APP_WEB_MODULE__, :html

  alias __APP_WEB_MODULE__.DesignSystem.CSS

  attr :title, :string, required: true
  attr :description, :string, required: true
  slot :actions

  def heading(assigns) do
    ~H"""
    <header class="mb-6 flex flex-wrap items-end justify-between gap-4">
      <div class="min-w-0">
        <h1 id="section-title" tabindex="-1" class="text-2xl font-bold text-balance">{@title}</h1>
        <p class="mt-1 max-w-2xl text-sm text-pretty text-base-content/70">{@description}</p>
      </div>
      <div :if={@actions != []} class="flex flex-wrap items-center gap-2">
        {render_slot(@actions)}
      </div>
    </header>
    """
  end

  @doc """
  An area painted with the theme being edited: its variables override the saved ones for
  everything inside, so nothing is compiled or reloaded.
  """
  attr :model, :map, required: true
  attr :theme, :map, required: true
  attr :zoom, :float, default: 1.0, doc: "the edited base size over the 16px of the page"
  attr :surface, :string, default: "bg-base-100"
  attr :class, :any, default: nil
  attr :rest, :global
  slot :inner_block, required: true

  def canvas(assigns) do
    ~H"""
    <div
      data-canvas
      data-theme={@theme.name}
      style={style(@model, @theme, @zoom)}
      class={[
        "transform-gpu rounded-box border border-base-300 font-sans text-base text-base-content",
        @surface,
        @class
      ]}
      {@rest}
    >
      {render_slot(@inner_block)}
    </div>
    """
  end

  # the size of the root cannot be set on an element: the canvas is zoomed by the same amount
  defp style(model, theme, zoom) do
    variables =
      for {name, value} <- CSS.variables(model, theme), name != "font-size" do
        "#{name}: #{value}"
      end

    # Tailwind reads the font of <code> and <kbd> from a variable that the root resolves with the
    # saved font: declared again here, it takes the edited one
    variables = variables ++ ["--default-mono-font-family: var(--font-mono)"]

    Enum.join(if(zoom == 1.0, do: variables, else: variables ++ ["zoom: #{zoom}"]), "; ")
  end

  @doc """
  A value shown in the monospaced font, copied to the clipboard on click.
  """
  attr :value, :string, required: true, doc: "what goes to the clipboard"
  attr :text, :string, default: nil, doc: "what is shown, when it is not the value"
  attr :class, :any, default: nil

  def copy(assigns) do
    ~H"""
    <button
      type="button"
      data-copy={@value}
      aria-label={"Copiar #{@value}"}
      title={"Copiar #{@value}"}
      class={[
        "inline-flex min-h-6 max-w-full cursor-pointer items-center gap-1 rounded-field",
        "border border-base-300 bg-base-100 px-1.5 font-mono text-xs text-base-content hover:bg-base-200",
        @class
      ]}
    >
      <span class="truncate" translate="no">{@text || @value}</span>
      <.icon name="lucide-copy" class="size-3 shrink-0 text-base-content/50" />
    </button>
    """
  end
end
