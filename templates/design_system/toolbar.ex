defmodule __APP_WEB_MODULE__.DesignSystem.Toolbar do
  @moduledoc """
  The actions of the top bar of `/design-system` and the width of the example screens.
  """
  use __APP_WEB_MODULE__, :html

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
    <div class="flex items-center">
      <button
        type="button"
        id="undo"
        phx-click="undo"
        data-next="redo"
        disabled={@history.past == []}
        aria-label="Desfazer"
        aria-keyshortcuts="Control+Z Meta+Z"
        title="Desfazer (Ctrl+Z)"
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
        aria-keyshortcuts="Control+Shift+Z Meta+Shift+Z"
        title="Refazer (Ctrl+Shift+Z)"
        class="btn btn-ghost btn-sm btn-square"
      >
        <.icon name="lucide-redo-2" />
      </button>
      <span aria-hidden="true" class="mx-1.5 h-5 border-l border-base-300"></span>
      <button
        type="button"
        id="revert"
        phx-click="revert"
        title="Voltar ao que o app usa"
        class="btn btn-ghost btn-sm"
      >
        Restaurar
      </button>
    </div>
    """
  end

  attr :status, :atom, required: true

  def status(assigns) do
    {short, sentence} = Map.fetch!(@status, assigns.status)
    assigns = assign(assigns, short: short, sentence: sentence)

    ~H"""
    <div class="flex items-center gap-1 max-sm:mr-auto">
      <p
        id="status"
        aria-live="polite" aria-atomic="true"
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
      aria-keyshortcuts="Control+S Meta+S"
      title="Salvar (Ctrl+S)"
      class="btn btn-primary phx-click-loading:pointer-events-none pointer-coarse:h-11"
    >
      <span class="contents phx-click-loading:hidden"><.icon name="lucide-save" /> Salvar</span>
      <span class="hidden phx-click-loading:contents">Conferindo…</span>
    </button>
    """
  end

  attr :widths, :list, required: true
  attr :width, :string, required: true
  attr :compare, :boolean, required: true

  def preview_tools(assigns) do
    assigns =
      assign(assigns, widths: for(id <- assigns.widths, do: {id, Map.fetch!(@widths, id)}))

    ~H"""
    <div class="flex items-center gap-2 max-sm:w-full max-sm:justify-end">
      <div
        role="group"
        aria-label="Largura da prévia"
        class="flex gap-0.5 rounded-field bg-base-200 p-0.5 ring-1 ring-base-300"
      >
        <button
          :for={{value, {label, icon}} <- @widths}
          type="button"
          id={"width-#{value}"}
          phx-click="width"
          phx-value-width={value}
          aria-pressed={to_string(value == @width)}
          aria-label={label}
          title={label}
          class={[
            "btn btn-sm btn-square max-sm:size-9",
            (value == @width && "btn-neutral") || "btn-ghost hover:bg-base-300"
          ]}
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
        class={["btn btn-sm btn-square max-sm:size-9", (@compare && "btn-neutral") || "btn-ghost"]}
      >
        <.icon name="lucide-columns-2" />
      </button>
    </div>
    """
  end
end
