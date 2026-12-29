defmodule __APP_WEB_MODULE__.DesignSystem.Typography do
  @moduledoc """
  The section of the typography: the font of each use, where new fonts come from and the sizes,
  next to a sample of a screen. The controls send the events of the `/design-system` generator;
  choosing a Google font that is not in the project yet asks for confirmation first.
  """
  use __APP_WEB_MODULE__, :html

  import __APP_WEB_MODULE__.DesignSystem.Kit

  alias __APP_WEB_MODULE__.DesignSystem.Color
  alias __APP_WEB_MODULE__.DesignSystem.Editor
  alias __APP_WEB_MODULE__.DesignSystem.Fonts
  alias __APP_WEB_MODULE__.DesignSystem.TypeScale

  # where each fixed use shows, in the words of whoever chooses the font
  @places %{
    "sans" => "Parágrafos, campos, botões e tabelas",
    "display" => "Títulos de página e de seção",
    "mono" => "Códigos e valores que precisam alinhar"
  }

  @system_labels %{
    "System sans" => "Sem serifa do sistema",
    "System serif" => "Com serifa do sistema",
    "System mono" => "Monoespaçada do sistema"
  }

  @scales [
    {"1.125", "Discreto"},
    {"tailwind", "Padrão"},
    {"1.2", "Equilibrado"},
    {"1.25", "Marcante"},
    {"1.333", "Dramático"}
  ]

  # what a Google font chosen in the list brings: the text, medium and the two bold weights
  @weights ~w(400 500 600 700)

  # written in full so Tailwind generates the classes
  @size_classes %{
    "xs" => "text-xs",
    "sm" => "text-sm",
    "base" => "text-base",
    "lg" => "text-lg",
    "xl" => "text-xl",
    "2xl" => "text-2xl",
    "3xl" => "text-3xl",
    "4xl" => "text-4xl",
    "5xl" => "text-5xl",
    "6xl" => "text-6xl"
  }

  @doc "The weights downloaded for a font chosen in the list of a use."
  def weights, do: @weights

  attr :model, :map, required: true
  attr :theme, :map, required: true
  attr :zoom, :float, required: true
  attr :upload, :any, required: true
  attr :error, :string, default: nil
  attr :downloading, :boolean, required: true
  attr :choice, :any, default: nil, doc: "`{use, family}` of a Google font to be confirmed"
  attr :applying, :any, default: nil, doc: "`{use, family}` of a Google font on its way"

  def typography(assigns) do
    typography = assigns.model.typography

    assigns =
      assign(assigns,
        fonts: assigns.model.fonts,
        steps: TypeScale.steps(typography),
        classes: @size_classes,
        custom: Enum.reject(assigns.model.fonts.roles, &(&1.token in Fonts.fixed_tokens()))
      )

    ~H"""
    <.heading
      title="Tipografia"
      description="Escolha a fonte de cada uso e ajuste os tamanhos. O resultado aparece ao lado e vale para todos os temas."
    />

    <div class="grid gap-8 xl:grid-cols-12">
      <div class="min-w-0 space-y-8 xl:col-span-7">
        <.uses
          fonts={@fonts}
          error={@error}
          downloading={@downloading}
          choice={@choice}
          applying={@applying}
        />
        <.sizes typography={@model.typography} />
        <.library fonts={@fonts} upload={@upload} downloading={@downloading} />
      </div>

      <div class="min-w-0 xl:sticky xl:top-4 xl:col-span-5 xl:self-start">
        <h2 class="mb-2 text-base font-bold">Como fica</h2>
        <.canvas model={@model} theme={@theme} zoom={@zoom} id="type-preview" class="p-5">
          <p class="font-display text-3xl font-bold text-balance">Pedidos de dezembro</p>
          <p class="mt-1 text-lg text-base-content/70">128 pedidos, 3 devoluções</p>
          <p class="mt-4 text-base text-pretty">
            Confira o que ainda precisa sair hoje. Os pedidos pagos até as 14&nbsp;h seguem no
            mesmo dia.
          </p>

          <p class="mt-5 font-display text-xl font-bold">Últimos pedidos</p>
          <ul class="mt-2 divide-y divide-base-300 text-sm">
            <li
              :for={
                {code, name, value} <- [
                  {"PED-0128", "Marina Alves", "R$ 249,90"},
                  {"PED-0127", "João Conceição", "R$ 1.080,00"}
                ]
              }
              class="flex items-center gap-3 py-2"
            >
              <span class="font-mono text-xs" translate="no">{code}</span>
              <span class="min-w-0 flex-1 truncate">{name}</span>
              <span class="tabular-nums">{value}</span>
            </li>
          </ul>

          <div class="mt-3 flex flex-wrap gap-2">
            <.button size="sm" variant="primary">Novo pedido</.button>
            <.button size="sm">Exportar</.button>
          </div>

          <p
            :for={role <- @custom}
            class="mt-4 text-2xl"
            style={"font-family: var(--font-#{role.token})"}
          >
            Exemplo de {Fonts.label(role.token)}
          </p>

          <p class="mt-4 border-t border-base-300 pt-3 text-xs text-base-content/70">
            Acentos e números: ÁÂÃÀÇÉÊÍÓÔÕÚ áâãàçéêíóôõú 0123456789
          </p>
        </.canvas>
      </div>
    </div>

    <h2 class="mt-10 mb-1 text-base font-bold">Escala completa</h2>
    <p class="mb-2 text-sm text-base-content/70">
      A classe de cada tamanho e quanto ele mede com os ajustes acima.
    </p>
    <.canvas model={@model} theme={@theme} zoom={@zoom} id="type-scale" class="px-4">
      <ul class="divide-y divide-base-300">
        <li :for={step <- Enum.reverse(@steps)} class="flex items-center gap-3 py-2">
          <span class="w-24 shrink-0"><.copy value={@classes[step.name]} /></span>
          <span class="w-12 shrink-0 text-xs tabular-nums text-base-content/70">
            {pixels(step.size, @model.typography.base)}
          </span>
          <span class={[
            "min-w-0 flex-1 truncate",
            @classes[step.name],
            step.heading? && "font-display font-bold"
          ]}>
            Entregas da semana
          </span>
        </li>
      </ul>
    </.canvas>
    """
  end

  # the order of the screen only: the files of the design system keep the text first
  defp titles_first(roles), do: Enum.sort_by(roles, &(&1.token != "display"))

  attr :fonts, :map, required: true
  attr :error, :string, default: nil
  attr :downloading, :boolean, required: true
  attr :choice, :any, default: nil
  attr :applying, :any, default: nil

  # one row per use: what it looks like, where it shows and the font
  defp uses(assigns) do
    ~H"""
    <section aria-labelledby="font-uses">
      <h2 id="font-uses" class="text-base font-bold">Fonte de cada uso</h2>
      <p class="mb-3 text-sm text-base-content/70">
        Escolha na lista. As do Google Fonts são baixadas para o projeto.
      </p>

      <ul class="divide-y divide-base-300 rounded-box border border-base-300">
        <li :for={role <- titles_first(@fonts.roles)} id={"use-#{role.token}"}>
          <.use_row
            role={role}
            fonts={@fonts}
            downloading={@downloading}
            choice={pending(@choice, role.token)}
            applying={pending(@applying, role.token)}
          />
        </li>
      </ul>

      <details
        id="more-uses"
        class="mt-2"
        open={@error != nil}
        phx-mounted={JS.ignore_attributes(["open"])}
      >
        <summary class="flex min-h-8 w-fit cursor-pointer items-center gap-2 text-sm pointer-coarse:min-h-11">
          <.icon name="lucide-plus" class="size-4" /> Criar outro uso (ex.: assinatura)
        </summary>
        <form id="add-role" phx-submit="add-role" class="join mt-2 w-full max-w-sm">
          <input
            id="add-role-name"
            name="name"
            aria-label="Nome do novo uso de fonte"
            placeholder="Ex.: Assinatura…"
            autocomplete="off"
            class="input input-sm join-item w-full min-w-0"
          />
          <button type="submit" class="btn btn-sm join-item">Criar</button>
        </form>
        <p
          :if={@error}
          id="role-error"
          role="alert"
          phx-mounted={JS.focus(to: "#add-role-name")}
          class="mt-1 text-xs text-error"
        >
          {@error}
        </p>
      </details>
    </section>
    """
  end

  attr :role, :map, required: true
  attr :fonts, :map, required: true
  attr :downloading, :boolean, required: true
  attr :choice, :string, default: nil, doc: "the Google family waiting for confirmation"
  attr :applying, :string, default: nil, doc: "the Google family being downloaded"

  defp use_row(assigns) do
    %{role: role, fonts: fonts, choice: choice} = assigns

    assigns =
      assign(assigns,
        options: options(fonts),
        selected: if(choice, do: "google:" <> choice, else: role.family),
        stack: Fonts.stack(role.family, role.token),
        fixed?: role.token in Fonts.fixed_tokens(),
        place: Map.get(@places, role.token, "Uso criado por você")
      )

    ~H"""
    <form
      id={"role-#{@role.token}"}
      phx-change="role"
      phx-submit="role"
      class="flex gap-4 p-4"
    >
      <input type="hidden" name="token" value={@role.token} />
      <span
        aria-hidden="true"
        class={[
          "grid size-14 shrink-0 place-items-center rounded-box bg-base-200 text-3xl sm:size-16",
          @role.token == "display" && "font-bold"
        ]}
        style={"font-family: #{@stack}"}
      >
        Aa
      </span>

      <div class="min-w-0 flex-1">
        <div class="flex flex-wrap items-center justify-between gap-x-2">
          <label for={"role-#{@role.token}-family"} class="text-sm font-bold">
            {Fonts.label(@role.token)}
          </label>
          <span class="flex items-center gap-1">
            <.copy value={"font-" <> @role.token} />
            <button
              :if={not @fixed?}
              type="button"
              id={"remove-role-#{@role.token}"}
              phx-click="remove-role"
              phx-value-token={@role.token}
              data-next="add-role-name"
              aria-label={"Remover o uso #{Fonts.label(@role.token)}"}
              class="btn btn-ghost btn-xs btn-square"
            >
              <.icon name="lucide-trash" class="size-3.5" />
            </button>
          </span>
        </div>
        <p class="text-xs text-base-content/70">{@place}</p>

        <select
          id={"role-#{@role.token}-family"}
          name="family"
          data-sync={@selected}
          class="select select-sm mt-2 w-full"
        >
          <optgroup
            :for={{group, families, google?} <- @options}
            label={group}
            disabled={google? and @downloading and !@choice}
          >
            <option
              :for={{label, value} <- families}
              value={value}
              selected={value == @selected}
            >
              {label}
            </option>
          </optgroup>
        </select>

        <Editor.weight_note token={@role.token} family={Fonts.family(@fonts, @role.family)} />

        <div
          :if={@choice}
          id={"google-choice-#{@role.token}"}
          class="mt-2 flex flex-wrap items-center gap-2 rounded-field bg-base-200 p-2"
        >
          <p class="min-w-0 flex-1 basis-40 text-xs">
            <strong>{@choice}</strong> ainda não está no projeto.
          </p>
          <button
            type="button"
            id={"use-google-#{@role.token}"}
            phx-click="use-google-font"
            data-next={"role-#{@role.token}-family"}
            disabled={@downloading}
            class="btn btn-primary btn-xs h-auto min-h-7"
          >
            <.icon name="lucide-download" class="size-3.5" /> Baixar e aplicar
          </button>
          <button
            type="button"
            phx-click="cancel-google-font"
            data-next={"role-#{@role.token}-family"}
            class="btn btn-ghost btn-xs h-auto min-h-7"
          >
            Cancelar
          </button>
        </div>

        <p :if={@applying} aria-live="polite" class="mt-2 flex items-center gap-2 text-xs">
          <span class="loading loading-spinner loading-xs" aria-hidden="true"></span>
          Baixando {@applying}…
        </p>

        <details
          id={"role-#{@role.token}-ai"}
          class="mt-1"
          phx-mounted={JS.ignore_attributes(["open"])}
        >
          <summary class="flex min-h-7 w-fit cursor-pointer items-center gap-1.5 text-xs text-base-content/70 pointer-coarse:min-h-11">
            <.icon name="lucide-bot" class="size-3.5" /> Instrução para a IA
          </summary>
          <label for={"role-#{@role.token}-usage"} class="sr-only">
            Quando a IA deve usar {Fonts.label(@role.token)}
          </label>
          <textarea
            id={"role-#{@role.token}-usage"}
            name="usage"
            autocomplete="off"
            rows="2"
            phx-debounce="500"
            class="textarea textarea-sm mt-1 w-full"
          >{@role.usage}</textarea>
          <p class="text-xs text-base-content/70">Vai para o design/DESIGN.md ao salvar.</p>
        </details>
      </div>
    </form>
    """
  end

  attr :typography, :map, required: true

  defp sizes(assigns) do
    default = TypeScale.default()

    assigns =
      assign(assigns,
        default: default,
        changed?: assigns.typography != default,
        bases: TypeScale.options(:base),
        scales:
          for {value, label} <- @scales do
            {value, label, title_size(assigns.typography, value)}
          end
      )

    ~H"""
    <section aria-labelledby="type-sizes">
      <div class="flex flex-wrap items-center justify-between gap-2">
        <h2 id="type-sizes" class="text-base font-bold">Tamanhos e espaçamento</h2>
        <button
          type="button"
          id="reset-typography"
          phx-click="typography"
          phx-value-base={@default.base}
          phx-value-scale={@default.scale}
          phx-value-line_height={Color.number(@default.line_height, 3)}
          phx-value-tracking={Color.number(@default.tracking, 3)}
          disabled={not @changed?}
          class="btn btn-ghost btn-xs h-auto min-h-7"
        >
          <.icon name="lucide-rotate-ccw" class="size-3.5" /> Voltar ao padrão
        </button>
      </div>

      <form
        id="typography"
        phx-change="typography"
        phx-submit="typography"
        class="mt-2 space-y-5 rounded-box border border-base-300 p-4"
      >
        <fieldset>
          <legend class="text-sm font-semibold">Tamanho do texto</legend>
          <p class="mb-2 text-xs text-base-content/70">
            O do texto corrido; o resto acompanha. 16&nbsp;px é o recomendado.
          </p>
          <div class="join">
            <input
              :for={base <- @bases}
              type="radio"
              name="base"
              id={"base-#{base}"}
              value={base}
              checked={base == @typography.base}
              class="btn btn-sm join-item"
              aria-label={"#{base} px"}
            />
          </div>
        </fieldset>

        <fieldset>
          <legend class="text-sm font-semibold">Destaque dos títulos</legend>
          <p class="mb-2 text-xs text-base-content/70">
            Quanto os títulos crescem em relação ao texto.
          </p>
          <div class="grid grid-cols-2 gap-2 sm:grid-cols-5">
            <label
              :for={{value, label, size} <- @scales}
              class="cursor-pointer rounded-field border border-base-300 p-2 text-center has-checked:border-base-content has-checked:bg-base-200 has-focus-visible:outline-2 has-focus-visible:outline-offset-2 hover:bg-base-200"
            >
              <input
                type="radio"
                name="scale"
                id={"scale-#{String.replace(value, ".", "-")}"}
                value={value}
                checked={value == @typography.scale}
                class="sr-only"
              />
              <span class="block text-xs font-semibold">{label}</span>
              <span class="block text-xs tabular-nums text-base-content/70">título {size}</span>
            </label>
          </div>
        </fieldset>

        <.slider
          id="line-height"
          name="line_height"
          label="Espaço entre linhas"
          value={Color.number(@typography.line_height, 3)}
          shown={two_decimals(@typography.line_height)}
          range={TypeScale.options(:line_height)}
          ends={{"Apertado", "Arejado"}}
        />
        <.slider
          id="tracking"
          name="tracking"
          label="Espaço entre letras dos títulos"
          value={Color.number(@typography.tracking, 3)}
          shown={Color.localized(Color.number(@typography.tracking, 3)) <> " em"}
          range={TypeScale.options(:tracking)}
          ends={{"Juntas", "Soltas"}}
        />
      </form>
    </section>
    """
  end

  attr :id, :string, required: true
  attr :name, :string, required: true
  attr :label, :string, required: true
  attr :value, :string, required: true
  attr :shown, :string, required: true, doc: "the value as the page writes it"
  attr :range, :list, required: true, doc: "the values allowed, evenly spaced and in order"
  attr :ends, :any, required: true, doc: "what the two ends look like"

  defp slider(assigns) do
    [first, second | _] = assigns.range

    assigns =
      assign(assigns,
        min: Color.number(first, 3),
        max: Color.number(List.last(assigns.range), 3),
        step: Color.number(second - first, 3)
      )

    ~H"""
    <div>
      <div class="flex items-baseline justify-between gap-2">
        <label for={@id} class="text-sm font-semibold">{@label}</label>
        <span id={"#{@id}-value"} class="text-xs tabular-nums">{@shown}</span>
      </div>
      <input
        type="range"
        id={@id}
        name={@name}
        min={@min}
        max={@max}
        step={@step}
        value={@value}
        data-sync={@value}
        phx-debounce="150"
        aria-valuetext={@shown}
        class="range range-xs mt-1 w-full"
      />
      <div class="flex justify-between text-xs text-base-content/70" aria-hidden="true">
        <span>{elem(@ends, 0)}</span>
        <span>{elem(@ends, 1)}</span>
      </div>
    </div>
    """
  end

  attr :fonts, :map, required: true
  attr :upload, :any, required: true
  attr :downloading, :boolean, required: true

  # the fonts the project has, and the two ways of adding one that is not in the list
  defp library(assigns) do
    assigns =
      assign(assigns, count: length(Enum.flat_map(assigns.fonts.families, & &1.faces)))

    ~H"""
    <section aria-labelledby="font-library">
      <h2 id="font-library" class="text-base font-bold">Fontes do projeto</h2>
      <p class="mb-3 text-sm text-base-content/70">
        Para uma família que não está na lista, ou um arquivo seu.
      </p>

      <ul
        :if={@fonts.families != []}
        class="mb-3 divide-y divide-base-300 rounded-box border border-base-300"
      >
        <li
          :for={family <- @fonts.families}
          class="flex flex-wrap items-baseline justify-between gap-x-3 px-4 py-2"
        >
          <span class="text-sm font-semibold" translate="no">{family.name}</span>
          <span class="text-xs tabular-nums text-base-content/70">
            Pesos {weights_of(family)}{if family.source == "google", do: " · Google Fonts"}
          </span>
        </li>
      </ul>

      <div class="grid gap-4 sm:grid-cols-2">
        <form
          id="google-font"
          phx-submit="google"
          phx-auto-recover="ignore"
          class="space-y-2 rounded-box border border-base-300 p-4"
        >
          <label for="google-family" class="block text-sm font-semibold">
            Pelo nome no Google Fonts
          </label>
          <input
            id="google-family"
            name="family"
            list="google-families"
            required
            placeholder="Ex.: Oswald…"
            autocomplete="off"
            spellcheck="false"
            class="input input-sm w-full"
          />
          <datalist id="google-families">
            <option :for={family <- Fonts.suggestions()} value={family}></option>
          </datalist>
          <details id="google-options" phx-mounted={JS.ignore_attributes(["open"])}>
            <summary class="flex min-h-7 w-fit cursor-pointer items-center gap-1.5 text-xs text-base-content/70 pointer-coarse:min-h-11">
              <.icon name="lucide-settings-2" class="size-3.5" /> Pesos e itálico
            </summary>
            <fieldset>
              <legend class="sr-only">Pesos</legend>
              <div class="flex flex-wrap gap-x-3">
                <label
                  :for={weight <- Fonts.weight_options()}
                  class="flex min-h-6 items-center gap-1 pointer-coarse:min-h-11 pointer-coarse:min-w-11"
                >
                  <input
                    type="checkbox"
                    name="weights[]"
                    value={weight}
                    checked={"#{weight}" in weights()}
                    class="checkbox checkbox-xs"
                  />
                  <span class="text-xs">{weight}</span>
                </label>
              </div>
            </fieldset>
            <label class="flex min-h-6 items-center gap-2 text-xs pointer-coarse:min-h-11">
              <input type="checkbox" name="italic" value="true" class="checkbox checkbox-xs" />
              Incluir itálico
            </label>
          </details>
          <button type="submit" disabled={@downloading} class="btn btn-sm btn-block">
            <span :if={@downloading} class="loading loading-spinner loading-xs"></span>
            {if @downloading, do: "Baixando…", else: "Baixar"}
          </button>
        </form>

        <form
          id="font-upload"
          phx-change="validate-upload"
          phx-submit="validate-upload"
          class="space-y-2 rounded-box border border-base-300 p-4"
        >
          <p class="text-sm font-semibold">Um arquivo seu</p>
          <Editor.drop_zone upload={@upload} label="Enviar WOFF2 ou TTF" />
          <p class="text-xs text-base-content/70">
            Até 5&nbsp;MB por arquivo, com licença para uso na web. O WOFF2 carrega mais rápido.
          </p>
        </form>
      </div>
      <Editor.upload_status upload={@upload} />

      <button
        type="button"
        id="manage-files"
        phx-click={JS.push_focus() |> JS.push("dialog", value: %{name: "files"})}
        class="btn btn-ghost btn-sm mt-2"
      >
        <.icon name="lucide-files" class="size-4" /> Gerenciar arquivos ({@count})
      </button>
    </section>
    """
  end

  # {group, [{label, value}], from Google?}
  defp options(fonts) do
    project = for family <- fonts.families, do: {family.name, family.name}
    system = for name <- Fonts.system_families(), do: {@system_labels[name] || name, name}

    google =
      for name <- Fonts.suggestions(),
          !Fonts.family(fonts, name),
          do: {name, "google:" <> name}

    Enum.reject(
      [
        {"Do projeto", project, false},
        {"Do sistema (nada para baixar)", system, false},
        {"Google Fonts (baixar)", google, true}
      ],
      &(elem(&1, 1) == [])
    )
  end

  defp pending({token, family}, token), do: family
  defp pending(_other, _token), do: nil

  # the size of a page title with a scale, to tell the options apart
  defp title_size(typography, scale) do
    step =
      %{typography | scale: scale}
      |> TypeScale.steps()
      |> Enum.find(&(&1.name == "3xl"))

    pixels(step.size, typography.base)
  end

  # a variable file holds a range of weights
  defp weights_of(family) do
    family.faces
    |> Enum.map(& &1.weight)
    |> Enum.uniq()
    |> Enum.sort_by(&(&1 |> String.split() |> hd() |> String.to_integer()))
    |> Enum.map_join(", ", &String.replace(&1, " ", " a "))
  end

  defp two_decimals(number),
    do: Color.localized(:erlang.float_to_binary(number / 1, decimals: 2))

  defp pixels(size, base), do: "#{round(size * base)} px"
end
