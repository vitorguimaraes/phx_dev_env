defmodule __APP_WEB_MODULE__.DesignSystem.Editor do
  @moduledoc """
  The controls of `/design-system`: the theme menu of the top bar, and the colors, shapes,
  fonts, typography and logo of the tool panel. Colors are named by what they do.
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

  # the colors by group, with the names of the page; each solid color also has its -content
  @color_groups [
    {"Marca",
     [
       {"primary", "Principal"},
       {"secondary", "Secundária"},
       {"accent", "Destaque"},
       {"neutral", "Neutra"}
     ]},
    {"Estados",
     [{"info", "Informação"}, {"success", "Sucesso"}, {"warning", "Atenção"}, {"error", "Erro"}]},
    {"Fundo e texto",
     [
       {"base-100", "Fundo"},
       {"base-200", "Fundo alternado"},
       {"base-300", "Divisórias"},
       {"base-content", "Texto"}
     ]}
  ]

  @color_names for {_, colors} <- @color_groups, color <- colors, into: %{}, do: color

  @weight_names %{600 => "SemiBold (600)", 700 => "Bold (700)"}

  @doc """
  The name of a color on the page, e.g. "Principal" or "Texto sobre principal".
  """
  def color_name(color) do
    case Map.fetch(@color_names, color) do
      {:ok, name} ->
        name

      :error ->
        base = String.replace_suffix(color, "-content", "")
        "Texto sobre " <> String.downcase(Map.fetch!(@color_names, base))
    end
  end

  attr :themes, :list, required: true
  attr :selected, :string, required: true
  attr :theme, :map, required: true
  attr :presets, :list, required: true
  attr :name_error, :any, default: nil, doc: "the name not applied and why"

  def theme_menu(assigns) do
    ~H"""
    <div>
      <button
        type="button"
        id="theme-menu-button"
        popovertarget="theme-menu"
        style="anchor-name:--theme-menu"
        class="btn min-w-44 justify-between"
      >
        <span class="flex items-center gap-2">
          <.dots variables={@theme.vars} />
          <span class="text-xs font-normal text-base-content/70">Tema</span>
          <span class="max-w-32 truncate">{@selected}</span>
        </span>
        <span :if={@name_error} class="text-error">
          <.icon name="lucide-triangle-alert" /><span class="sr-only">nome não aplicado</span>
        </span>
        <.icon name="lucide-chevron-down" />
      </button>
      <div
        popover
        id="theme-menu"
        style="position-anchor:--theme-menu"
        class="dropdown mt-1 max-h-[80dvh] w-80 space-y-3 overflow-y-auto rounded-box border border-base-300 bg-base-100 p-3 text-base-content shadow-xl"
      >
        <nav aria-label="Temas">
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
                <span class="min-w-0 flex-1 truncate text-left">{theme.name}</span>
                <span :if={theme.default} class="text-xs">padrão</span>
                <span :if={theme.prefersdark} class="text-xs">escuro</span>
              </button>
            </li>
          </ul>
        </nav>

        <form id="rename" phx-submit="rename" phx-change="noop">
          <label class="block">
            <span class="text-xs text-base-content/70">Nome do tema</span>
            <input
              name="name"
              value={if @name_error, do: elem(@name_error, 0), else: @selected}
              maxlength="30"
              pattern="[a-z][a-z0-9\-]*"
              title="Letras minúsculas, números e hífen, começando por uma letra"
              phx-blur="rename"
              aria-invalid={@name_error && "true"}
              aria-describedby={@name_error && "name-error"}
              class={["input input-sm validator w-full", @name_error && "input-error"]}
            />
          </label>
          <p :if={@name_error} id="name-error" role="alert" class="mt-1 text-xs text-error">
            {elem(@name_error, 1)}
          </p>
        </form>

        <div class="grid grid-cols-2 gap-1">
          <button type="button" id="new-theme" phx-click="new-theme" class="btn btn-sm">
            <.icon name="lucide-plus" /> Novo
          </button>
          <button type="button" id="duplicate" phx-click="duplicate" class="btn btn-sm">
            <.icon name="lucide-copy" /> Duplicar
          </button>
          <%!-- the menu closes: it would stay above the dialog --%>
          <button
            type="button"
            id="open-import"
            popovertarget="theme-menu"
            popovertargetaction="hide"
            phx-click={
              JS.push_focus(to: "#theme-menu-button")
              |> JS.push("dialog", value: %{name: "import"})
            }
            class="btn btn-sm"
          >
            <.icon name="lucide-file-up" /> Importar
          </button>
          <button
            type="button"
            id="remove-theme"
            phx-click="remove-theme"
            data-confirm={remove_question(@theme)}
            data-next="duplicate"
            disabled={length(@themes) == 1}
            class="btn btn-sm"
          >
            <.icon name="lucide-trash" /> Remover
          </button>
        </div>

        <div :if={@presets != []}>
          <h2 class="text-xs font-semibold">Temas do daisyUI</h2>
          <p class="mb-1 text-xs text-base-content/70">
            Clique para copiar as cores e a forma para o tema selecionado.
          </p>
          <ul id="presets" class="grid max-h-40 grid-cols-2 gap-1 overflow-y-auto">
            <li :for={preset <- @presets}>
              <button
                type="button"
                phx-click="preset"
                phx-value-name={preset.name}
                class="flex min-h-8 w-full cursor-pointer items-center gap-2 rounded-md px-1 text-xs hover:bg-base-200"
              >
                <.dots variables={preset.variables} />
                <span class="truncate">{preset.name}</span>
              </button>
            </li>
          </ul>
        </div>
      </div>
    </div>
    """
  end

  defp remove_question(%{name: name, default: true}),
    do: "Remover o tema #{name}? Outro tema passa a ser o padrão."

  defp remove_question(%{name: name}), do: "Remover o tema #{name}?"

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
    assigns =
      assign(assigns, groups: @color_groups, contrasts: Theme.contrasts(assigns.theme))

    ~H"""
    <section aria-label="Cores" class="space-y-4">
      <div :for={{group, colors} <- @groups}>
        <h3 class="mb-1.5 text-xs font-semibold">{group}</h3>
        <div class="grid grid-cols-2 items-start gap-2">
          <div :for={{color, name} <- colors} class="space-y-1">
            <div class="relative">
              <.swatch
                color={color}
                label={name}
                theme={@theme}
                class="flex h-14 w-full items-end p-2 text-left text-xs font-semibold"
              />
              <.swatch
                :if={(color <> "-content") in Theme.colors()}
                color={color <> "-content"}
                label="Aa"
                theme={@theme}
                class="absolute right-1 top-1 grid size-6 place-items-center text-xs font-bold"
              />
            </div>
            <.verdict color={color} theme={@theme} contrasts={@contrasts} />
          </div>
        </div>
      </div>
      <p class="text-xs text-base-content/70">
        "Aa" muda a cor do texto. O mínimo para ler é 4.5:1, e nenhuma cor muda sem você pedir.
      </p>
    </section>
    """
  end

  attr :color, :string, required: true
  attr :label, :string, required: true
  attr :theme, :map, required: true
  attr :class, :string, required: true

  defp swatch(assigns) do
    ~H"""
    <button
      type="button"
      id={"swatch-#{@color}"}
      phx-click="pick"
      phx-value-color={@color}
      aria-label={"#{color_name(@color)} (#{@color})"}
      title={"#{color_name(@color)}: #{@theme.vars["--color-" <> @color]}"}
      class={[
        "cursor-pointer rounded-lg border border-base-content/15 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-base-content",
        @class
      ]}
      style={swatch_style(@theme, @color)}
    >
      {@label}
    </button>
    """
  end

  # the background and the text each color is read with
  defp swatch_style(theme, color) do
    {background, text} =
      cond do
        color == "base-content" -> {color, "base-100"}
        String.ends_with?(color, "-content") -> {String.replace_suffix(color, "-content", ""), color}
        String.starts_with?(color, "base-") -> {color, "base-content"}
        true -> {color, color <> "-content"}
      end

    "background-color: #{theme.vars["--color-" <> background]}; color: #{theme.vars["--color-" <> text]}"
  end

  attr :color, :string, required: true
  attr :theme, :map, required: true
  attr :contrasts, :list, required: true

  # one answer per color: readable, or what to do about each of the two ways it can fail
  defp verdict(assigns) do
    pairs = pairs_of(assigns.contrasts, assigns.color)

    assigns =
      assign(assigns,
        pairs: pairs,
        failing: pairs |> Enum.reject(& &1.pass) |> Enum.uniq_by(&Theme.as_text?/1)
      )

    ~H"""
    <p :if={@pairs != [] and @failing == []} class="flex items-center gap-1 text-xs text-success">
      <.icon name="lucide-check" class="size-3.5" /> Legível
    </p>
    <.fix :for={pair <- @failing} theme={@theme} pair={pair} />
    """
  end

  # what the components paint with the color: the text on it and the color itself as text
  defp pairs_of(contrasts, "base-content"),
    do: Enum.filter(contrasts, &(&1.required and &1.text == "base-content"))

  defp pairs_of(contrasts, color) do
    Enum.filter(contrasts, fn pair ->
      (pair.required and pair.text == color <> "-content") or
        (pair.text == color and Theme.as_text?(pair))
    end)
  end

  attr :theme, :map, required: true
  attr :pair, :map, required: true

  defp fix(assigns) do
    as_text? = Theme.as_text?(assigns.pair)

    assigns =
      assign(assigns,
        changes: Theme.suggestion(assigns.theme, assigns.pair),
        as_text?: as_text?,
        label: if(as_text?, do: "Corrigir como texto", else: "Corrigir leitura")
      )

    ~H"""
    <button
      :if={@changes}
      type="button"
      id={"suggest-#{@pair.id}"}
      phx-click="suggest"
      phx-value-pair={@pair.id}
      data-next={"swatch-" <> @pair.text}
      aria-label={"#{@label}: #{Theme.describe(@pair)}, hoje #{Theme.format_ratio(@pair.ratio)}:1"}
      title={"Contraste #{Theme.format_ratio(@pair.ratio)}:1. Muda " <> changes_text(@changes)}
      class="btn btn-warning btn-xs h-auto min-h-6 w-full flex-nowrap gap-1 px-1"
    >
      <.icon name="lucide-triangle-alert" class="size-3 shrink-0" /> {@label}
    </button>
    <p :if={!@changes} class="text-xs">Difícil de ler: ajuste as cores do fundo.</p>
    <p :if={@as_text?} class="text-xs">{consequence(@pair)}</p>
    """
  end

  defp changes_text(changes),
    do: Enum.map_join(changes, ", ", fn {color, value} -> "#{color} para #{value}" end)

  # what happens when a color is not readable as text: the components always paint the required
  # ones, and design/DESIGN.md forbids the others
  defp consequence(%{required: true}), do: "Mensagens de erro ficam ilegíveis."
  defp consequence(_pair), do: "A IA não usará como texto."

  attr :theme, :map, required: true
  attr :base, :integer, required: true, doc: "the base size, what 1rem measures"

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
                style={"height: #{pixels(@theme, name, @base) * factor}px"}
              ></span>
              <span class="font-bold">{size}</span>
              <span>{round(pixels(@theme, name, @base) * factor)}</span>
            </div>
          </div>
          <div class="min-w-0 flex-1 text-center">
            <p class="text-xl font-bold">{Color.number(pixels(@theme, name, @base), 2)} px</p>
            <input
              type="range"
              name="step"
              min="0"
              max={length(Theme.options(name)) - 1}
              value={step(@theme, name)}
              aria-label={"Tamanho base: #{label}"}
              aria-valuetext={"#{Color.number(pixels(@theme, name, @base), 2)} pixels"}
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
        <.weight_note token={role.token} family={Fonts.family(@fonts, role.family)} />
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

  attr :token, :string, required: true
  attr :family, :map, default: nil, doc: "nil for the families of the system"

  # the components ask for 600 and 700: say what shows when the family has no file for them
  defp weight_note(assigns) do
    missing = if assigns.family, do: Fonts.missing_weights(assigns.family), else: []
    weights = for {weight, _, _} <- missing, do: weight

    assigns =
      assign(assigns,
        missing: missing,
        weights: weights,
        # another bold weight is as good; a lighter one, a much heavier one or a faked one is not
        warn?: Enum.any?(missing, fn {_, how, used} -> how != :shows or used not in 600..700 end)
      )

    ~H"""
    <p
      :if={@missing != []}
      id={"role-#{@token}-weights"}
      role="status"
      class={["mt-1 flex gap-1 text-xs", !@warn? && "text-base-content/70"]}
    >
      <.icon :if={@warn?} name="lucide-triangle-alert" class="size-3.5 shrink-0" />
      <span>
        {missing_text(@weights)}: aparece {shown_text(@missing)}.
        <span :if={@warn?}>Adicione o {Enum.map_join(@weights, " e o ", &weight_name/1)}.</span>
      </span>
    </p>
    """
  end

  defp missing_text([weight]), do: "Falta o peso #{weight}"
  defp missing_text(weights), do: "Faltam os pesos #{Enum.join(weights, " e ")}"

  defp shown_text(missing) do
    missing
    |> Enum.map(fn
      {_, :faux, used} -> "o #{used} engrossado pelo navegador"
      {_, _, used} -> "o #{used}"
    end)
    |> Enum.uniq()
    |> Enum.join(" e ")
  end

  defp weight_name(weight), do: Map.fetch!(@weight_names, weight)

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
  defp pixels(theme, name, base) do
    {rem, "rem"} = Float.parse(theme.vars["--" <> name])
    rem * base
  end
end
