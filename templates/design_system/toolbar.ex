defmodule __APP_WEB_MODULE__.DesignSystem.Toolbar do
  @moduledoc """
  What frames the preview of `/design-system`: the actions of the top bar, the boards and widths,
  the rail of tools and the list of example screens.
  """
  use __APP_WEB_MODULE__, :html

  alias __APP_WEB_MODULE__.DesignSystem.Patterns

  # the short text of the top bar and the sentence read to who asks for it
  @status %{
    saved: {"Salvo", "Salvo. É o que o app usa."},
    changed: {"Não salvo", "Há alterações não salvas. O app continua com o que foi salvo antes."},
    never: {"Nunca salvo", "Ainda não salvo. O app usa o tema inicial até você salvar."}
  }

  @widths %{
    "fit" => {"Ajustar à tela", "lucide-maximize"},
    "320" => {"Celular, 320 px", "lucide-smartphone"},
    "768" => {"Tablet, 768 px", "lucide-tablet"},
    "1280" => {"Computador, 1280 px", "lucide-monitor"}
  }

  attr :history, :map, required: true

  def history(assigns) do
    ~H"""
    <div class="flex">
      <button
        type="button"
        id="undo"
        phx-click="undo"
        data-next="redo"
        disabled={@history.past == []}
        aria-label="Desfazer"
        title="Desfazer"
        class="btn btn-ghost btn-sm btn-square"
      >
        <.icon name="lucide-undo-2" />
      </button>
      <button
        type="button"
        id="redo"
        phx-click="redo"
        data-next="undo"
        disabled={@history.future == []}
        aria-label="Refazer"
        title="Refazer"
        class="btn btn-ghost btn-sm btn-square"
      >
        <.icon name="lucide-redo-2" />
      </button>
      <button
        type="button"
        id="revert"
        phx-click="revert"
        aria-label="Restaurar"
        title="Restaurar: voltar ao que o app usa"
        class="btn btn-ghost btn-sm btn-square"
      >
        <.icon name="lucide-rotate-ccw" />
      </button>
    </div>
    """
  end

  attr :status, :atom, required: true

  def status(assigns) do
    {short, sentence} = Map.fetch!(@status, assigns.status)
    assigns = assign(assigns, short: short, sentence: sentence)

    ~H"""
    <div class="flex items-center gap-1">
      <p
        id="status"
        role="status"
        title={@sentence}
        class="flex items-center gap-2 whitespace-nowrap text-sm"
      >
        <span
          aria-hidden="true"
          class={["size-2 rounded-full", (@status == :saved && "bg-success") || "bg-warning"]}
        ></span>
        <span aria-hidden="true">{@short}</span>
        <span class="sr-only">{@sentence}</span>
      </p>
      <button
        type="button"
        id="help"
        phx-click={JS.push_focus() |> JS.push("dialog", value: %{name: "help"})}
        aria-label="Como funciona o salvar?"
        title="Como funciona o salvar?"
        class="btn btn-ghost btn-sm btn-square"
      >
        <.icon name="lucide-circle-question-mark" />
      </button>
    </div>
    """
  end

  def save_button(assigns) do
    ~H"""
    <button
      type="button"
      id="save"
      phx-click={JS.push_focus() |> JS.push("save")}
      class="btn btn-primary phx-click-loading:pointer-events-none"
    >
      <span class="contents phx-click-loading:hidden"><.icon name="lucide-save" /> Salvar</span>
      <span class="hidden phx-click-loading:contents">Conferindo...</span>
    </button>
    """
  end

  attr :boards, :list, required: true
  attr :board, :string, required: true

  def board_tabs(assigns) do
    ~H"""
    <nav
      aria-label="Pranchas"
      class="flex max-w-full gap-1 overflow-x-auto rounded-full bg-base-200 p-1 ring-1 ring-base-300"
    >
      <button
        :for={{id, title} <- @boards}
        type="button"
        id={"board-#{id}"}
        phx-click="board"
        phx-value-board={id}
        aria-current={id == @board && "page"}
        class={[
          "min-h-7 cursor-pointer whitespace-nowrap rounded-full px-3 text-xs",
          id == @board && "bg-base-100 font-semibold shadow-sm",
          id != @board && "text-base-content/70 hover:text-base-content"
        ]}
      >
        {title}
      </button>
    </nav>
    """
  end

  attr :widths, :list, required: true
  attr :width, :string, required: true
  attr :compare, :boolean, required: true

  def preview_tools(assigns) do
    assigns =
      assign(assigns, widths: for(id <- assigns.widths, do: {id, Map.fetch!(@widths, id)}))

    ~H"""
    <div class="flex items-center gap-2">
      <div role="group" aria-label="Largura da prévia" class="flex">
        <button
          :for={{value, {label, icon}} <- @widths}
          type="button"
          id={"width-#{value}"}
          phx-click="width"
          phx-value-width={value}
          aria-pressed={to_string(value == @width)}
          aria-label={label}
          title={label}
          class={["btn btn-sm btn-square", (value == @width && "btn-neutral") || "btn-ghost"]}
        >
          <.icon name={icon} />
        </button>
      </div>
      <button
        type="button"
        id="compare"
        phx-click="compare"
        aria-pressed={to_string(@compare)}
        aria-label="Comparar claro e escuro"
        title="Comparar claro e escuro"
        class={["btn btn-sm btn-square", (@compare && "btn-neutral") || "btn-ghost"]}
      >
        <.icon name="lucide-columns-2" />
      </button>
    </div>
    """
  end

  attr :tools, :list, required: true
  attr :tool, :string, default: nil, doc: "the open tool, nil when the panel is collapsed"

  def tool_rail(assigns) do
    ~H"""
    <nav
      id="tools"
      aria-label="Ferramentas"
      class="flex shrink-0 gap-1 border-base-300 max-lg:border-b max-lg:p-2 lg:w-20 lg:flex-col lg:items-center lg:overflow-y-auto lg:border-r lg:py-3"
    >
      <button
        :for={{id, label, icon} <- @tools}
        type="button"
        id={"tool-#{id}"}
        phx-click="tool"
        phx-value-name={id}
        aria-pressed={to_string(id == @tool)}
        class={[
          "flex cursor-pointer flex-col items-center gap-1 rounded-lg py-2 text-xs max-lg:flex-1 lg:w-16 lg:shrink-0",
          id == @tool && "bg-neutral font-semibold text-neutral-content",
          id != @tool && "text-base-content/70 hover:bg-base-200"
        ]}
      >
        <.icon name={icon} class="size-5" /> {label}
      </button>
      <button
        type="button"
        id="show-css"
        phx-click={JS.push_focus() |> JS.push("dialog", value: %{name: "css"})}
        class="flex cursor-pointer flex-col items-center gap-1 rounded-lg py-2 text-xs text-base-content/70 hover:bg-base-200 max-lg:flex-1 lg:mt-auto lg:w-16 lg:shrink-0"
      >
        <.icon name="lucide-braces" class="size-5" /> CSS
      </button>
    </nav>
    """
  end

  attr :screen, :string, required: true
  attr :class, :string, default: nil

  @doc """
  Every example screen in sight, one click each.
  """
  def screen_list(assigns) do
    titles = Map.new(Patterns.all(), &{&1.id, &1.title})
    assigns = assign(assigns, groups: Patterns.groups(), titles: titles)

    ~H"""
    <nav
      id="screens"
      aria-label="Telas de exemplo"
      class={[
        "shrink-0 border-base-300 p-3 max-lg:flex max-lg:flex-wrap max-lg:gap-x-4 max-lg:gap-y-2 max-lg:border-b lg:w-52 lg:space-y-4 lg:overflow-y-auto lg:border-l",
        @class
      ]}
    >
      <div :for={{group, ids} <- @groups}>
        <h2 class="mb-1 px-2 text-xs font-semibold text-base-content/70">{group}</h2>
        <ul class="max-lg:flex max-lg:flex-wrap max-lg:gap-1">
          <li :for={id <- ids}>
            <button
              type="button"
              id={"screen-#{id}"}
              phx-click="screen"
              phx-value-screen={id}
              aria-current={id == @screen && "page"}
              class={[
                "min-h-8 w-full cursor-pointer rounded-lg px-2 py-1.5 text-left text-sm",
                id == @screen && "bg-neutral font-semibold text-neutral-content",
                id != @screen && "hover:bg-base-200"
              ]}
            >
              {@titles[id]}
            </button>
          </li>
        </ul>
      </div>
    </nav>
    """
  end
end
