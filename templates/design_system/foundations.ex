defmodule __APP_WEB_MODULE__.DesignSystem.Foundations do
  @moduledoc """
  The sections where the foundations are edited: colors, shape, logo and icons.
  Each one has its controls next to live examples of what they change. The events of the
  controls are handled in `DesignSystem.Editing`.
  """
  use __APP_WEB_MODULE__, :html

  import __APP_WEB_MODULE__.DesignSystem.Kit

  alias __APP_WEB_MODULE__.DesignSystem.Color
  alias __APP_WEB_MODULE__.DesignSystem.Dialogs
  alias __APP_WEB_MODULE__.DesignSystem.Editor
  alias __APP_WEB_MODULE__.DesignSystem.LogoColors
  alias __APP_WEB_MODULE__.DesignSystem.Theme
  alias __APP_WEB_MODULE__.UI.Brand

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
       {"base-200", "Alternado"},
       {"base-300", "Divisórias"},
       {"base-content", "Texto"}
     ]}
  ]

  # variable, name, class, what uses it
  @radii [
    {"radius-box", "Caixas", "rounded-box", "Cartões, modais e alertas"},
    {"radius-field", "Campos", "rounded-field", "Botões, campos e abas"},
    {"radius-selector", "Seletores", "rounded-selector", "Checkbox, toggle e badge"}
  ]

  # how many base sizes the medium component is tall
  @sizes [
    {"size-field", "Altura dos campos e botões", 10},
    {"size-selector", "Tamanho dos seletores", 6}
  ]

  @spacing [
    {"1", "w-1"},
    {"2", "w-2"},
    {"3", "w-3"},
    {"4", "w-4"},
    {"6", "w-6"},
    {"8", "w-8"},
    {"12", "w-12"},
    {"16", "w-16"},
    {"24", "w-24"}
  ]

  @icons ~w(lucide-house lucide-search lucide-plus lucide-pencil lucide-trash lucide-check
            lucide-x lucide-chevron-right lucide-arrow-left lucide-download lucide-upload
            lucide-funnel lucide-settings lucide-user lucide-bell lucide-calendar lucide-mail
            lucide-lock lucide-info lucide-circle-check lucide-triangle-alert lucide-circle-alert
            lucide-inbox lucide-ellipsis)

  attr :model, :map, required: true
  attr :theme, :map, required: true
  attr :dialog, :any, required: true
  attr :typed, :string, default: nil
  attr :logo, :string, default: nil
  attr :logo_colors, :list, default: nil
  attr :logo_text, :string, required: true
  attr :logo_all_themes, :boolean, required: true

  def colors(assigns) do
    contrasts = Theme.contrasts(assigns.theme)

    ratings =
      for {_group, colors} <- @color_groups, {token, _name} <- colors, into: %{} do
        {token, contrasts |> ratings(token) |> Enum.filter(&shown?(token, &1))}
      end

    assigns =
      assign(assigns,
        groups: @color_groups,
        contrasts: contrasts,
        ratings: ratings,
        summary: summary(ratings),
        picking: match?({:color, _}, assigns.dialog)
      )

    ~H"""
    <.heading
      title="Cores"
      description="Clique numa cor para trocá-la, ou em Aa para trocar a cor do texto sobre ela."
    >
      <:actions>
        <.button id="random" size="sm" phx-click="random" title="Sorteia as cores e o raio">
          <.icon name="lucide-dices" /> Sortear cores
        </.button>
      </:actions>
    </.heading>

    <div class="mb-4 rounded-box border border-base-300 p-3">
      <p id="wcag-summary" aria-live="polite" class="flex items-center gap-2 text-sm font-semibold">
        <.icon
          name={if @summary.failing?, do: "lucide-triangle-alert", else: "lucide-circle-check"}
          class={["size-4 shrink-0", (@summary.failing? && "text-error") || "text-success"]}
        />
        {@summary.text}
      </p>
      <ul
        aria-label="Níveis do WCAG 2.2 para texto normal"
        class="mt-2 flex flex-wrap gap-x-4 gap-y-1 text-xs text-base-content/70"
      >
        <li class="flex items-center gap-1.5"><.level ratio={7.0} /> contraste de 7:1 ou mais</li>
        <li class="flex items-center gap-1.5"><.level ratio={4.5} /> de 4,5:1 ou mais</li>
        <li class="flex items-center gap-1.5">
          <.level ratio={3.0} /> de 3:1: apenas em texto a partir de 24 px (18,7 px em negrito)
        </li>
        <li class="flex items-center gap-1.5"><.level ratio={1.0} /> abaixo de 3:1</li>
      </ul>
    </div>

    <LogoColors.panel
      logo={@logo}
      colors={@logo_colors}
      theme={@theme}
      themes={length(@model.themes)}
      text={@logo_text}
      all_themes={@logo_all_themes}
    />

    <div class="grid gap-6 xl:grid-cols-12">
      <div class="min-w-0 xl:col-span-8">
        <div class={["space-y-4", @picking && "lg:hidden"]}>
          <section :for={{group, colors} <- @groups} aria-label={group}>
            <h2 class="mb-1.5 text-xs font-semibold text-base-content/70">{group}</h2>
            <ul class="grid grid-cols-2 items-start gap-3 sm:grid-cols-4">
              <li :for={{token, name} <- colors} class="min-w-0">
                <.tile
                  token={token}
                  name={name}
                  theme={@theme}
                  contrasts={@contrasts}
                  ratings={@ratings[token]}
                />
              </li>
            </ul>
          </section>
        </div>
        <Dialogs.picker
          :if={@picking}
          color={elem(@dialog, 1)}
          theme={@theme}
          contrasts={@contrasts}
          typed={@typed}
          logo_colors={@logo_colors || []}
        />
      </div>

      <div class={["min-w-0 xl:col-span-4", @picking && "xl:sticky xl:top-4 xl:self-start"]}>
        <h2 class="mb-1.5 text-xs font-semibold text-base-content/70">As cores em uso</h2>
        <.canvas model={@model} theme={@theme} id="colors-preview" class="p-4">
          <div class="space-y-3">
            <div class="flex flex-wrap items-center justify-between gap-2">
              <p class="font-display text-xl font-bold">Pedidos</p>
              <div class="flex gap-2">
                <.button size="sm">Exportar</.button>
                <.button size="sm" variant="primary">Novo pedido</.button>
              </div>
            </div>
            <div class="flex flex-wrap gap-2">
              <.button size="sm" variant="secondary">Secundária</.button>
              <.button size="sm" variant="accent">Destaque</.button>
              <.button size="sm" variant="neutral">Neutra</.button>
            </div>
            <div class="flex flex-wrap gap-2">
              <.badge color="success" variant="soft">Pago</.badge>
              <.badge color="warning" variant="soft">Pendente</.badge>
              <.badge color="info" variant="soft">Enviado</.badge>
              <.badge color="error" variant="soft">Recusado</.badge>
            </div>
            <.alert kind="info" variant="soft">3 pedidos aguardam envio.</.alert>
            <.alert kind="success">Pagamento confirmado.</.alert>
            <.alert kind="warning">O estoque está acabando.</.alert>
            <.alert kind="error">Não foi possível salvar.</.alert>
            <div class="rounded-box border border-base-300 bg-base-200 p-3 text-sm">
              <p>Fundo alternado com <.text_link href="#" color="primary">um link</.text_link>.</p>
              <p class="text-base-content/70">Texto secundário, a 70%.</p>
            </div>
            <div class="rounded-box bg-neutral p-3 text-sm text-neutral-content">
              Rodapé em neutral
            </div>
          </div>
        </.canvas>
      </div>
    </div>
    """
  end

  attr :token, :string, required: true
  attr :name, :string, required: true
  attr :theme, :map, required: true
  attr :contrasts, :list, required: true
  attr :ratings, :list, required: true

  # one color: the swatch that edits it, the one of its text, the class and the WCAG levels
  defp tile(assigns) do
    {background, text} = read_with(assigns.token)

    # the swatch of the text color is painted as the text on its background
    {fill, ink} =
      if assigns.token == "base-content", do: {text, background}, else: {background, text}

    assigns =
      assign(assigns,
        content?: (assigns.token <> "-content") in Theme.colors(),
        style:
          "background-color: #{assigns.theme.vars["--color-" <> fill]}; " <>
            "color: #{assigns.theme.vars["--color-" <> ink]}",
        hex: Theme.hex(assigns.theme, assigns.token),
        class:
          if(assigns.token == "base-content",
            do: "text-base-content",
            else: "bg-" <> assigns.token
          )
      )

    ~H"""
    <div class="relative">
      <button
        type="button"
        id={"swatch-#{@token}"}
        phx-click="pick"
        phx-value-color={@token}
        aria-label={"Editar #{@name} (#{@token}), #{@hex}"}
        class="flex h-16 w-full cursor-pointer flex-col justify-between rounded-box border border-base-content/15 p-2 text-left forced-color-adjust-none hover:ring-2 hover:ring-base-content/30"
        style={@style}
      >
        <span class="text-xs font-semibold">{@name}</span>
        <span class="font-mono text-xs uppercase" translate="no">{@hex}</span>
      </button>
      <button
        :if={@content?}
        type="button"
        id={"swatch-#{@token}-content"}
        phx-click="pick"
        phx-value-color={@token <> "-content"}
        aria-label={"Editar o texto sobre #{@name} (#{@token}-content)"}
        title={"Cor do texto sobre #{@token}"}
        class="absolute right-1 top-1 grid size-7 cursor-pointer place-items-center rounded-field border border-current text-xs font-bold pointer-coarse:size-9"
        style={@style}
      >
        Aa
      </button>
    </div>
    <div class="mt-1.5">
      <.copy value={@class} text={@token} />
    </div>
    <dl class="mt-1.5 space-y-1">
      <div
        :for={{label, ratio} <- @ratings}
        class="flex flex-wrap items-center justify-between gap-x-1 text-xs"
      >
        <dt class="text-base-content/70">{label}</dt>
        <dd class="ml-auto flex items-center gap-1">
          <span class="tabular-nums text-base-content/70">{compact_ratio(ratio)}</span>
          <.level ratio={ratio} />
        </dd>
      </div>
    </dl>
    <div :if={failing?(@contrasts, @token)} class="mt-1 space-y-1">
      <Editor.verdict color={@token} theme={@theme} contrasts={@contrasts} />
    </div>
    """
  end

  # the text and the background read together with a color
  defp read_with("base-content"), do: {"base-100", "base-content"}
  defp read_with("base-" <> _ = token), do: {token, "base-content"}
  defp read_with(token), do: {token, token <> "-content"}

  # what is read with a color, each with its contrast
  defp ratings(contrasts, "base-content") do
    [
      {"Nos fundos", worst(contrasts, "base-content", 1.0)},
      {"A 70%", worst(contrasts, "base-content", 0.7)}
    ]
  end

  defp ratings(contrasts, "base-" <> _ = token),
    do: [{"Texto", ratio(contrasts, "base-content", token)}]

  defp ratings(contrasts, token) do
    on_color = [{"Como fundo", ratio(contrasts, token <> "-content", token)}]

    if token in Theme.as_text_colors(),
      do: on_color ++ [{"Como texto", ratio(contrasts, token, "base-100")}],
      else: on_color
  end

  # below 4.5:1, a use that is only recommended is one the color does not have: nothing to say.
  # The error color is always painted as text
  defp shown?("error", _rating), do: true
  defp shown?(_token, {label, ratio}) when label in ["Como texto", "A 70%"], do: ratio >= 4.5
  defp shown?(_token, _rating), do: true

  defp ratio(contrasts, text, background) do
    Enum.find(contrasts, &(&1.text == text and &1.background == background)).ratio
  end

  defp worst(contrasts, text, opacity) do
    contrasts
    |> Enum.filter(&(&1.text == text and &1.opacity == opacity))
    |> Enum.map(& &1.ratio)
    |> Enum.min()
  end

  # one sentence about every level on the page
  defp summary(ratings) do
    ratios = for {_token, list} <- ratings, {_label, ratio} <- list, do: ratio
    failing = Enum.count(ratios, &(&1 < 4.5))
    best = Enum.count(ratios, &(&1 >= 7))

    text =
      case failing do
        0 ->
          "Todas as #{length(ratios)} combinações passam no nível AA; #{best} chegam ao AAA."

        1 ->
          "1 das #{length(ratios)} combinações não passa no nível AA para texto normal."

        _ ->
          "#{failing} das #{length(ratios)} combinações não passam no nível AA para texto normal."
      end

    %{failing?: failing > 0, text: text}
  end

  attr :ratio, :float, required: true

  # WCAG 2.2: 1.4.3 (AA) and 1.4.6 (AAA) for normal text; large text asks for less. The exact
  # ratio is compared, so 4.499 does not pass
  defp level(assigns) do
    {label, color, variant} = level_of(assigns.ratio)
    assigns = assign(assigns, label: label, color: color, variant: variant)

    ~H"""
    <span class="shrink-0 whitespace-nowrap">
      <.badge color={@color} variant={@variant} size="xs">{@label}</.badge>
    </span>
    """
  end

  defp level_of(ratio) when ratio >= 7, do: {"AAA", "success", "solid"}
  defp level_of(ratio) when ratio >= 4.5, do: {"AA", "success", "soft"}
  defp level_of(ratio) when ratio >= 3, do: {"Só grande", "warning", "soft"}
  defp level_of(_ratio), do: {"Não passa", "error", "solid"}

  # the pairs the generator offers to fix for a color
  defp failing?(contrasts, token) do
    Enum.any?(contrasts, fn pair ->
      pair.required and not pair.pass and
        if token == "base-content",
          do: pair.required and pair.text == "base-content",
          else:
            (pair.required and pair.text == token <> "-content") or
              (pair.text == token and Theme.as_text?(pair))
    end)
  end

  # rounded down, so a pair below the minimum never reads as passing; "21:1", not "21,0:1"
  defp compact_ratio(ratio) do
    ratio
    |> Float.floor(1)
    |> :erlang.float_to_binary(decimals: 1)
    |> String.trim_trailing(".0")
    |> Color.localized()
    |> Kernel.<>(":1")
  end

  attr :model, :map, required: true
  attr :theme, :map, required: true
  attr :all_themes, :boolean, required: true

  def shape(assigns) do
    assigns = assign(assigns, radii: @radii, sizes: @sizes, spacing: @spacing)

    ~H"""
    <.heading
      title="Forma e espaço"
      description="Escolha o raio de cada tipo de elemento, a borda, o relevo e a altura dos controles."
    >
      <:actions>
        <label
          :if={length(@model.themes) > 1}
          class="flex min-h-8 cursor-pointer items-center gap-2 text-sm"
        >
          <input
            type="checkbox"
            id="shape-all"
            class="toggle toggle-sm"
            checked={@all_themes}
            phx-click="toggle-shape-all"
          /> Aplicar a todos os temas
        </label>
      </:actions>
    </.heading>

    <ul class="grid gap-6 md:grid-cols-3">
      <li :for={{variable, name, class, used_by} <- @radii} id={"card-#{variable}"} class="min-w-0">
        <.canvas
          model={@model}
          theme={@theme}
          surface="bg-base-200"
          class="flex h-44 items-center justify-center p-4"
        >
          <.radius_demo variable={variable} />
        </.canvas>
        <div class="mt-2 flex items-center justify-between gap-2">
          <h2 class="text-sm font-bold">{name}</h2>
          <.copy value={class} />
        </div>
        <p class="text-xs text-base-content/70">{used_by}</p>
        <.segmented
          label={"Raio: #{name}"}
          name={variable}
          value={@theme.vars["--" <> variable]}
          options={
            for option <- Theme.options(variable),
                do: {option, pixels(option, @model.typography.base)}
          }
        />
      </li>
    </ul>

    <h2 class="mt-10 text-base font-bold">Borda, relevo e tamanhos</h2>
    <div class="mt-3 grid gap-6 xl:grid-cols-2">
      <div class="space-y-4">
        <div>
          <p class="text-sm font-semibold">Espessura da borda</p>
          <.segmented
            label="Espessura da borda"
            name="border"
            value={@theme.vars["--border"]}
            options={for option <- Theme.options("border"), do: {option, Color.localized(option)}}
          />
        </div>
        <div :for={{variable, label, factor} <- @sizes}>
          <p class="text-sm font-semibold">{label}</p>
          <.segmented
            label={label}
            name={variable}
            value={@theme.vars["--" <> variable]}
            options={
              for option <- Theme.options(variable),
                  do: {option, pixels(option, @model.typography.base * factor)}
            }
          />
        </div>
        <div class="flex flex-wrap gap-6">
          <label
            :for={{variable, label} <- [{"depth", "Relevo"}, {"noise", "Textura"}]}
            class="flex min-h-8 cursor-pointer items-center gap-2 text-sm"
          >
            <input
              type="checkbox"
              id={"effect-#{variable}"}
              class="toggle toggle-sm"
              checked={@theme.vars["--" <> variable] == "1"}
              phx-click="shape"
              phx-value-name={variable}
              phx-value-option={if @theme.vars["--" <> variable] == "1", do: "0", else: "1"}
            /> {label}
          </label>
        </div>
      </div>

      <.canvas model={@model} theme={@theme} id="shape-preview" class="self-start p-5">
        <div class="space-y-3">
          <.input id="shape-name" name="shape_name" value="Ana Souza" label="Cliente" />
          <.input
            id="shape-plan"
            name="shape_plan"
            type="select"
            value="m"
            label="Plano"
            options={[{"Mensal", "m"}, {"Anual", "a"}]}
          />
          <.input
            id="shape-news"
            name="shape_news"
            type="checkbox"
            label="Avisar por e-mail"
            checked
          />
          <div class="flex flex-wrap gap-2">
            <.button variant="primary">Salvar</.button>
            <.button>Cancelar</.button>
          </div>
        </div>
      </.canvas>
    </div>

    <h2 class="mt-10 text-base font-bold">Sombras e espaçamento</h2>
    <p class="mt-1 text-sm text-base-content/70">
      Fixos: use só estas medidas. O número do espaçamento vale para p-, m- e gap-.
    </p>
    <div class="mt-3 grid gap-6 xl:grid-cols-2">
      <.canvas
        model={@model}
        theme={@theme}
        surface="bg-base-200"
        class="self-start p-5"
      >
        <ul class="grid gap-4 sm:grid-cols-3">
          <li class="rounded-box border border-base-300 bg-base-100 p-3">
            <p class="mb-2 text-sm font-semibold">Borda</p>
            <.copy value="border border-base-300" text="border" />
          </li>
          <li class="rounded-box bg-base-100 p-3 shadow-sm">
            <p class="mb-2 text-sm font-semibold">Menus</p>
            <.copy value="shadow-sm" />
          </li>
          <li class="rounded-box bg-base-100 p-3 shadow-md">
            <p class="mb-2 text-sm font-semibold">Modais</p>
            <.copy value="shadow-md" />
          </li>
        </ul>
      </.canvas>
      <ul class="space-y-1.5">
        <li :for={{step, width} <- @spacing} class="flex items-center gap-4">
          <span class="w-8 font-mono text-xs">{step}</span>
          <span class="w-14 text-xs tabular-nums text-base-content/70">
            {String.to_integer(step) * 4} px
          </span>
          <span class={["h-3 rounded-selector bg-primary", width]} aria-hidden="true"></span>
        </li>
      </ul>
    </div>
    """
  end

  attr :variable, :string, required: true

  defp radius_demo(%{variable: "radius-box"} = assigns) do
    ~H"""
    <.card title="Pedido 1042" class="w-full max-w-56 border-base-300 shadow-sm">
      3 itens, R$ 249,90
    </.card>
    """
  end

  defp radius_demo(%{variable: "radius-field"} = assigns) do
    ~H"""
    <div class="w-full max-w-56 space-y-2">
      <input class="input w-full" placeholder="Cliente…" aria-label="Cliente" />
      <div class="grid"><.button variant="primary">Salvar</.button></div>
    </div>
    """
  end

  defp radius_demo(assigns) do
    ~H"""
    <div class="flex flex-wrap items-center justify-center gap-4">
      <input type="checkbox" checked class="checkbox checkbox-primary" aria-label="Marcado" />
      <input type="checkbox" checked class="toggle toggle-primary" aria-label="Ligado" />
      <.badge color="primary">Novo</.badge>
    </div>
    """
  end

  attr :label, :string, required: true
  attr :name, :string, required: true
  attr :value, :string, required: true
  attr :options, :list, required: true, doc: "the value and the text of each option"

  # every option in sight, the current one pressed
  defp segmented(assigns) do
    ~H"""
    <div role="group" aria-label={@label} class="join mt-1.5 flex w-full max-w-md">
      <button
        :for={{option, text} <- @options}
        type="button"
        id={"#{@name}-#{option}"}
        phx-click="shape"
        phx-value-name={@name}
        phx-value-option={option}
        aria-pressed={to_string(option == @value)}
        class={[
          "btn btn-sm join-item min-w-0 flex-1 px-1 tabular-nums",
          option == @value && "btn-neutral"
        ]}
      >
        {text}
      </button>
    </div>
    """
  end

  attr :model, :map, required: true
  attr :logo, :string, default: nil, doc: "the URL of the logo being edited"
  attr :upload, :any, required: true

  def logo(assigns) do
    ~H"""
    <.heading
      title="Logo"
      description="Envie o arquivo pronto: ele não é alterado. Veja como fica sobre os fundos de cada tema."
    >
      <:actions><.copy value="<.logo />" /></:actions>
    </.heading>

    <div class="grid gap-6 xl:grid-cols-12">
      <div class="min-w-0 space-y-4 xl:col-span-4">
        <Editor.logo logo={@logo} upload={@upload} />
        <.link
          :if={@logo}
          id="use-logo-colors"
          patch={~p"/design-system?section=colors"}
          class="btn btn-sm btn-primary w-full"
        >
          <.icon name="lucide-palette" /> Ver cores a partir do logo
        </.link>
        <ul class="list-disc space-y-1 pl-5 text-xs text-base-content/70">
          <li>Use sempre o componente de logo do projeto.</li>
          <li>Não recolorir, esticar nem recortar.</li>
          <li>Confira a leitura nos temas claros e escuros.</li>
        </ul>
      </div>

      <ul class="grid min-w-0 content-start gap-4 md:grid-cols-2 xl:col-span-8">
        <li :for={theme <- @model.themes} class="min-w-0">
          <h2 class="mb-1.5 text-xs font-semibold text-base-content/70">Tema {theme.name}</h2>
          <.canvas
            model={@model}
            theme={theme}
            id={"logo-on-#{theme.name}"}
            class="overflow-hidden"
          >
            <div class="flex items-center justify-between gap-2 border-b border-base-300 p-3">
              <Brand.logo src={@logo} class="h-8" />
              <.button size="sm" variant="primary">Entrar</.button>
            </div>
            <div class="flex justify-center bg-base-200 p-8">
              <Brand.logo src={@logo} class="h-14" />
            </div>
            <div class="flex justify-center bg-neutral p-6 text-neutral-content">
              <Brand.logo src={@logo} class="h-8" />
            </div>
          </.canvas>
        </li>
      </ul>
    </div>
    """
  end

  attr :model, :map, required: true
  attr :theme, :map, required: true

  def icons(assigns) do
    assigns = assign(assigns, icons: @icons)

    ~H"""
    <.heading
      title="Ícones"
      description="Lucide, com o nome completo. Clique para copiar. Ícone sem texto ao lado precisa de nome acessível."
    />
    <.canvas model={@model} theme={@theme} class="p-5">
      <ul class="grid grid-cols-3 gap-2 sm:grid-cols-4 md:grid-cols-6 xl:grid-cols-8">
        <li :for={icon <- @icons}>
          <button
            type="button"
            data-copy={"<.icon name=\"#{icon}\" />"}
            aria-label={"Copiar o ícone #{icon}"}
            class="flex h-20 w-full cursor-pointer flex-col items-center justify-center gap-2 rounded-box border border-base-300 px-1 hover:bg-base-200"
          >
            <.icon name={icon} class="size-6" />
            <span class="max-w-full truncate text-xs text-base-content/70">
              {String.replace_prefix(icon, "lucide-", "")}
            </span>
          </button>
        </li>
      </ul>
      <div class="mt-5 flex flex-wrap items-center gap-6 text-sm">
        <span class="flex items-center gap-2"><.icon name="lucide-bell" /> size-4, em botões</span>
        <span class="flex items-center gap-2">
          <.icon name="lucide-bell" class="size-5" /> size-5, em alertas
        </span>
        <span class="flex items-center gap-2">
          <.icon name="lucide-bell" class="size-10" /> size-10, em estados vazios
        </span>
      </div>
    </.canvas>
    """
  end

  # a size in rem, as a number or as the CSS text, in pixels of the base
  defp pixels(rem, base) when is_binary(rem) do
    {number, "rem"} = Float.parse(rem)
    pixels(number, base)
  end

  defp pixels(rem, base), do: Color.localized(Color.number(rem * base, 1)) <> " px"
end
