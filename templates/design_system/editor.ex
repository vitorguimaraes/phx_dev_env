defmodule __APP_WEB_MODULE__.DesignSystem.Editor do
  @moduledoc """
  Controls of `/design-system`: the theme menu of the top bar, with the options of the theme,
  the verdict of a color, the weights a family lacks, the logo and the sending of files. Colors
  are named by what they do.
  """
  use __APP_WEB_MODULE__, :html

  alias __APP_WEB_MODULE__.DesignSystem.Color
  alias __APP_WEB_MODULE__.DesignSystem.Fonts
  alias __APP_WEB_MODULE__.DesignSystem.Theme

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
        class="btn min-w-44 justify-between pointer-coarse:h-11 max-sm:min-w-0"
      >
        <span class="flex items-center gap-2">
          <.dots variables={@theme.vars} />
          <span class="text-xs font-normal text-base-content/70">Tema</span>
          <span translate="no" class="max-w-32 truncate">{@selected}</span>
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
        class="dropdown mt-1 max-h-[calc(100dvh-5rem)] w-80 flex-col gap-3 overflow-y-auto overscroll-contain rounded-box border border-base-300 bg-base-100 p-3 text-base-content shadow-xl open:flex"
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
                class={["min-h-8 pointer-coarse:min-h-11", theme.name == @selected && "menu-active"]}
              >
                <.dots variables={theme.vars} />
                <span translate="no" class="min-w-0 flex-1 truncate text-left">{theme.name}</span>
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
              autocomplete="off"
              autocapitalize="off"
              spellcheck="false"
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

        <.options theme={@theme} />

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

        <div :if={@presets != []} class="flex min-h-40 flex-auto flex-col">
          <h2 class="text-xs font-semibold">Temas do daisyUI</h2>
          <p class="mb-1 text-xs text-base-content/70">
            Clique para copiar as cores e a forma para o tema selecionado.
          </p>
          <ul
            id="presets"
            class="grid min-h-0 flex-auto auto-rows-max grid-cols-2 gap-1 overflow-y-auto overscroll-contain"
          >
            <li :for={preset <- @presets}>
              <button
                type="button"
                phx-click="preset"
                phx-value-name={preset.name}
                class="flex min-h-8 w-full cursor-pointer items-center gap-2 rounded-md px-1 text-xs hover:bg-base-200 pointer-coarse:min-h-11"
              >
                <.dots variables={preset.variables} />
                <span translate="no" class="truncate">{preset.name}</span>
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
      class="grid size-5 shrink-0 grid-cols-2 place-items-center rounded-md border border-base-300 p-0.5 forced-color-adjust-none"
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

  attr :color, :string, required: true
  attr :theme, :map, required: true
  attr :contrasts, :list, required: true

  @doc """
  One answer per color: readable, or what to do about each of the two ways it can fail.
  """
  def verdict(assigns) do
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
      aria-label={"#{@label}: #{Theme.describe(@pair)}, hoje #{ratio_text(@pair.ratio)}"}
      title={"Contraste #{ratio_text(@pair.ratio)}. Muda " <> changes_text(@changes)}
      class="btn btn-warning btn-xs h-auto min-h-6 w-full flex-nowrap gap-1 px-1"
    >
      <.icon name="lucide-triangle-alert" class="size-3 shrink-0" /> {@label}
    </button>
    <p :if={!@changes} class="text-xs">Difícil de ler: ajuste as cores do fundo.</p>
    <p :if={@as_text?} class="text-xs">{consequence(@pair)}</p>
    """
  end

  @doc """
  A contrast ratio as the page writes it, e.g. "4,50:1".
  """
  def ratio_text(ratio), do: Color.localized(Theme.format_ratio(ratio)) <> ":1"

  defp changes_text(changes),
    do: Enum.map_join(changes, ", ", fn {color, value} -> "#{color} para #{value}" end)

  # what happens when a color is not readable as text: the components always paint the required
  # ones, and design/DESIGN.md forbids the others
  defp consequence(%{required: true}), do: "Mensagens de erro ficam ilegíveis."
  defp consequence(_pair), do: "A IA não usará como texto."

  attr :theme, :map, required: true

  defp options(assigns) do
    ~H"""
    <section aria-label="Opções do tema" class="space-y-2">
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
    <label class="flex min-h-8 cursor-pointer items-center justify-between gap-2 pointer-coarse:min-h-11">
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

  attr :token, :string, required: true
  attr :family, :map, default: nil, doc: "nil for the families of the system"

  @doc """
  What shows when the family of a role has no file for a weight the components ask for.
  """
  def weight_note(assigns) do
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

  attr :logo, :string, default: nil, doc: "the URL of the logo"
  attr :upload, :any, required: true

  def logo(assigns) do
    ~H"""
    <section aria-label="Logo" class="space-y-2">
      <div :if={@logo} class="flex items-center justify-between gap-2 rounded-box bg-base-200 p-3">
        <img
          id="logo-image"
          src={@logo}
          alt="Logo enviado"
          width="192"
          height="64"
          class="h-16 w-48 min-w-0 object-contain object-left"
        />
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
        O logo é opcional: sem ele, o app mostra o logo do Phoenix.
      </p>
      <form id="logo-upload" phx-change="validate-upload" phx-submit="validate-upload">
        <.drop_zone upload={@upload} label="Enviar logo" />
      </form>
      <p class="text-xs text-base-content/70">
        SVG, PNG, JPG ou WebP, até 2&nbsp;MB. É gravado como veio: ajustes são feitos fora daqui.
      </p>
      <.upload_status upload={@upload} />
    </section>
    """
  end

  attr :upload, :any, required: true
  attr :label, :string, required: true

  @doc """
  A file can be dropped here; the button is the way without dragging.
  """
  def drop_zone(assigns) do
    ~H"""
    <div
      phx-drop-target={@upload.ref}
      class="rounded-box border border-dashed border-base-content/30 p-3 text-center [&.phx-drop-target-active]:border-solid [&.phx-drop-target-active]:border-primary [&.phx-drop-target-active]:bg-base-200"
    >
      <p class="mb-2 text-xs text-base-content/70 pointer-coarse:hidden">Arraste o arquivo ou</p>
      <label class="btn btn-sm relative focus-within:outline-2 focus-within:outline-offset-2">
        <.icon name="lucide-upload" /> {@label}
        <.live_file_input upload={@upload} class="sr-only" />
      </label>
    </div>
    """
  end

  attr :upload, :any, required: true

  @doc """
  The files being sent and why one was refused.
  """
  def upload_status(assigns) do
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

  defp upload_message(:too_large), do: "arquivo grande demais: envie um menor"
  defp upload_message(:not_accepted), do: "formato não aceito: envie um dos formatos indicados"
  defp upload_message(:too_many_files), do: "arquivos demais de uma vez: envie menos"
  defp upload_message(_), do: "falha no envio: tente de novo"
end
