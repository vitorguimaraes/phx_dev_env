defmodule __APP_WEB_MODULE__.DesignSystem.Reference do
  @moduledoc """
  The reference sections: every component of the catalog and every screen pattern, painted with
  the theme being edited. The demos, the rules and the code are the ones of `/design-system`,
  the same source as `design/componentes/` and `design/padroes/`.
  """
  use __APP_WEB_MODULE__, :html

  import __APP_WEB_MODULE__.DesignSystem.Kit

  alias __APP_WEB_MODULE__.DesignSystem.Catalog
  alias __APP_WEB_MODULE__.DesignSystem.Documents
  alias __APP_WEB_MODULE__.DesignSystem.Gallery, as: Demos
  alias __APP_WEB_MODULE__.DesignSystem.Patterns
  alias __APP_WEB_MODULE__.DesignSystem.PreviewFrames
  alias __APP_WEB_MODULE__.DesignSystem.Screens
  alias __APP_WEB_MODULE__.DesignSystem.Toolbar

  # section of this page, group of the catalog, the principle of the group
  @groups [
    {"actions", "acoes",
     "Cada tela tem uma ação principal. As outras ficam mais discretas para que ela se destaque."},
    {"inputs", "entrada",
     "Rótulo sempre visível acima do campo. O exemplo dentro do campo ajuda, mas não o substitui."},
    {"data", "exibicao", "Mostre primeiro o que a pessoa procura: quem, em que estado e quanto."},
    {"feedback", "retorno",
     "Diga o que aconteceu e o que fazer agora. Nada some antes de dar tempo de ler."},
    {"navigation", "navegacao",
     "A pessoa precisa saber onde está e como voltar. O item atual recebe aria-current."},
    {"layout", "layout",
     "Espaço e alinhamento organizam a página; linhas e caixas, só quando preciso."},
    {"mockups", "mockups",
     "Molduras servem para apresentar o produto, fora das telas de trabalho."}
  ]

  @group_sections for {section, group, _} <- @groups, into: %{}, do: {group, section}

  def sections, do: Enum.map(@groups, &elem(&1, 0))

  attr :section, :string, required: true
  attr :model, :map, required: true
  attr :theme, :map, required: true
  attr :month, Date, required: true
  attr :selected_date, Date, required: true
  attr :page, :integer, required: true
  attr :upload, Phoenix.LiveView.UploadConfig, required: true, doc: "of the upload example"

  def components(assigns) do
    {_, group, description} = List.keyfind(@groups, assigns.section, 0)
    {_, title} = List.keyfind(Catalog.groups(), group, 0)

    assigns =
      assign(assigns,
        title: title,
        description: description,
        components: Catalog.group(group)
      )

    ~H"""
    <.heading title={@title} description={@description} />

    <nav aria-label="Componentes desta seção" class="mb-8 flex flex-wrap gap-1.5">
      <a :for={component <- @components} href={"#component-#{component.id}"} class="btn btn-xs">
        {component.title}
      </a>
    </nav>

    <div class="divide-y divide-base-300">
      <article
        :for={component <- @components}
        id={"component-#{component.id}"}
        aria-labelledby={"component-#{component.id}-title"}
        class="grid scroll-mt-4 gap-x-8 gap-y-4 py-10 first:pt-0 xl:grid-cols-[minmax(0,22rem)_minmax(0,1fr)] xl:grid-rows-[auto_1fr]"
      >
        <div class="min-w-0 space-y-2">
          <h2 id={"component-#{component.id}-title"} class="text-xl font-bold">
            {component.title}
            <code class="font-mono text-xs font-normal text-base-content/70" translate="no">
              {component.id}
            </code>
          </h2>
          <p class="text-sm text-pretty text-base-content/70">{inline_code(component.when)}</p>
          <p :if={component[:rule]} class="text-sm font-medium text-pretty">
            {inline_code(component.rule)}
          </p>
        </div>

        <.canvas
          model={@model}
          theme={@theme}
          class="min-w-0 self-start p-4 sm:p-6 xl:col-start-2 xl:row-span-2 xl:row-start-1"
        >
          <div class="space-y-3">
            <Demos.demo
              id={component.id}
              month={@month}
              selected_date={@selected_date}
              page={@page}
              upload={@upload}
            />
          </div>
        </.canvas>

        <div class="min-w-0 space-y-2">
          <div id={"code-#{component.id}"} class="rounded-box border border-base-300 bg-base-100">
            <pre
              translate="no"
              tabindex="0"
              aria-label={"Código: #{component.title}"}
              class="max-h-64 overflow-auto whitespace-pre-wrap break-words p-3 font-mono text-xs"
            ><code>{String.trim(component.example)}</code></pre>
            <div class="flex flex-wrap justify-end gap-1 border-t border-base-300 p-1">
              <button
                type="button"
                data-copy={component.example}
                data-copy-what="código"
                class="btn btn-ghost btn-xs"
              >
                <.icon name="lucide-copy" class="size-3" /> Copiar código
              </button>
              <button
                type="button"
                data-copy={Documents.component(component)}
                data-copy-what="referência"
                class="btn btn-ghost btn-xs"
              >
                <.icon name="lucide-bot" class="size-3" /> Copiar para a IA
              </button>
            </div>
          </div>

          <details
            id={"rules-#{component.id}"}
            class="group"
            phx-mounted={JS.ignore_attributes(["open"])}
          >
            <summary class="inline-flex min-h-8 cursor-pointer list-none items-center gap-1.5 text-sm font-semibold">
              <.icon name="lucide-chevron-right" class="size-4 group-open:rotate-90" />
              Quando não usar e teclado
            </summary>
            <dl class="mt-2 space-y-2 text-sm">
              <div :for={
                {term, text} <- [
                  {"Quando não usar", component.when_not},
                  {"Proibido", component.forbidden},
                  {"Estados", component.states},
                  {"Teclado", component.keyboard}
                ]
              }>
                <dt class="text-xs font-semibold">{term}</dt>
                <dd class="text-base-content/70">{inline_code(text)}</dd>
              </div>
            </dl>
            <p class="mt-2 text-xs text-base-content/70">
              Referência que a IA lê:
              <code class="break-all font-mono" translate="no">
                {Documents.component_path(component.id)}
              </code>
            </p>
          </details>
        </div>
      </article>
    </div>
    """
  end

  attr :screen, :string, required: true
  attr :variant, :string, required: true, doc: "nil on the screen of the pattern itself"
  attr :model, :map, required: true
  attr :theme, :map, required: true
  attr :links, :map, required: true, doc: "the address of each screen"
  attr :variant_links, :map, required: true, doc: "the address of each variant of the screen"
  attr :width, :string, required: true
  attr :compare, :boolean, required: true
  attr :connected, :boolean, required: true

  def screens(assigns) do
    patterns = Map.new(Patterns.all(), &{&1.id, &1})

    components =
      for id <- patterns[assigns.screen].components,
          component = Catalog.get(id),
          do: component

    assigns =
      assign(assigns,
        patterns: patterns,
        pattern: patterns[assigns.screen],
        shown: shown(patterns[assigns.screen], assigns.variant),
        file: Enum.join(Enum.reject([assigns.screen, assigns.variant], &is_nil/1), "-"),
        code: Screens.source(assigns.screen, assigns.variant),
        components: components,
        sections: @group_sections,
        widths: PreviewFrames.widths()
      )

    ~H"""
    <.heading
      title="Telas e estados"
      description="Cada tipo de tela tem um padrão, incluindo carregando, vazio, erro e sem permissão. A IA segue o código daqui."
    />

    <div class="grid gap-6 lg:grid-cols-12">
      <nav id="screens" aria-label="Telas de exemplo" class="min-w-0 lg:col-span-3 xl:col-span-2">
        <div class="flex flex-wrap gap-x-6 gap-y-3 lg:sticky lg:top-0 lg:block lg:space-y-4">
          <div :for={{group, ids} <- Patterns.groups()}>
            <h2 class="mb-1 px-2 text-xs font-semibold text-base-content/70">{group}</h2>
            <ul class="flex flex-wrap gap-1 lg:block">
              <li :for={id <- ids}>
                <.link
                  id={"screen-#{id}"}
                  patch={@links[id]}
                  aria-current={id == @screen && "page"}
                  class={[
                    "flex min-h-8 items-center rounded-field px-2 text-sm",
                    (id == @screen && "bg-base-300 font-semibold") || "hover:bg-base-200"
                  ]}
                >
                  {@patterns[id].title}
                </.link>
              </li>
            </ul>
          </div>
        </div>
      </nav>

      <article class="min-w-0 lg:col-span-9 xl:col-span-10">
        <div class="mb-2 flex flex-wrap items-end justify-between gap-2">
          <div class="min-w-0">
            <h2 class="text-base font-bold">{@pattern.title}</h2>
            <p class="text-sm text-base-content/70">{@shown.when}</p>
          </div>
          <div class="flex flex-wrap items-center gap-2">
            <Toolbar.preview_tools widths={@widths} width={@width} compare={@compare} />
            <button
              type="button"
              data-copy={@code}
              data-copy-what="código"
              class="btn btn-sm"
            >
              <.icon name="lucide-bot" /> Copiar para a IA
            </button>
          </div>
        </div>

        <%!-- the wrapper stays in screens without variants: an element coming or going before the
        preview makes its frame move in the page, and a moved frame loads again --%>
        <div>
          <nav
            :if={@pattern.variants != []}
            id="variants"
            aria-label="Variações da tela"
            class="mb-2 flex flex-wrap gap-1"
          >
            <.link
              :for={variant <- [%{id: nil, title: "Padrão"} | @pattern.variants]}
              id={"variant-#{variant.id || "padrao"}"}
              patch={@variant_links[variant.id]}
              aria-current={variant.id == @variant && "true"}
              class={[
                "flex min-h-8 items-center rounded-field px-2 text-sm",
                (variant.id == @variant && "bg-base-300 font-semibold") || "hover:bg-base-200"
              ]}
            >
              {variant.title}
            </.link>
          </nav>
        </div>

        <PreviewFrames.frames
          screen={@screen}
          variant={@variant}
          model={@model}
          theme={@theme}
          width={@width}
          compare={@compare}
          connected={@connected}
        />

        <dl class="mt-4 grid gap-4 text-sm md:grid-cols-3">
          <div>
            <dt class="text-xs font-semibold">Estrutura</dt>
            <dd>
              <ul class="list-disc pl-4 text-base-content/70">
                <li :for={item <- @pattern.structure}>{inline_code(item)}</li>
              </ul>
            </dd>
          </div>
          <div>
            <dt class="text-xs font-semibold">Estados</dt>
            <dd class="text-base-content/70">{@pattern.states}</dd>
          </div>
          <div>
            <dt class="text-xs font-semibold">Componentes</dt>
            <dd class="mt-1 flex flex-wrap gap-1">
              <.link
                :for={component <- @components}
                patch={
                  ~p"/design-system?section=#{@sections[component.group]}" <>
                    "#component-#{component.id}"
                }
                class="badge badge-outline hover:bg-base-200"
              >
                {component.id}
              </.link>
            </dd>
          </div>
        </dl>

        <.code_block id={"screen-code-#{@file}"} summary="Código" code={@code}>
          <p class="border-t border-base-300 px-4 py-2 text-xs text-base-content/70">
            Referência que a IA lê:
            <code class="font-mono" translate="no">design/padroes/{@file}.md</code>
          </p>
        </.code_block>
      </article>
    </div>
    """
  end

  # the title and the use of the screen as shown: of the variant, or of the pattern itself
  defp shown(pattern, nil), do: pattern
  defp shown(pattern, id), do: Enum.find(pattern.variants, &(&1.id == id))

  attr :id, :string, required: true
  attr :summary, :string, required: true
  attr :code, :string, required: true
  slot :inner_block, required: true

  defp code_block(assigns) do
    ~H"""
    <details id={@id} class="group mt-2" phx-mounted={JS.ignore_attributes(["open"])}>
      <summary class="inline-flex min-h-8 cursor-pointer list-none items-center gap-1.5 text-sm font-semibold">
        <.icon name="lucide-chevron-right" class="size-4 group-open:rotate-90" /> {@summary}
      </summary>
      <div class="mt-2 rounded-box border border-base-300 bg-base-100">
        <div class="flex justify-end border-b border-base-300 p-1">
          <button
            type="button"
            data-copy={@code}
            data-copy-what="código"
            class="btn btn-ghost btn-xs"
          >
            <.icon name="lucide-copy" class="size-3" /> Copiar código
          </button>
        </div>
        <pre
          translate="no"
          tabindex="0"
          aria-label="Código"
          class="max-h-96 overflow-auto p-4 font-mono text-xs"
        ><code>{@code}</code></pre>
        <div class="border-t border-base-300">{render_slot(@inner_block)}</div>
      </div>
    </details>
    """
  end

  # the texts of the catalog mark code with backticks
  defp inline_code(text) do
    text
    |> String.split("`")
    |> Enum.with_index()
    |> Enum.map(fn
      {part, index} when rem(index, 2) == 1 ->
        {:safe, escaped} = Phoenix.HTML.html_escape(part)
        {:safe, ["<code class=\"font-mono text-xs\">", escaped, "</code>"]}

      {part, _} ->
        part
    end)
  end
end
