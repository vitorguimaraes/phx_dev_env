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
  attr :flash, :map, required: true, doc: "shown inside: what is behind a modal dialog is inert"
  slot :title, required: true
  slot :inner_block, required: true

  defp dialog(assigns) do
    ~H"""
    <dialog
      id={@id}
      class="modal"
      aria-labelledby={"#{@id}-title"}
      phx-hook=".Dialog"
      phx-mounted={JS.ignore_attributes(["open"])}
      phx-remove={JS.dispatch("ds:remove") |> JS.pop_focus()}
    >
      <div class={["modal-box", @class]}>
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
        <div aria-live="polite">
          <p
            :for={{kind, message} <- @flash}
            class={["alert mt-3 text-sm", (kind == "error" && "alert-error") || "alert-info"]}
          >
            {message}
          </p>
        </div>
      </div>
      <button type="button" phx-click="close" class="modal-backdrop" tabindex="-1">Fechar</button>
    </dialog>
    <script :type={Phoenix.LiveView.ColocatedHook} name=".Dialog">
      export default {
        mounted() {
          // Esc closes it on its own: the server is then told to take it away
          this.el.addEventListener("close", () => {
            if (!this.removed) this.pushEvent("close", {})
          })
          // closed before the server takes it away: while it is modal, the button that opened
          // it is inert and cannot take the focus back
          this.el.addEventListener("ds:remove", () => {
            this.removed = true
            this.el.close()
          })
          this.el.showModal()
        }
      }
    </script>
    """
  end

  attr :theme, :map, required: true
  attr :flash, :map, required: true

  def remove_theme(assigns) do
    ~H"""
    <.dialog id="remove-dialog" class="max-w-md" flash={@flash}>
      <:title>Remover o tema {@theme.name}?</:title>
      <p class="text-sm">
        <span :if={@theme.default}>Outro tema passa a ser o padrão.</span>
        Dá para voltar com Desfazer.
      </p>
      <div class="mt-4 flex justify-end gap-2">
        <button type="button" phx-click="close" class="btn btn-ghost btn-sm" autofocus>
          Cancelar
        </button>
        <button
          type="button"
          id="confirm-remove"
          phx-click="remove-theme"
          class="btn btn-error btn-sm"
        >
          <.icon name="lucide-trash" /> Remover
        </button>
      </div>
    </.dialog>
    """
  end

  attr :flash, :map, required: true

  def help(assigns) do
    ~H"""
    <.dialog id="help-dialog" flash={@flash}>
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
      <h3 class="mb-2 mt-4 text-sm font-bold">Atalhos do teclado</h3>
      <dl class="grid grid-cols-[auto_1fr] items-center gap-x-4 gap-y-1.5 text-sm">
        <%= for {action, keys} <- [{"Salvar", ~w(Ctrl S)}, {"Desfazer", ~w(Ctrl Z)}, {"Refazer", ~w(Ctrl Shift Z)}, {"Fechar um painel ou diálogo", ~w(Esc)}] do %>
          <dt>{action}</dt>
          <dd class="flex gap-1">
            <kbd :for={key <- keys} translate="no" class="kbd kbd-sm">{key}</kbd>
          </dd>
        <% end %>
      </dl>
      <p class="mt-2 text-xs text-base-content/70">No macOS, use ⌘ no lugar de Ctrl.</p>
    </.dialog>
    """
  end

  attr :css, :string, required: true
  attr :flash, :map, required: true

  def css(assigns) do
    ~H"""
    <.dialog id="css-dialog" flash={@flash}>
      <:title>assets/css/theme.css</:title>
      <p class="mb-2 text-xs text-base-content/70">O CSS que o “Salvar” grava.</p>
      <button
        type="button"
        id="copy-theme"
        phx-hook=".CopyTheme"
        data-source="theme-css"
        class="btn btn-sm mb-2"
      >
        <.icon name="lucide-copy" /> Copiar CSS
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
        translate="no"
        spellcheck="false"
        class="textarea w-full overscroll-contain font-mono text-xs"
      >{@css}</textarea>
    </.dialog>
    """
  end

  attr :css, :string, required: true, doc: "what was pasted and not yet imported"
  attr :error, :string, default: nil
  attr :flash, :map, required: true

  def import_theme(assigns) do
    ~H"""
    <.dialog id="import-dialog" flash={@flash}>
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
          id="import-css"
          name="css"
          rows="12"
          required
          autofocus
          autocomplete="off"
          spellcheck="false"
          phx-debounce="300"
          aria-label="CSS do tema"
          aria-invalid={@error && "true"}
          aria-describedby={@error && "import-error"}
          placeholder={~s(@plugin "daisyui/theme" { name: "marca"; … })}
          class={["textarea w-full overscroll-contain font-mono text-xs", @error && "textarea-error"]}
        >{Phoenix.HTML.Form.normalize_value("textarea", @css)}</textarea>
        <p
          :if={@error}
          id="import-error"
          role="alert"
          phx-mounted={JS.focus(to: "#import-css")}
          class="mt-2 text-sm text-error"
        >
          {@error}
        </p>
        <div class="mt-3 flex justify-end gap-2">
          <button type="button" phx-click="close" class="btn btn-ghost btn-sm">Cancelar</button>
          <button type="submit" phx-disable-with="Importando…" class="btn btn-primary btn-sm">
            Importar tema
          </button>
        </div>
      </form>
    </.dialog>
    """
  end

  attr :color, :string, required: true
  attr :theme, :map, required: true
  attr :contrasts, :list, required: true
  attr :typed, :string, default: nil, doc: "a typed value that is not a color"
  attr :logo_colors, :list, default: [], doc: "the colors read from the logo"

  def picker(assigns) do
    {text, background} = pair(assigns.color)
    text_value = assigns.theme.vars["--color-" <> text]
    background_value = assigns.theme.vars["--color-" <> background]

    value = assigns.theme.vars["--color-" <> assigns.color]

    rows =
      Enum.map(Palette.columns(), &elem(&1, 1)) ++
        [[{"white", "oklch(100% 0 0)"}, {"black", "oklch(0% 0 0)"}]]

    colors = Enum.concat(rows)
    {tab_stop, _} = Enum.find(colors, hd(colors), &(elem(&1, 1) == value))

    assigns =
      assign(assigns,
        value: value,
        hex: Theme.hex(assigns.theme, assigns.color),
        rows: rows,
        tab_stop: tab_stop,
        text: text_value,
        background: background_value,
        ratio: ratio(text_value, background_value),
        against: if(text == assigns.color, do: background, else: text)
      )

    # the pair of the sample above is not listed again
    {required, optional} =
      assigns.contrasts
      |> checks(assigns.theme, assigns.color)
      |> Enum.reject(&(&1.pair_id == "#{text}-on-#{background}-100"))
      |> Enum.split_with(& &1.required)

    assigns =
      assign(assigns,
        required: required,
        optional: optional,
        as_text: Enum.find(assigns.contrasts, &(&1.text == assigns.color and Theme.as_text?(&1)))
      )

    ~H"""
    <%!-- not modal: it takes the place of the swatches, or covers the head of a narrow screen,
          never the preview --%>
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
      class="flex flex-col bg-base-100 lg:rounded-box lg:border lg:border-base-300 max-lg:fixed max-lg:inset-x-0 max-lg:top-0 max-lg:z-20 max-lg:overflow-y-auto max-lg:max-h-[60dvh] max-lg:border-b max-lg:border-base-300 max-lg:shadow-[0_12px_32px_-12px_rgb(0_0_0/0.25)]"
    >
      <div class="space-y-3 border-b border-base-300 p-4">
        <div class="flex items-center justify-between gap-2">
          <h2 id="color-dialog-title" class="text-base font-bold">
            {Editor.color_name(@color)}
            <code translate="no" class="text-xs font-normal text-base-content/70">{@color}</code>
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
              autocomplete="off"
              autocapitalize="off"
              spellcheck="false"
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
            class="rounded-field border border-base-300 px-3 py-2 font-bold forced-color-adjust-none"
            style={"background-color: #{@background}; color: #{@text}"}
          >
            Aa
          </span>
          <p id="picker-contrast" aria-live="polite" aria-atomic="true" class="text-xs">
            <span class="block font-bold">{grade(@ratio)}</span>
            {Editor.ratio_text(@ratio)} com {@against}
          </p>
        </div>

        <div id="picker-checks" class="space-y-2 text-xs">
          <ul :if={@required != []} class="space-y-2">
            <.check :for={check <- @required} check={check} />
          </ul>
          <details
            :if={@optional != []}
            id={"optional-checks-" <> @color}
            phx-mounted={JS.ignore_attributes(["open"])}
          >
            <summary class="cursor-pointer py-1 font-semibold">{optional_title(@as_text, @optional)}</summary>
            <div class="mt-1 space-y-2">
              <p class="text-base-content/70">
                Não é preciso corrigir: abaixo de 4,5:1, a combinação só não é usada.
              </p>
              <ul class="space-y-2">
                <.check :for={check <- @optional} check={check} />
              </ul>
              <.text_fix :if={@as_text && !@as_text.pass} theme={@theme} pair={@as_text} />
            </div>
          </details>
        </div>
      </div>

      <%!-- one row per hue, one column per shade: one stop for Tab, the arrows move inside --%>
      <div class="p-4">
        <div :if={@logo_colors != []} id="logo-swatches" class="mb-3">
          <h3 class="mb-1 text-xs font-semibold text-base-content/70">Cores do logo</h3>
          <div class="flex flex-wrap gap-1.5">
            <button
              :for={color <- @logo_colors}
              type="button"
              phx-click="swatch"
              phx-value-option={color}
              aria-label={"Cor do logo #{color}"}
              aria-pressed={to_string(color == @value)}
              title={color}
              class="size-7 cursor-pointer rounded-full border border-base-content/20 forced-color-adjust-none hover:scale-115 aria-pressed:outline-2 aria-pressed:outline-offset-1 aria-pressed:outline-base-content pointer-coarse:size-9"
              style={"background-color: #{color}"}
            ></button>
          </div>
        </div>
        <div
          id="color-grid"
          role="grid"
          aria-label="Cores do Tailwind"
          phx-hook=".ColorGrid"
          class="max-w-71 space-y-0.5 pointer-coarse:max-w-md"
        >
          <div :for={row <- @rows} role="row" class="grid grid-cols-11 gap-0.5">
            <div :for={{name, value} <- row} role="gridcell">
              <.dot name={name} value={value} current={@value} tab_stop={name == @tab_stop} />
            </div>
          </div>
        </div>
      </div>
      <script :type={Phoenix.LiveView.ColocatedHook} name=".ColorGrid">
        export default {
          mounted() {
            // Tab comes back to where the arrows left
            this.el.addEventListener("focusin", event => {
              this.el.querySelectorAll("button").forEach(dot => {
                dot.tabIndex = dot === event.target ? 0 : -1
              })
            })
            this.el.addEventListener("keydown", event => {
              const whole = event.ctrlKey || event.metaKey
              if (event.altKey || event.shiftKey || (whole && !["Home", "End"].includes(event.key))) {
                return
              }
              const rows = Array.from(this.el.querySelectorAll("[role=row]"), row =>
                Array.from(row.querySelectorAll("button"))
              )
              const y = rows.findIndex(row => row.includes(event.target))
              if (y < 0) return
              const x = rows[y].indexOf(event.target)
              const at = (row, column) => row?.[Math.min(column, row.length - 1)]
              const next = {
                ArrowLeft: () => rows[y][x - 1],
                ArrowRight: () => rows[y][x + 1],
                ArrowUp: () => at(rows[y - 1], x),
                ArrowDown: () => at(rows[y + 1], x),
                Home: () => rows[whole ? 0 : y][0],
                End: () => at(rows[whole ? rows.length - 1 : y], Infinity)
              }[event.key]?.()
              // at an edge the key keeps its meaning and scrolls
              if (!next) return
              event.preventDefault()
              next.focus()
            })
          }
        }
      </script>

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
  attr :tab_stop, :boolean, required: true

  defp dot(assigns) do
    ~H"""
    <button
      type="button"
      phx-click="swatch"
      phx-value-option={@value}
      aria-label={@name}
      aria-pressed={to_string(@value == @current)}
      title={"#{@name}: #{@value}"}
      tabindex={if @tab_stop, do: "0", else: "-1"}
      class={[
        "block aspect-square w-full cursor-pointer rounded-full border border-base-content/10 hover:scale-115",
        "forced-color-adjust-none forced-colors:border-[CanvasText]",
        "focus-visible:outline-2 focus-visible:outline-offset-1 focus-visible:outline-primary",
        "forced-colors:focus-visible:outline-[CanvasText]",
        @value == @current &&
          "outline-2 outline-offset-1 outline-base-content forced-colors:outline-[Highlight]"
      ]}
      style={"background-color: #{@value}"}
    ></button>
    """
  end

  attr :families, :list, required: true
  attr :applied, :any, required: true, doc: "the files that the application uses now"
  attr :flash, :map, required: true

  def files(assigns) do
    assigns =
      assign(assigns,
        faces: for(family <- assigns.families, face <- family.faces, do: {family.name, face})
      )

    ~H"""
    <.dialog id="files-dialog" class="max-w-4xl" flash={@flash}>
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
                autocomplete="off"
                spellcheck="false"
                phx-debounce="blur"
                aria-label={"Família de #{face.file}"}
                class="input input-sm w-full"
              />
            </label>
            <input
              id={"face-weight-#{face.file}"}
              name="weight"
              value={face.weight}
              autocomplete="off"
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
  attr :flash, :map, required: true

  def save(assigns) do
    ~H"""
    <.dialog id="save-dialog" flash={@flash}>
      <:title>Salvar o design system</:title>
      <p :if={@changes == []} class="text-sm">Nada muda: tudo já está salvo.</p>
      <div :if={@changes != []}>
        <p class="mb-2 text-sm">Arquivos que vão mudar ({length(@changes)}):</p>
        <ul
          id="save-files"
          class="max-h-64 space-y-1 overflow-y-auto overscroll-contain rounded-box bg-base-200 p-3 text-xs"
        >
          <li :for={change <- @changes} class="flex gap-2">
            <span class={[
              "w-16 shrink-0 font-semibold",
              change.action == :create && "text-success",
              change.action == :delete && "text-error"
            ]}>
              {action(change.action)}
            </span>
            <code translate="no" class="min-w-0 break-all">{change.path}</code>
          </li>
        </ul>
        <form id="save-form" phx-submit="confirm-save" phx-auto-recover="ignore" class="mt-4">
          <div :if={@failures != []} class="alert alert-warning mb-3 block text-sm">
            <p class="font-bold">Contraste abaixo de 4,5:1:</p>
            <ul class="my-2 list-disc pl-5">
              <li :for={{theme, pair} <- @failures}>
                {theme}: {Theme.describe(pair)}, {Editor.ratio_text(pair.ratio)}
              </li>
            </ul>
            <label class="flex min-h-6 items-center gap-2">
              <input
                type="checkbox"
                name="accept"
                value="true"
                required
                autofocus
                class="checkbox checkbox-sm"
              />
              Salvar assim mesmo (fica registrado em design/DECISOES.md)
            </label>
          </div>
          <p :if={@not_text != []} id="save-not-text" class="mb-3 flex gap-2 text-sm">
            <.icon name="lucide-info" class="mt-0.5 size-4 shrink-0" />
            <span>
              design/DESIGN.md vai mandar a IA não usar como texto:
              <strong translate="no">{Enum.join(@not_text, ", ")}</strong>
              (abaixo de 4,5:1 em algum tema).
            </span>
          </p>
          <div class="flex justify-end gap-2">
            <button type="button" phx-click="close" class="btn btn-ghost btn-sm">Cancelar</button>
            <button
              type="submit"
              id="confirm-save"
              autofocus={@failures == []}
              class="btn btn-primary btn-sm"
            >
              <span class="contents phx-submit-loading:hidden">
                <.icon name="lucide-save" /> Salvar {count(@changes, "arquivo")}
              </span>
              <span class="hidden phx-submit-loading:contents">Conferindo…</span>
            </button>
          </div>
        </form>
      </div>
    </.dialog>
    """
  end

  attr :output, :string, required: true
  attr :flash, :map, required: true

  def compile_error(assigns) do
    ~H"""
    <.dialog id="compile-dialog" flash={@flash}>
      <:title>O CSS não compilou</:title>
      <p class="mb-2 text-sm">Os arquivos anteriores foram restaurados. Nada mudou no app.</p>
      <pre
        translate="no"
        class="max-h-80 overflow-auto overscroll-contain rounded-box bg-base-200 p-3 text-xs"
      >{@output}</pre>
    </.dialog>
    """
  end

  defp count([_], noun), do: "1 #{noun}"
  defp count(list, noun), do: "#{length(list)} #{noun}s"

  defp action(:create), do: "criar"
  defp action(:change), do: "alterar"
  defp action(:delete), do: "apagar"

  attr :check, :map, required: true

  defp check(assigns) do
    ~H"""
    <li id={"check-" <> @check.id} class="flex items-center gap-2">
      <span
        aria-hidden="true"
        class="shrink-0 rounded-field border border-base-300 px-2 py-1 font-bold forced-color-adjust-none"
        style={@check.style}
      >
        Aa
      </span>
      <div class="min-w-0 flex-1">
        <p class="font-semibold">{@check.meaning}</p>
        <p class="text-base-content/70">{@check.title}</p>
      </div>
      <div class="shrink-0 text-right">
        <p class="tabular-nums">{Editor.ratio_text(@check.ratio)}</p>
        <p class={[
          @check.pass && "text-success",
          !@check.pass && @check.required && "font-bold text-error",
          !@check.pass && !@check.required && "text-base-content/70"
        ]}>
          {cond do
            @check.pass -> "Passa"
            @check.required -> "Não passa"
            true -> "Não usada"
          end}
        </p>
      </div>
    </li>
    """
  end

  attr :theme, :map, required: true
  attr :pair, :map, required: true

  # for who does want the color as text: the change that makes it readable
  defp text_fix(assigns) do
    assigns = assign(assigns, changes: Theme.suggestion(assigns.theme, assigns.pair))

    ~H"""
    <button
      :if={@changes}
      type="button"
      id={"suggest-" <> @pair.id}
      phx-click="suggest"
      phx-value-pair={@pair.id}
      title={"Muda " <> Enum.map_join(@changes, ", ", fn {color, value} -> "#{color} para #{value}" end)}
      class="btn btn-sm"
    >
      Ajustar a cor para usar como texto
    </button>
    """
  end

  # the line that stands for the uses that are only recommended
  defp optional_title(nil, checks) do
    case Enum.count(checks, &(!&1.pass)) do
      0 -> "Outros usos: todos passam"
      count -> "Outros usos: #{count} de #{length(checks)} não usados"
    end
  end

  defp optional_title(%{pass: true}, _checks), do: "Pode ser usada como texto"
  defp optional_title(_as_text, _checks), do: "Não é usada como texto"

  # every combination of text and background that a color takes part in, one by one
  defp checks(contrasts, theme, color) do
    for pair <- contrasts,
        check <- pair.checks,
        color in [pair.text, check.on] or (color == "base-100" and check.on == "tint") do
      opacity = if pair.opacity < 1, do: " a #{round(pair.opacity * 100)}%", else: ""

      under =
        if check.on == "tint", do: "o fundo suave de #{pair.text}", else: check.on

      %{
        id: "#{pair.id}-#{check.on}",
        pair_id: pair.id,
        title: "#{pair.text}#{opacity} sobre #{under}",
        meaning: meaning(pair, check.on),
        style: style(theme, pair, check.on),
        ratio: check.ratio,
        pass: check.ratio >= 4.5,
        required: pair.required
      }
    end
  end

  # where a combination shows on the screens
  defp meaning(_pair, "tint"), do: "No fundo suave da cor"
  defp meaning(%{opacity: opacity}, _on) when opacity < 1, do: "Texto secundário"
  defp meaning(_pair, "base-100"), do: "Na página e nos cartões"
  defp meaning(_pair, "base-200"), do: "Em áreas secundárias"
  defp meaning(_pair, "base-300"), do: "Sobre os divisores"
  defp meaning(_pair, _color), do: "Texto do botão"

  # the combination as it is painted, for its sample
  defp style(theme, pair, on) do
    text = theme.vars["--color-" <> pair.text]

    background =
      case on do
        "tint" ->
          "color-mix(in srgb, #{text} #{round(Theme.soft_tint() * 100)}%, " <>
            "#{theme.vars["--color-base-100"]})"

        _ ->
          theme.vars["--color-" <> on]
      end

    painted =
      if pair.opacity < 1,
        do: "color-mix(in srgb, #{text} #{round(pair.opacity * 100)}%, transparent)",
        else: text

    "background-color: #{background}; color: #{painted}"
  end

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
  defp grade(_), do: "Abaixo de 4,5:1"
end
