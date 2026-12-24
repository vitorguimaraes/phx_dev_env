defmodule __APP_WEB_MODULE__.DesignSystem.Dialogs do
  @moduledoc """
  The dialogs of `/design-system`: how saving works, the CSS, the import of a daisyUI theme,
  the color picker, the font files and the confirmation of what "Salvar" writes.
  """
  use __APP_WEB_MODULE__, :html

  alias __APP_WEB_MODULE__.DesignSystem.Color
  alias __APP_WEB_MODULE__.DesignSystem.Editor
  alias __APP_WEB_MODULE__.DesignSystem.Palette
  alias __APP_WEB_MODULE__.DesignSystem.Theme

  attr :id, :string, required: true
  attr :class, :string, default: "max-w-2xl"
  slot :title, required: true
  slot :inner_block, required: true

  defp dialog(assigns) do
    ~H"""
    <div
      class="modal modal-open"
      role="dialog"
      aria-modal="true"
      aria-labelledby={"#{@id}-title"}
      phx-window-keydown="close"
      phx-key="Escape"
      phx-remove={JS.pop_focus()}
    >
      <.focus_wrap id={@id} class={["modal-box", @class]} phx-mounted={JS.focus_first(to: "##{@id}")}>
        <div class="mb-4 flex items-start justify-between gap-4">
          <h2 id={"#{@id}-title"} class="text-lg font-bold">{render_slot(@title)}</h2>
          <button
            type="button"
            id={"#{@id}-close"}
            phx-click="close"
            aria-label="Fechar"
            class="btn btn-ghost btn-sm btn-square"
          >
            <.icon name="lucide-x" />
          </button>
        </div>
        {render_slot(@inner_block)}
      </.focus_wrap>
      <button type="button" phx-click="close" class="modal-backdrop" tabindex="-1">Fechar</button>
    </div>
    """
  end

  def help(assigns) do
    ~H"""
    <.dialog id="help-dialog">
      <:title>Como salvar o design system</:title>
      <ol class="space-y-3 text-sm">
        <li class="rounded-box border border-base-300 p-3">
          <p class="font-bold">1. Ajuste nesta página</p>
          <p>
            A prévia muda na hora e o app continua como está. <b>Desfazer</b>
            e <b>Refazer</b>
            andam pelas mudanças; <b>Restaurar</b> volta ao que está salvo.
          </p>
        </li>
        <li class="rounded-box border border-base-300 p-3">
          <p class="font-bold">2. Clique em Salvar</p>
          <p>
            A lista dos arquivos aparece antes. Ao confirmar, o app passa a usar o design system, e a
            IA que desenvolve o projeto passa a segui-lo (<code>design/</code>
            e a seção “Interface” do <code>AGENTS.md</code>).
          </p>
        </li>
        <li class="rounded-box border border-base-300 p-3">
          <p class="font-bold">3. Confira e faça o commit</p>
          <p>
            Não há rascunho: o que foi salvo vale. O <code>git status</code>
            lista os arquivos, o <code>git diff</code>
            mostra o que mudou, e o commit é seu.
          </p>
        </li>
      </ol>
    </.dialog>
    """
  end

  attr :css, :string, required: true

  def css(assigns) do
    ~H"""
    <.dialog id="css-dialog">
      <:title>assets/css/theme.css</:title>
      <p class="mb-2 text-xs text-base-content/70">O CSS que o “Salvar” grava.</p>
      <button
        type="button"
        id="copy-theme"
        phx-hook=".CopyTheme"
        data-source="theme-css"
        class="btn btn-sm mb-2"
      >
        <.icon name="lucide-copy" /> Copiar
      </button>
      <script :type={Phoenix.LiveView.ColocatedHook} name=".CopyTheme">
        export default {
          mounted() {
            this.el.addEventListener("click", () => {
              const css = document.getElementById(this.el.dataset.source).value
              navigator.clipboard.writeText(css).then(
                () => this.pushEvent("copied", {ok: true}),
                () => this.pushEvent("copied", {ok: false})
              )
            })
          }
        }
      </script>
      <textarea
        id="theme-css"
        readonly
        rows="18"
        aria-label="Conteúdo do theme.css"
        class="textarea w-full font-mono text-xs"
      >{@css}</textarea>
    </.dialog>
    """
  end

  attr :css, :string, required: true, doc: "what was pasted and not yet imported"
  attr :error, :string, default: nil

  def import_theme(assigns) do
    ~H"""
    <.dialog id="import-dialog">
      <:title>Importar um tema do daisyUI</:title>
      <p class="mb-2 text-sm">
        Cole o CSS do <a
          href="https://daisyui.com/theme-generator/"
          target="_blank"
          rel="noreferrer"
          class="link"
        >gerador do daisyUI</a>. Um tema com o mesmo nome é substituído.
      </p>
      <form id="import-form" phx-change="import-draft" phx-submit="import">
        <textarea
          name="css"
          rows="12"
          required
          phx-debounce="300"
          aria-label="CSS do tema"
          placeholder={~s(@plugin "daisyui/theme" { name: "marca"; ... })}
          class="textarea w-full font-mono text-xs"
        >{Phoenix.HTML.Form.normalize_value("textarea", @css)}</textarea>
        <p :if={@error} role="alert" class="mt-2 text-sm text-error">{@error}</p>
        <button type="submit" class="btn btn-primary btn-sm mt-2">Importar</button>
      </form>
    </.dialog>
    """
  end

  attr :color, :string, required: true
  attr :theme, :map, required: true
  attr :typed, :string, default: nil, doc: "a typed value that is not a color"

  def picker(assigns) do
    {text, background} = pair(assigns.color)
    text_value = assigns.theme.vars["--color-" <> text]
    background_value = assigns.theme.vars["--color-" <> background]

    assigns =
      assign(assigns,
        value: assigns.theme.vars["--color-" <> assigns.color],
        hex: Theme.hex(assigns.theme, assigns.color),
        columns: Palette.columns(),
        text: text_value,
        background: background_value,
        ratio: ratio(text_value, background_value),
        against: if(text == assigns.color, do: background, else: text)
      )

    ~H"""
    <%!-- not modal: it covers the controls, or the foot of a narrow screen, never the preview --%>
    <div
      id="color-dialog"
      role="dialog"
      aria-modal="false"
      aria-labelledby="color-dialog-title"
      phx-window-keydown="close"
      phx-key="Escape"
      phx-mounted={JS.focus_first(to: "#color-dialog")}
      phx-hook=".ReturnFocus"
      data-return={"swatch-" <> @color}
      class="absolute inset-0 z-20 flex flex-col overflow-y-auto bg-base-100 max-lg:fixed max-lg:top-auto max-lg:max-h-[60dvh] max-lg:border-t max-lg:border-base-300 max-lg:shadow-[0_-12px_32px_-12px_rgb(0_0_0/0.25)]"
    >
      <div class="space-y-3 border-b border-base-300 p-4">
        <div class="flex items-center justify-between gap-2">
          <h2 id="color-dialog-title" class="text-base font-bold">
            {Editor.color_name(@color)}
            <code class="text-xs font-normal text-base-content/70">{@color}</code>
          </h2>
          <button
            type="button"
            phx-click="close"
            aria-label="Fechar"
            class="btn btn-ghost btn-sm btn-square"
          >
            <.icon name="lucide-x" />
          </button>
        </div>

        <form id="color-form" phx-change="color" phx-submit="color" class="flex items-end gap-3">
          <label class="flex flex-col gap-1">
            <span class="text-xs text-base-content/70">Seletor</span>
            <input
              type="color"
              name="picker"
              value={@hex}
              class="h-10 w-16 cursor-pointer rounded-field border border-base-300 bg-base-100 p-1"
            />
          </label>
          <label class="flex min-w-0 flex-1 flex-col gap-1">
            <span class="text-xs text-base-content/70">Valor (OKLCH ou hex)</span>
            <input
              name="value"
              value={@typed || @value}
              phx-debounce="blur"
              aria-invalid={@typed && "true"}
              aria-describedby={@typed && "color-error"}
              class={["input w-full font-mono text-xs", @typed && "input-error"]}
            />
          </label>
        </form>
        <p :if={@typed} id="color-error" role="alert" class="text-xs text-error">
          Cor não reconhecida: use oklch(L% C H) ou #rrggbb.
        </p>

        <div class="flex items-center gap-2">
          <span
            aria-hidden="true"
            class="rounded-field border border-base-300 px-3 py-2 font-bold"
            style={"background-color: #{@background}; color: #{@text}"}
          >
            Aa
          </span>
          <p id="picker-contrast" role="status" class="text-xs">
            <span class="block font-bold">{grade(@ratio)}</span>
            {Theme.format_ratio(@ratio)}:1 com {@against}
          </p>
        </div>
      </div>

      <%!-- one row per hue, one column per shade --%>
      <div class="min-h-40 flex-1 overflow-y-auto p-4 [scrollbar-width:thin]">
        <div class="grid max-w-71 grid-cols-11 gap-0.5">
          <.dot
            :for={{name, value} <- Enum.flat_map(@columns, &elem(&1, 1))}
            name={name}
            value={value}
            current={@value}
          />
          <.dot name="white" value="oklch(100% 0 0)" current={@value} />
          <.dot name="black" value="oklch(0% 0 0)" current={@value} />
        </div>
      </div>

      <script :type={Phoenix.LiveView.ColocatedHook} name=".ReturnFocus">
        // a panel that closes hands the focus back to the swatch that opened it, unless the
        // focus has already gone somewhere else
        export default {
          destroyed() {
            const target = this.el.dataset.return
            requestAnimationFrame(() => {
              if (document.activeElement === document.body) document.getElementById(target)?.focus()
            })
          }
        }
      </script>
    </div>
    """
  end

  attr :name, :string, required: true
  attr :value, :string, required: true
  attr :current, :string, required: true

  defp dot(assigns) do
    ~H"""
    <button
      type="button"
      phx-click="swatch"
      phx-value-option={@value}
      aria-label={@name}
      aria-pressed={to_string(@value == @current)}
      title={"#{@name}: #{@value}"}
      class={[
        "aspect-square w-full cursor-pointer rounded-full border border-base-content/10",
        "focus-visible:outline-2 focus-visible:outline-offset-1 focus-visible:outline-primary",
        @value == @current && "outline-2 outline-offset-1 outline-base-content"
      ]}
      style={"background-color: #{@value}"}
    ></button>
    """
  end

  attr :families, :list, required: true
  attr :applied, :any, required: true, doc: "the files that the application uses now"

  def files(assigns) do
    assigns =
      assign(assigns,
        faces: for(family <- assigns.families, face <- family.faces, do: {family.name, face})
      )

    ~H"""
    <.dialog id="files-dialog" class="max-w-4xl">
      <:title>Arquivos de fonte</:title>
      <p class="mb-3 text-sm">
        Família, peso e estilo vêm do nome do arquivo: corrija o que estiver errado. O peso de uma
        fonte variável é um intervalo, como <code>100 900</code>. Só as famílias em uso são gravadas.
      </p>
      <p :if={@faces == []} class="text-sm text-base-content/70">Nenhum arquivo ainda.</p>
      <ul class="space-y-2">
        <li :for={{{family, face}, index} <- Enum.with_index(@faces)} class="flex items-end gap-2">
          <form
            id={"face-#{index}"}
            phx-change="face"
            phx-submit="face"
            class="flex min-w-0 flex-1 flex-wrap items-end gap-2"
          >
            <input type="hidden" name="file" value={face.file} />
            <label class="flex min-w-40 flex-1 flex-col">
              <span class="break-all font-mono text-xs text-base-content/70">
                {face.file}
                <span :if={face.file in @applied} class="font-sans">· em uso no app</span>
              </span>
              <input
                id={"face-family-#{face.file}"}
                name="family"
                value={family}
                phx-debounce="blur"
                aria-label={"Família de #{face.file}"}
                class="input input-sm w-full"
              />
            </label>
            <input
              id={"face-weight-#{face.file}"}
              name="weight"
              value={face.weight}
              phx-debounce="blur"
              aria-label={"Peso de #{face.file}"}
              pattern="[1-9]\d{0,2}( [1-9]\d{0,2})?"
              title="Um peso (400) ou um intervalo (100 900)"
              class="input input-sm validator w-24"
            />
            <select
              id={"face-style-#{face.file}"}
              name="style"
              aria-label={"Estilo de #{face.file}"}
              class="select select-sm w-28"
            >
              {Phoenix.HTML.Form.options_for_select(~w(normal italic), face.style)}
            </select>
          </form>
          <button
            type="button"
            phx-click="delete-face"
            phx-value-file={face.file}
            data-next="files-dialog-close"
            disabled={face.file in @applied}
            title={
              if face.file in @applied,
                do: "Em uso no app: salve sem essa fonte antes",
                else: "Tirar da lista"
            }
            aria-label={"Remover #{face.file}"}
            class="btn btn-sm btn-square"
          >
            <.icon name="lucide-trash" />
          </button>
        </li>
      </ul>
    </.dialog>
    """
  end

  attr :changes, :list, required: true
  attr :failures, :list, required: true
  attr :not_text, :list, required: true, doc: "the colors the AI is told not to use as text"

  def save(assigns) do
    ~H"""
    <.dialog id="save-dialog">
      <:title>Salvar o design system</:title>
      <p :if={@changes == []} class="text-sm">Nada muda: tudo já está salvo.</p>
      <div :if={@changes != []}>
        <p class="mb-2 text-sm">Arquivos que vão mudar ({length(@changes)}):</p>
        <ul id="save-files" class="max-h-64 overflow-y-auto rounded-box bg-base-200 p-3 text-xs">
          <li :for={change <- @changes} class="flex gap-2">
            <span class="w-16 shrink-0 font-semibold">{action(change.action)}</span>
            <code class="break-all">{change.path}</code>
          </li>
        </ul>
        <form id="save-form" phx-submit="confirm-save" phx-auto-recover="ignore" class="mt-4">
          <div :if={@failures != []} class="alert alert-warning mb-3 block text-sm">
            <p class="font-bold">Contraste abaixo de 4.5:1:</p>
            <ul class="my-2 list-disc pl-5">
              <li :for={{theme, pair} <- @failures}>
                {theme}: {Theme.describe(pair)}, {Theme.format_ratio(pair.ratio)}:1
              </li>
            </ul>
            <label class="flex min-h-6 items-center gap-2">
              <input type="checkbox" name="accept" value="true" required class="checkbox checkbox-sm" />
              Salvar assim mesmo (fica registrado em design/DECISOES.md)
            </label>
          </div>
          <p :if={@not_text != []} id="save-not-text" class="mb-3 flex gap-2 text-sm">
            <.icon name="lucide-info" class="mt-0.5 size-4 shrink-0" />
            <span>
              design/DESIGN.md vai mandar a IA não usar como texto:
              <strong>{Enum.join(@not_text, ", ")}</strong> (abaixo de 4.5:1 em algum tema).
            </span>
          </p>
          <button
            type="submit"
            id="confirm-save"
            phx-disable-with="Conferindo..."
            class="btn btn-primary btn-sm"
          >
            <.icon name="lucide-save" /> Salvar
          </button>
          <button type="button" phx-click="close" class="btn btn-ghost btn-sm">Cancelar</button>
        </form>
      </div>
    </.dialog>
    """
  end

  attr :output, :string, required: true

  def compile_error(assigns) do
    ~H"""
    <.dialog id="compile-dialog">
      <:title>O CSS não compilou</:title>
      <p class="mb-2 text-sm">Os arquivos anteriores foram restaurados. Nada mudou no app.</p>
      <pre class="max-h-80 overflow-auto rounded-box bg-base-200 p-3 text-xs">{@output}</pre>
    </.dialog>
    """
  end

  defp action(:create), do: "criar"
  defp action(:change), do: "alterar"
  defp action(:delete), do: "apagar"

  # the text and background colors that are read together with a color
  defp pair("base-content"), do: {"base-content", "base-100"}
  defp pair("base-" <> _ = color), do: {"base-content", color}

  defp pair(color) do
    case String.split(color, "-") do
      [name, "content"] -> {color, name}
      [name] -> {name <> "-content", name}
    end
  end

  defp ratio(text, background) do
    {:ok, text} = Color.parse(text)
    {:ok, background} = Color.parse(background)
    Color.contrast(text, background)
  end

  defp grade(ratio) when ratio >= 7, do: "AAA"
  defp grade(ratio) when ratio >= 4.5, do: "AA"
  defp grade(_), do: "Abaixo de 4.5:1"
end
