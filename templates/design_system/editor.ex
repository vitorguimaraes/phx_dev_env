defmodule __APP_WEB_MODULE__.DesignSystem.Editor do
  @moduledoc """
  The controls of `/design-system`, laid out like the daisyUI theme generator: the list of
  themes and, next to it, the colors, shapes, fonts, typography and logo.
  """
  use __APP_WEB_MODULE__, :html

  alias __APP_WEB_MODULE__.DesignSystem.Color
  alias __APP_WEB_MODULE__.DesignSystem.Fonts
  alias __APP_WEB_MODULE__.DesignSystem.Theme
  alias __APP_WEB_MODULE__.DesignSystem.TypeScale

  @radius [
    {"radius-box", "Caixas", "card, modal, alert"},
    {"radius-field", "Campos", "button, input, select, tab"},
    {"radius-selector", "Seletores", "checkbox, toggle, badge"}
  ]

  # the daisyUI component sizes, in base sizes
  @sizes [
    {"size-field", "Campos", "button, input, select, tab", [6, 8, 10, 12, 14]},
    {"size-selector", "Seletores", "checkbox, toggle, badge", [4, 5, 6, 7, 8]}
  ]

  attr :themes, :list, required: true
  attr :selected, :string, required: true
  attr :presets, :list, required: true

  def theme_list(assigns) do
    ~H"""
    <nav aria-label="Temas" class="space-y-4">
      <h1 class="text-base font-bold">Temas</h1>

      <%!-- both ways of adding a theme, above the long list of presets --%>
      <div class="space-y-2">
        <button type="button" id="new-theme" phx-click="new-theme" class="btn btn-sm btn-block">
          <.icon name="lucide-plus" /> Novo tema
        </button>
        <button
          type="button"
          id="open-import"
          phx-click={JS.push_focus() |> JS.push("dialog", value: %{name: "import"})}
          class="btn btn-sm btn-block"
        >
          <.icon name="lucide-file-up" /> Importar tema
        </button>
      </div>

      <div>
        <h2 class="mb-1 px-2 text-xs font-bold text-base-content/70">Meus temas</h2>
        <ul id="themes" class="menu menu-sm w-full p-0">
          <li :for={theme <- @themes}>
            <button
              type="button"
              id={"theme-#{theme.name}"}
              phx-click="select"
              phx-value-name={theme.name}
              aria-pressed={to_string(theme.name == @selected)}
              class={["min-h-8", theme.name == @selected && "menu-active"]}
            >
              <.dots variables={theme.vars} />
              <span class="min-w-0 flex-1 truncate">{theme.name}</span>
              <span :if={theme.default} title="Tema padrão">
                <.icon name="lucide-star" class="size-3" /><span class="sr-only">padrão</span>
              </span>
              <span :if={theme.prefersdark} title="Tema escuro padrão">
                <.icon name="lucide-moon" class="size-3" />
                <span class="sr-only">escuro padrão</span>
              </span>
            </button>
          </li>
        </ul>
      </div>

      <div :if={@presets != []}>
        <h2 class="mb-1 px-2 text-xs font-bold text-base-content/70">Temas do daisyUI</h2>
        <p class="mb-1 px-2 text-xs text-base-content/70">
          Clique para copiar as cores e a forma para o tema selecionado.
        </p>
        <ul id="presets" class="menu menu-sm w-full p-0">
          <li :for={preset <- @presets}>
            <button type="button" phx-click="preset" phx-value-name={preset.name} class="min-h-8">
              <.dots variables={preset.variables} /> {preset.name}
            </button>
          </li>
        </ul>
      </div>
    </nav>
    """
  end

  attr :variables, :map, required: true

  defp dots(assigns) do
    ~H"""
    <span
      aria-hidden="true"
      class="grid size-5 shrink-0 grid-cols-2 place-items-center rounded-md border border-base-300 p-0.5"
      style={"background-color: #{@variables["--color-base-100"]}"}
    >
      <span
        :for={color <- ~w(base-content primary secondary accent)}
        class="size-1.5 rounded-full"
        style={"background-color: #{@variables["--color-" <> color]}"}
      ></span>
    </span>
    """
  end

  attr :icon, :string, required: true
  attr :title, :string, required: true

  def heading(assigns) do
    ~H"""
    <h2 class="flex items-center gap-2 text-xs font-semibold">
      <.icon name={@icon} class="size-4 text-base-content/60" /> {@title}
      <span class="h-px flex-1 bg-base-300"></span>
    </h2>
    """
  end

  attr :theme, :map, required: true

  def colors(assigns) do
    contrasts = Theme.contrasts(assigns.theme)

    assigns =
      assign(assigns,
        contrasts: contrasts,
        failing:
          for(pair <- contrasts, pair.required, not pair.pass, into: MapSet.new(), do: pair.text),
        rows: Enum.chunk_every(Theme.solid_colors(), 2)
      )

    ~H"""
    <section aria-label="Cores" class="space-y-3">
      <.heading icon="lucide-paint-bucket" title="Cores" />

      <div>
        <div class="grid grid-cols-4 gap-2">
          <.swatch
            :for={shade <- ~w(100 200 300)}
            color={"base-" <> shade}
            background={"base-" <> shade}
            text="base-content"
            label={shade}
            theme={@theme}
            warn={false}
          />
          <.swatch
            color="base-content"
            background="base-200"
            text="base-content"
            label="A"
            theme={@theme}
            warn={"base-content" in @failing}
          />
        </div>
        <p class="text-xs text-base-content/70">base · texto sobre 100, 200 e 300:</p>
        <ul class="flex flex-wrap gap-x-4">
          <li :for={pair <- required(@contrasts, "base-content")}>
            <.ratio pair={pair} label={String.replace_prefix(pair.background, "base-", "")} />
          </li>
        </ul>
        <.suggestion
          :for={pair <- Enum.take(Enum.reject(required(@contrasts, "base-content"), & &1.pass), 1)}
          theme={@theme}
          pair={pair}
        />
      </div>

      <div :for={row <- @rows} class="grid grid-cols-2 gap-2">
        <div :for={color <- row}>
          <div class="grid grid-cols-2 gap-2">
            <.swatch
              color={color}
              background={color}
              text={color <> "-content"}
              label=""
              theme={@theme}
              warn={false}
            />
            <.swatch
              color={color <> "-content"}
              background={color}
              text={color <> "-content"}
              label="A"
              theme={@theme}
              warn={(color <> "-content") in @failing}
            />
          </div>
          <p class="flex flex-wrap items-center justify-between gap-x-2 text-xs">
            <span class="text-base-content/70">{color}</span>
            <.ratio :for={pair <- required(@contrasts, color <> "-content")} pair={pair} label="" />
          </p>
          <.suggestion
            :for={pair <- failing(@contrasts, color <> "-content")}
            theme={@theme}
            pair={pair}
          />
          <%= for pair <- as_text(@contrasts, color) do %>
            <p class="mt-1 flex flex-wrap items-center justify-between gap-x-2 text-xs">
              <span class="text-base-content/70">como texto</span>
              <.ratio pair={pair} label="" />
            </p>
            <p :if={!pair.pass} class="text-xs">{consequence(pair)}</p>
            <.suggestion :if={!pair.pass} theme={@theme} pair={pair} />
          <% end %>
          <p :if={color not in Theme.as_text_colors()} class="mt-1 text-xs text-base-content/70">
            cor de superfície
          </p>
        </div>
      </div>

      <p class="text-xs text-base-content/70">
        O mínimo é 4.5:1 para texto. "Como texto" é a cor em links e estilos suaves ou de
        contorno, no pior fundo onde aparece. Nenhuma cor muda sem você aceitar a sugestão.
      </p>
    </section>
    """
  end

  defp required(contrasts, text), do: Enum.filter(contrasts, &(&1.required and &1.text == text))

  defp failing(contrasts, text), do: Enum.reject(required(contrasts, text), & &1.pass)

  defp as_text(contrasts, color),
    do: Enum.filter(contrasts, &(&1.text == color and Theme.as_text?(&1)))

  # what happens when a color is not readable as text: the components always paint the required
  # ones, and design/DESIGN.md forbids the others
  defp consequence(%{required: true}), do: "Mensagens de erro ficam ilegíveis."
  defp consequence(_pair), do: "A IA não usará como texto."

  attr :pair, :map, required: true
  attr :label, :string, required: true

  defp ratio(assigns) do
    ~H"""
    <span class={[
      "whitespace-nowrap font-mono text-xs",
      not @pair.pass && "font-bold",
      not @pair.pass && @pair.required && "text-error"
    ]}>
      <span :if={@label != ""} class="font-sans font-normal text-base-content/70">{@label}</span>
      {Theme.format_ratio(@pair.ratio)}:1
      <.icon :if={not @pair.pass} name="lucide-triangle-alert" class="size-3" />
      <span :if={not @pair.pass} class="sr-only">abaixo de 4.5:1</span>
    </span>
    """
  end

  attr :theme, :map, required: true
  attr :pair, :map, required: true

  defp suggestion(assigns) do
    changes = Theme.suggestion(assigns.theme, assigns.pair)
    assigns = assign(assigns, changes: changes, preview: preview(assigns, changes))

    ~H"""
    <button
      :if={@changes}
      type="button"
      id={"suggest-#{@pair.id}"}
      phx-click="suggest"
      phx-value-pair={@pair.id}
      data-next={"swatch-" <> @pair.text}
      aria-label={"Sugestão Aa #{Theme.format_ratio(@preview.ratio)} para #{Theme.describe(@pair)}"}
      title={Enum.map_join(@changes, ", ", fn {color, value} -> "#{color}: #{value}" end)}
      class="btn btn-xs mt-1 h-auto min-h-6 flex-wrap justify-start gap-1 font-normal"
    >
      Sugestão
      <span
        class="rounded-sm border border-base-content/20 px-1 font-bold"
        style={"background-color: #{@preview.background}; color: #{@preview.text}"}
      >
        Aa {Theme.format_ratio(@preview.ratio)}
      </span>
    </button>
    <p :if={!@changes} class="text-xs text-base-content/70">
      Sem sugestão: ajuste as cores do fundo.
    </p>
    """
  end

  # how the pair looks with the suggestion
  defp preview(_assigns, nil), do: nil

  defp preview(%{theme: theme, pair: pair}, changes) do
    theme =
      Enum.reduce(changes, theme, fn {color, value}, theme ->
        Theme.put_color(theme, color, value)
      end)

    %{
      text: theme.vars["--color-" <> pair.text],
      background: theme.vars["--color-" <> pair.background],
      ratio: Enum.find(Theme.contrasts(theme), &(&1.id == pair.id)).ratio
    }
  end

  attr :color, :string, required: true
  attr :background, :string, required: true
  attr :text, :string, required: true
  attr :label, :string, required: true
  attr :theme, :map, required: true
  attr :warn, :boolean, required: true

  defp swatch(assigns) do
    ~H"""
    <button
      type="button"
      id={"swatch-#{@color}"}
      phx-click="pick"
      phx-value-color={@color}
      aria-label={"Cor #{@color}" <> if(@warn, do: ", contraste abaixo de 4.5:1", else: "")}
      title={"#{@color}: #{@theme.vars["--color-" <> @color]}"}
      class="relative flex aspect-square w-full cursor-pointer items-center justify-center rounded-lg border border-base-content/15 text-base font-semibold focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-base-content"
      style={"background-color: #{@theme.vars["--color-" <> @background]}; color: #{@theme.vars["--color-" <> @text]}"}
    >
      {@label}
    </button>
    """
  end

  attr :theme, :map, required: true

  def shape(assigns) do
    assigns = assign(assigns, radius: @radius, sizes: @sizes)

    ~H"""
    <section aria-label="Raio" class="space-y-3">
      <.heading icon="lucide-square-round-corner" title="Raio" />
      <div :for={{name, label, used_by} <- @radius}>
        <p class="text-xs">{label} <span class="text-base-content/70">· {used_by}</span></p>
        <div class="mt-1 grid grid-cols-5 gap-2">
          <button
            :for={option <- Theme.options(name)}
            type="button"
            id={"#{name}-#{option}"}
            phx-click="shape"
            phx-value-name={name}
            phx-value-option={option}
            aria-pressed={to_string(@theme.vars["--" <> name] == option)}
            aria-label={"#{label}: raio #{option}"}
            title={option}
            class="h-9 cursor-pointer overflow-hidden rounded-md bg-base-200 pr-1.5 pt-1.5 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-base-content"
          >
            <span
              class={[
                "block size-full border-r-2 border-t-2",
                @theme.vars["--" <> name] == option && "border-primary bg-base-100",
                @theme.vars["--" <> name] != option && "border-base-content/50"
              ]}
              style={"border-top-right-radius: #{option}"}
            ></span>
          </button>
        </div>
      </div>
    </section>

    <section aria-label="Efeitos" class="space-y-2">
      <.heading icon="lucide-sparkles" title="Efeitos" />
      <.switch_row
        id="effect-depth"
        title="Profundidade"
        text="Relevo em campos e seletores (--depth)"
        on={@theme.vars["--depth"] == "1"}
        click="shape"
        name="depth"
        option={if @theme.vars["--depth"] == "1", do: "0", else: "1"}
      />
      <.switch_row
        id="effect-noise"
        title="Ruído"
        text="Textura em campos e seletores (--noise)"
        on={@theme.vars["--noise"] == "1"}
        click="shape"
        name="noise"
        option={if @theme.vars["--noise"] == "1", do: "0", else: "1"}
      />
    </section>

    <section aria-label="Tamanhos e borda" class="space-y-3">
      <.heading icon="lucide-ruler" title="Tamanhos" />
      <form
        :for={{name, label, used_by, factors} <- @sizes}
        id={name}
        phx-change="size"
        phx-submit="size"
      >
        <input type="hidden" name="name" value={name} />
        <p class="text-xs">{label} <span class="text-base-content/70">· {used_by}</span></p>
        <div class="mt-1 flex items-center gap-3 rounded-box bg-base-200 p-3">
          <div aria-hidden="true" class="flex items-end gap-1.5">
            <div
              :for={{size, factor} <- Enum.zip(~w(XS SM MD LG XL), factors)}
              class="flex flex-col items-center gap-1 text-[0.6875rem] text-base-content/70"
            >
              <span
                class="w-1 rounded-full bg-base-content"
                style={"height: #{pixels(@theme, name) * factor}px"}
              ></span>
              <span class="font-bold">{size}</span>
              <span>{round(pixels(@theme, name) * factor)}</span>
            </div>
          </div>
          <div class="min-w-0 flex-1 text-center">
            <p class="text-xl font-bold">{Color.number(pixels(@theme, name), 2)} px</p>
            <input
              type="range"
              name="step"
              min="0"
              max={length(Theme.options(name)) - 1}
              value={step(@theme, name)}
              aria-label={"Tamanho base: #{label}"}
              aria-valuetext={"#{Color.number(pixels(@theme, name), 2)} pixels"}
              class="range range-xs h-6 w-full"
            />
          </div>
        </div>
      </form>

      <form id="border" phx-change="size" phx-submit="size">
        <input type="hidden" name="name" value="border" />
        <p class="text-xs">Borda <span class="text-base-content/70">· todos os componentes</span></p>
        <div class="mt-1 flex items-center gap-3 rounded-box bg-base-200 p-3">
          <span class="badge badge-neutral badge-sm font-mono">{@theme.vars["--border"]}</span>
          <input
            type="range"
            name="step"
            min="0"
            max={length(Theme.options("border")) - 1}
            value={step(@theme, "border")}
            aria-label="Espessura da borda"
            aria-valuetext={@theme.vars["--border"]}
            class="range range-xs h-6 min-w-0 flex-1"
          />
        </div>
      </form>
    </section>
    """
  end

  attr :theme, :map, required: true

  def options(assigns) do
    ~H"""
    <section aria-label="Opções do tema" class="space-y-2">
      <.heading icon="lucide-settings" title="Opções" />
      <.switch_row
        id="flag-default"
        title="Tema padrão"
        text={
          if @theme.default,
            do: "Usado quando ninguém escolheu outro. Para trocar, marque outro tema",
            else: "Usado quando ninguém escolheu outro"
        }
        on={@theme.default}
        click="flag"
        name="default"
        option=""
        disabled={@theme.default}
      />
      <.switch_row
        id="flag-prefersdark"
        title="Escuro padrão"
        text="Usado quando o sistema pede tema escuro (prefersdark)"
        on={@theme.prefersdark}
        click="flag"
        name="prefersdark"
        option=""
      />
      <.switch_row
        id="flag-scheme"
        title="Esquema escuro"
        text="color-scheme: dark, para os controles do navegador"
        on={@theme.scheme == "dark"}
        click="flag"
        name="scheme"
        option=""
      />
    </section>
    """
  end

  attr :id, :string, required: true
  attr :title, :string, required: true
  attr :text, :string, required: true
  attr :on, :boolean, required: true
  attr :click, :string, required: true
  attr :name, :string, required: true
  attr :option, :string, required: true
  attr :disabled, :boolean, default: false

  defp switch_row(assigns) do
    ~H"""
    <label class="flex min-h-8 cursor-pointer items-center justify-between gap-2">
      <span>
        <span class="block text-xs">{@title}</span>
        <span class="block text-xs text-base-content/70">{@text}</span>
      </span>
      <input
        type="checkbox"
        id={@id}
        checked={@on}
        disabled={@disabled}
        phx-click={@click}
        phx-value-name={@name}
        phx-value-option={@option}
        class="toggle toggle-sm"
      />
    </label>
    """
  end

  attr :fonts, :map, required: true
  attr :upload, :any, required: true
  attr :error, :string, default: nil
  attr :downloading, :boolean, required: true

  def fonts(assigns) do
    assigns =
      assign(assigns,
        families: Fonts.options(assigns.fonts),
        count: length(Enum.flat_map(assigns.fonts.families, & &1.faces))
      )

    ~H"""
    <section aria-label="Fontes" class="space-y-3">
      <.heading icon="lucide-type" title="Fontes" />
      <p class="text-xs text-base-content/70">
        Uma família basta; o comum são duas (texto e títulos). A de código só importa onde houver
        código.
      </p>

      <form :for={role <- @fonts.roles} id={"role-#{role.token}"} phx-change="role" phx-submit="role">
        <input type="hidden" name="token" value={role.token} />
        <div class="flex items-center justify-between gap-2">
          <label for={"role-#{role.token}-family"} class="text-xs font-medium">
            {Fonts.label(role.token)}
          </label>
          <span class="flex items-center gap-1">
            <code class="text-xs text-base-content/70">font-{role.token}</code>
            <button
              :if={role.token not in Fonts.fixed_tokens()}
              type="button"
              id={"remove-role-#{role.token}"}
              phx-click="remove-role"
              phx-value-token={role.token}
              data-next="add-role-name"
              aria-label={"Remover o papel #{role.token}"}
              class="btn btn-ghost btn-xs btn-square"
            >
              <.icon name="lucide-x" class="size-3" />
            </button>
          </span>
        </div>
        <select id={"role-#{role.token}-family"} name="family" class="select select-sm w-full">
          {Phoenix.HTML.Form.options_for_select(@families, role.family)}
        </select>
        <label for={"role-#{role.token}-usage"} class="mt-1 block text-xs text-base-content/70">
          Quando usar <span class="sr-only">font-{role.token}</span>
        </label>
        <textarea
          id={"role-#{role.token}-usage"}
          name="usage"
          rows="2"
          phx-debounce="500"
          class="textarea textarea-sm h-12 min-h-12 w-full"
        >{role.usage}</textarea>
      </form>

      <form id="add-role" phx-submit="add-role" class="join w-full">
        <input
          id="add-role-name"
          name="name"
          aria-label="Nome do novo papel de fonte"
          placeholder="Ex.: Assinatura"
          class="input input-sm join-item w-full"
        />
        <button type="submit" class="btn btn-sm join-item">Novo papel</button>
      </form>
      <p :if={@error} role="alert" class="text-xs text-error">{@error}</p>

      <details class="rounded-box border border-base-300 p-2">
        <summary class="flex min-h-8 cursor-pointer items-center gap-2 text-xs font-medium focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-base-content">
          <.icon name="lucide-download" class="size-4" /> Baixar do Google Fonts
        </summary>
        <form id="google-font" phx-submit="google" phx-auto-recover="ignore" class="mt-2 space-y-2">
          <input
            name="family"
            list="google-families"
            required
            aria-label="Nome da família no Google Fonts"
            placeholder="Ex.: Inter"
            class="input input-sm w-full"
          />
          <datalist id="google-families">
            <option :for={family <- Fonts.suggestions()} value={family}></option>
          </datalist>
          <fieldset>
            <legend class="text-xs text-base-content/70">Pesos</legend>
            <div class="flex flex-wrap gap-x-3">
              <label :for={weight <- Fonts.weight_options()} class="flex min-h-6 items-center gap-1">
                <input
                  type="checkbox"
                  name="weights[]"
                  value={weight}
                  checked={weight in [400, 700]}
                  class="checkbox checkbox-xs"
                />
                <span class="text-xs">{weight}</span>
              </label>
            </div>
          </fieldset>
          <label class="flex min-h-6 items-center gap-2 text-xs">
            <input type="checkbox" name="italic" value="true" class="checkbox checkbox-xs" />
            Incluir itálico
          </label>
          <button type="submit" disabled={@downloading} class="btn btn-sm btn-block">
            <span :if={@downloading} class="loading loading-spinner loading-xs"></span>
            {if @downloading, do: "Baixando...", else: "Baixar"}
          </button>
        </form>
      </details>

      <form id="font-upload" phx-change="validate-upload" phx-submit="validate-upload">
        <label class="btn btn-sm btn-block relative focus-within:outline-2 focus-within:outline-offset-2">
          <.icon name="lucide-upload" /> Enviar WOFF2
          <.live_file_input upload={@upload} class="sr-only" />
        </label>
      </form>
      <p class="text-xs text-base-content/70">
        Até 5 MB por arquivo. Use apenas fontes com licença para a web.
      </p>
      <.upload_status upload={@upload} />

      <button
        type="button"
        id="manage-files"
        phx-click={JS.push_focus() |> JS.push("dialog", value: %{name: "files"})}
        class="btn btn-sm btn-block"
      >
        <.icon name="lucide-files" /> Arquivos de fonte ({@count})
      </button>
    </section>
    """
  end

  attr :typography, :map, required: true

  def typography(assigns) do
    ~H"""
    <section aria-label="Tipografia" class="space-y-2">
      <.heading icon="lucide-a-large-small" title="Tipografia" />
      <form id="typography" phx-change="typography" phx-submit="typography" class="space-y-2">
        <label class="flex items-center justify-between gap-2 text-xs">
          Tamanho base
          <select name="base" class="select select-sm w-36">
            {Phoenix.HTML.Form.options_for_select(
              Enum.map(TypeScale.options(:base), &{"#{&1} px", &1}),
              @typography.base
            )}
          </select>
        </label>
        <label class="flex items-center justify-between gap-2 text-xs">
          Escala
          <select name="scale" class="select select-sm w-36">
            {Phoenix.HTML.Form.options_for_select(
              Enum.map(TypeScale.options(:scale), &{scale_label(&1), &1}),
              @typography.scale
            )}
          </select>
        </label>
        <label class="flex items-center justify-between gap-2 text-xs">
          Altura de linha
          <select name="line_height" class="select select-sm w-36">
            {Phoenix.HTML.Form.options_for_select(
              Enum.map(TypeScale.options(:line_height), &{Color.number(&1, 2), Color.number(&1, 3)}),
              Color.number(@typography.line_height, 3)
            )}
          </select>
        </label>
        <label class="flex items-center justify-between gap-2 text-xs">
          Espaço dos títulos
          <select name="tracking" class="select select-sm w-36">
            {Phoenix.HTML.Form.options_for_select(
              Enum.map(
                TypeScale.options(:tracking),
                &{"#{Color.number(&1, 3)} em", Color.number(&1, 3)}
              ),
              Color.number(@typography.tracking, 3)
            )}
          </select>
        </label>
      </form>
    </section>
    """
  end

  defp scale_label("tailwind"), do: "Do Tailwind"
  defp scale_label(ratio), do: ratio

  attr :logo, :string, default: nil, doc: "the URL of the logo"
  attr :upload, :any, required: true

  def logo(assigns) do
    ~H"""
    <section aria-label="Logo" class="space-y-2">
      <.heading icon="lucide-image" title="Logo (opcional)" />
      <div :if={@logo} class="flex items-center justify-between gap-2 rounded-box bg-base-200 p-3">
        <img id="logo-image" src={@logo} alt="Logo enviado" class="max-h-16 max-w-48 object-contain" />
        <button
          type="button"
          id="remove-logo"
          phx-click="remove-logo"
          data-next={@upload.ref}
          aria-label="Remover o logo"
          class="btn btn-ghost btn-sm btn-square"
        >
          <.icon name="lucide-trash" />
        </button>
      </div>
      <p :if={!@logo} class="text-xs text-base-content/70">
        Sem logo, o app mostra o nome do projeto em texto.
      </p>
      <form id="logo-upload" phx-change="validate-upload" phx-submit="validate-upload">
        <label class="btn btn-sm btn-block relative focus-within:outline-2 focus-within:outline-offset-2">
          <.icon name="lucide-upload" /> Enviar logo
          <.live_file_input upload={@upload} class="sr-only" />
        </label>
      </form>
      <p class="text-xs text-base-content/70">
        SVG, PNG, JPG ou WebP, até 2 MB. É gravado como veio: ajustes são feitos fora daqui.
      </p>
      <.upload_status upload={@upload} />
    </section>
    """
  end

  attr :upload, :any, required: true

  defp upload_status(assigns) do
    ~H"""
    <p :for={error <- upload_errors(@upload)} role="alert" class="text-xs text-error">
      {upload_message(error)}
    </p>
    <div :for={entry <- @upload.entries} class="flex items-center gap-2 text-xs">
      <span class="min-w-0 flex-1 truncate">{entry.client_name}</span>
      <span :for={error <- upload_errors(@upload, entry)} role="alert" class="text-error">
        {upload_message(error)}
      </span>
      <button
        type="button"
        phx-click="cancel-upload"
        phx-value-upload={@upload.name}
        phx-value-ref={entry.ref}
        aria-label={"Cancelar #{entry.client_name}"}
        class="btn btn-ghost btn-xs btn-square"
      >
        <.icon name="lucide-x" class="size-3" />
      </button>
    </div>
    """
  end

  defp upload_message(:too_large), do: "arquivo grande demais"
  defp upload_message(:not_accepted), do: "formato não aceito"
  defp upload_message(:too_many_files), do: "arquivos demais de uma vez"
  defp upload_message(_), do: "falha no envio"

  defp step(theme, name),
    do: Enum.find_index(Theme.options(name), &(&1 == theme.vars["--" <> name])) || 0

  # rem of a base size, in pixels
  defp pixels(theme, name) do
    {rem, "rem"} = Float.parse(theme.vars["--" <> name])
    rem * 16
  end
end
