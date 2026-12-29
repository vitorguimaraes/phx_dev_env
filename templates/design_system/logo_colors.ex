defmodule __APP_WEB_MODULE__.DesignSystem.LogoColors do
  @moduledoc """
  The alternatives built from the logo, in the Cores section of `/design-system`. The browser
  draws the logo on a canvas, which reads every format the upload accepts, and sends the colors
  it counted; `DesignSystem.LogoPalette` turns them into alternatives.
  """
  use __APP_WEB_MODULE__, :html

  alias __APP_WEB_MODULE__.DesignSystem.Editor
  alias __APP_WEB_MODULE__.DesignSystem.LogoPalette
  alias __APP_WEB_MODULE__.DesignSystem.Theme

  attr :logo, :string, default: nil, doc: "the URL of the logo"
  attr :colors, :list, default: nil, doc: "the colors of the logo, nil until they are read"
  attr :theme, :map, required: true
  attr :themes, :integer, required: true, doc: "how many themes there are"
  attr :text, :string, required: true, doc: "how the text over the colors is chosen"
  attr :all_themes, :boolean, required: true

  def panel(assigns) do
    colors = assigns.colors || []
    logo_text? = logo_text?(assigns.theme, colors)
    text = if assigns.text == "logo" and not logo_text?, do: "tint", else: assigns.text

    assigns =
      assign(assigns,
        options: LogoPalette.options(assigns.theme, colors, text),
        styles:
          Enum.filter(LogoPalette.text_styles(), fn {id, _} -> id != "logo" or logo_text? end),
        chosen: text
      )

    ~H"""
    <section
      id="logo-palettes"
      aria-labelledby="logo-palettes-title"
      class="mb-4 scroll-mt-4 rounded-box border border-base-300 p-3"
    >
      <h2 id="logo-palettes-title" class="text-sm font-semibold">Cores a partir do logo</h2>

      <p :if={!@logo} class="mt-1 text-xs text-base-content/70">
        <.link patch={~p"/design-system?section=logo"} class="link">Envie um logo</.link>
        para ver opções de cores tiradas dele.
      </p>

      <div :if={@logo} id="logo-reader" phx-hook=".ReadColors" data-src={@logo}></div>

      <p :if={@logo && is_nil(@colors)} aria-live="polite" class="mt-1 text-xs text-base-content/70">
        Lendo as cores do logo…
      </p>
      <p :if={@logo && @colors == []} aria-live="polite" class="mt-1 text-xs">
        Não foi possível ler cores deste arquivo. Escolha as cores abaixo.
      </p>

      <div :if={@logo && @options != []}>
        <p class="mt-1 flex flex-wrap items-center gap-1.5 text-xs text-base-content/70">
          No logo:
          <span
            :for={color <- @colors}
            class="flex items-center gap-1 font-mono uppercase"
            translate="no"
          >
            <span
              aria-hidden="true"
              class="size-4 rounded-selector border border-base-content/20 forced-color-adjust-none"
              style={"background-color: #{color}"}
            ></span>
            {color}
          </span>
        </p>
        <p :if={!LogoPalette.chromatic?(@colors)} class="mt-1 text-xs text-base-content/70">
          O logo não tem cor além de branco, cinza e preto: as opções usam os tons dele.
        </p>

        <div class="mt-3 flex flex-wrap items-center justify-between gap-x-4 gap-y-2">
          <form id="logo-options" phx-change="logo-options" class="contents">
            <fieldset class="flex flex-wrap items-center gap-x-3 gap-y-1">
              <legend class="float-left mr-3 text-xs font-semibold">Texto sobre os botões</legend>
              <label
                :for={{id, label} <- @styles}
                class="flex min-h-8 cursor-pointer items-center gap-1.5 text-xs pointer-coarse:min-h-11"
              >
                <input
                  type="radio"
                  name="text"
                  value={id}
                  checked={id == @chosen}
                  class="radio radio-xs"
                />
                {label}
              </label>
            </fieldset>
            <label
              :if={@themes > 1}
              class="flex min-h-8 cursor-pointer items-center gap-1.5 text-xs pointer-coarse:min-h-11"
            >
              <input type="hidden" name="all_themes" value="false" />
              <input
                type="checkbox"
                name="all_themes"
                value="true"
                checked={@all_themes}
                class="checkbox checkbox-xs"
              /> Aplicar a todos os temas
            </label>
          </form>
        </div>

        <ul class="mt-2 grid gap-2 sm:grid-cols-2 xl:grid-cols-3">
          <li :for={option <- @options} class="flex min-w-0 flex-col">
            <.option option={option} theme={LogoPalette.apply_option(@theme, option)} />
          </li>
        </ul>
      </div>

      <script :type={Phoenix.LiveView.ColocatedHook} name=".ReadColors">
        // counts the colors of the logo on a small canvas: the server decides what they mean
        export default {
          mounted() { this.read() },
          updated() { if (this.el.dataset.src !== this.src) this.read() },
          read() {
            const src = this.src = this.el.dataset.src
            const send = samples => {
              if (this.el.isConnected && this.src === src) this.pushEvent("logo-colors", {src, samples})
            }
            const image = new Image()
            image.onerror = () => send([])
            image.onload = () => {
              try {
                send(this.count(image))
              } catch {
                send([])
              }
            }
            image.src = src
          },
          count(image) {
            const width = image.naturalWidth || 300
            const height = image.naturalHeight || 150
            const scale = 160 / Math.max(width, height)
            const canvas = document.createElement("canvas")
            canvas.width = Math.max(1, Math.round(width * scale))
            canvas.height = Math.max(1, Math.round(height * scale))
            const context = canvas.getContext("2d", {willReadFrequently: true})
            // keeps the colors of the file instead of mixing neighbors
            context.imageSmoothingEnabled = false
            context.drawImage(image, 0, 0, canvas.width, canvas.height)
            const {data} = context.getImageData(0, 0, canvas.width, canvas.height)

            const exact = new Map()
            for (let i = 0; i < data.length; i += 4) {
              if (data[i + 3] < 200) continue
              const rgb = (data[i] << 16) | (data[i + 1] << 8) | data[i + 2]
              exact.set(rgb, (exact.get(rgb) || 0) + 1)
            }
            // close colors count together, under the most frequent one
            const near = new Map()
            for (const [rgb, count] of exact) {
              const key = rgb & 0xf0f0f0
              const group = near.get(key) || {rgb, best: 0, count: 0}
              group.count += count
              if (count > group.best) Object.assign(group, {rgb, best: count})
              near.set(key, group)
            }
            return Array.from(near.values())
              .sort((a, b) => b.count - a.count)
              .slice(0, 64)
              .map(({rgb, count}) => ["#" + rgb.toString(16).padStart(6, "0"), count])
          },
        }
      </script>
    </section>
    """
  end

  attr :option, :map, required: true
  attr :theme, :map, required: true, doc: "the selected theme with the colors of the option"

  # one alternative, painted as it would be, with what is hard to read in it
  defp option(assigns) do
    contrasts = Theme.contrasts(assigns.theme)

    assigns =
      assign(assigns,
        buttons:
          for color <- LogoPalette.brand() do
            %{
              color: color,
              name: Editor.color_name(color),
              ratio: ratio(contrasts, color <> "-content", color)
            }
          end,
        not_text:
          for color <- ~w(primary secondary accent),
              ratio(contrasts, color, "base-100") < 4.5 do
            String.downcase(Editor.color_name(color))
          end
      )

    ~H"""
    <div
      class="flex flex-1 flex-col gap-2 rounded-box border border-base-content/15 p-2 forced-color-adjust-none"
      style={"background-color: #{@theme.vars["--color-base-100"]}; color: #{@theme.vars["--color-base-content"]}"}
    >
      <div class="flex items-center justify-between gap-2">
        <h3 class="text-xs font-semibold">{@option.name}</h3>
        <button
          type="button"
          id={"logo-palette-#{@option.id}"}
          phx-click="logo-palette"
          phx-value-id={@option.id}
          aria-label={"Aplicar #{@option.name}"}
          aria-describedby={"logo-palette-#{@option.id}-about"}
          class="btn btn-xs shrink-0 pointer-coarse:h-11"
          style={"background-color: #{@theme.vars["--color-base-100"]}; color: #{@theme.vars["--color-base-content"]}; border-color: #{@theme.vars["--color-base-content"]}"}
        >
          Aplicar
        </button>
      </div>
      <div class="grid grid-cols-2 gap-1">
        <span
          :for={button <- @buttons}
          class="truncate rounded-field px-2 py-1 text-center text-xs font-semibold"
          style={"background-color: #{@theme.vars["--color-" <> button.color]}; color: #{@theme.vars["--color-" <> button.color <> "-content"]}"}
          title={"Texto sobre o botão: #{Editor.ratio_text(button.ratio)}"}
        >
          {button.name}
        </span>
      </div>
      <p id={"logo-palette-#{@option.id}-about"} class="text-xs">
        {@option.description}.
        <span :if={@not_text != []}>Não serve como texto: {Enum.join(@not_text, ", ")}.</span>
        <strong :if={Enum.any?(@buttons, &(&1.ratio < 4.5))}>
          Há texto de botão abaixo de 4,5:1.
        </strong>
      </p>
    </div>
    """
  end

  defp logo_text?(_theme, []), do: false
  defp logo_text?(theme, colors), do: LogoPalette.logo_text?(theme, colors)

  defp ratio(contrasts, text, background),
    do: Enum.find(contrasts, &(&1.text == text and &1.background == background)).ratio
end
