defmodule __APP_WEB_MODULE__.DesignSystem.Boards do
  @moduledoc """
  The boards of the preview, built with the application's components: what is approved here is
  what gets developed.
  """
  use __APP_WEB_MODULE__, :html

  alias __APP_WEB_MODULE__.DesignSystem.Catalog
  alias __APP_WEB_MODULE__.DesignSystem.Gallery
  alias __APP_WEB_MODULE__.DesignSystem.Screens
  alias __APP_WEB_MODULE__.DesignSystem.Theme
  alias __APP_WEB_MODULE__.DesignSystem.TypeScale

  @all [
    {"visao-geral", "Visão geral"},
    {"cores", "Cores"},
    {"tipografia", "Tipografia"},
    {"forma", "Forma e espaço"},
    {"componentes", "Componentes"},
    {"telas", "Telas"}
  ]

  # Tailwind spacing steps, with their classes written in full
  @spacing [
    {"1", "w-1"},
    {"2", "w-2"},
    {"3", "w-3"},
    {"4", "w-4"},
    {"6", "w-6"},
    {"8", "w-8"},
    {"12", "w-12"},
    {"16", "w-16"},
    {"24", "w-24"},
    {"32", "w-32"}
  ]

  @icons ~w(house user users package shopping-bag search bell settings mail calendar
            chart-pie circle-check triangle-alert circle-alert info lock trash pencil plus x
            chevron-left chevron-right download upload link)

  @weight_names %{
    100 => "Thin",
    200 => "Extra light",
    300 => "Light",
    400 => "Regular",
    500 => "Medium",
    600 => "Semibold",
    700 => "Bold",
    800 => "Extrabold",
    900 => "Black"
  }

  def all, do: @all

  attr :name, :string, required: true
  attr :model, :any, required: true
  attr :theme, :map, required: true
  attr :screen, :string, required: true
  attr :logo, :string, default: nil
  attr :month, Date, required: true
  attr :selected_date, Date, required: true
  attr :page, :integer, required: true

  def board(%{name: "cores"} = assigns) do
    assigns = assign(assigns, groups: Theme.color_groups(), pairs: Theme.contrasts(assigns.theme))

    ~H"""
    <div class="space-y-8 p-4 sm:p-6">
      <.header>
        Cores
        <:subtitle>Tema {@theme.name} · esquema {scheme_name(@theme.scheme)}</:subtitle>
      </.header>
      <section :for={{group, colors} <- @groups} class="space-y-3">
        <h2 class="text-lg font-bold">{group}</h2>
        <ul class="grid grid-cols-1 gap-3 sm:grid-cols-2 xl:grid-cols-4">
          <li :for={color <- colors} class="rounded-box border border-base-300">
            <div
              class="h-16 rounded-t-box border-b border-base-300"
              style={"background-color: var(--color-#{color})"}
            >
            </div>
            <div class="space-y-1 p-3">
              <p class="font-mono text-sm font-bold">{color}</p>
              <p class="font-mono text-xs text-base-content/70">{@theme.vars["--color-" <> color]}</p>
              <p class="text-xs">{Theme.use_of(color)}</p>
              <ul class="text-xs">
                <li :for={pair <- Enum.filter(@pairs, &(&1.text == color and &1.opacity == 1.0))}>
                  <span class={!pair.pass && "font-bold text-error"}>
                    {Theme.format_ratio(pair.ratio)}:1
                  </span>
                  {if Theme.as_text?(pair), do: "como texto", else: "sobre " <> pair.background}
                  <span :if={!pair.pass}>(abaixo de 4.5)</span>
                </li>
              </ul>
            </div>
          </li>
        </ul>
      </section>
    </div>
    """
  end

  def board(%{name: "tipografia"} = assigns) do
    assigns =
      assign(assigns,
        steps: Enum.reverse(TypeScale.steps(assigns.model.typography)),
        weight_names: @weight_names
      )

    ~H"""
    <div class="space-y-8 p-4 sm:p-6">
      <.header>Tipografia</.header>

      <section class="space-y-3">
        <h2 class="text-lg font-bold">Famílias e pesos</h2>
        <div class="grid grid-cols-1 gap-3 lg:grid-cols-3">
          <div
            :for={role <- @model.fonts.roles}
            class="space-y-2 rounded-box border border-base-300 p-4"
          >
            <p class="text-xs text-base-content/70">font-{role.token} · {role.family}</p>
            <p class="text-3xl" style={"font-family: var(--font-#{role.token})"}>
              Ação rápida: coração, órgão, ímã
            </p>
            <p class="text-sm break-words" style={"font-family: var(--font-#{role.token})"}>
              ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz 0123456789 ÁÀÂÃÉÊÍÓÔÕÚÇ
            </p>
            <ul class="text-sm" style={"font-family: var(--font-#{role.token})"}>
              <li :for={weight <- weights(@model.fonts, role.family)} style={"font-weight: #{weight}"}>
                {@weight_names[weight]} {weight}
              </li>
            </ul>
            <p class="text-xs">{role.usage}</p>
          </div>
        </div>
      </section>

      <section class="space-y-3">
        <h2 class="text-lg font-bold">Escala</h2>
        <div class="overflow-x-auto">
          <table class="table table-sm">
            <thead>
              <tr>
                <th>Classe</th>
                <th>Tamanho</th>
                <th>Altura de linha</th>
                <th>Exemplo</th>
              </tr>
            </thead>
            <tbody>
              <tr :for={step <- @steps}>
                <td class="font-mono">text-{step.name}</td>
                <td class="whitespace-nowrap font-mono">
                  {step.size}rem · {round(step.size * @model.typography.base)} px
                </td>
                <td class="font-mono">{step.line_height}</td>
                <td
                  class={["whitespace-nowrap", step.heading? && "font-display font-bold"]}
                  style={"font-size: var(--text-#{step.name}); line-height: var(--text-#{step.name}--line-height)"}
                >
                  Pão de queijo
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <section class="max-w-prose space-y-3">
        <h1 class="text-4xl font-bold">Título de página: relatório de ações</h1>
        <h2 class="text-2xl font-bold">Título de seção: informações do cliente</h2>
        <h3 class="text-xl font-semibold">Subtítulo: endereço de entrega</h3>
        <p>
          O pedido de João chegou à expedição às 9h. A separação começa depois da confirmação do
          pagamento, e a previsão de envio é de até três dias úteis para as regiões Sul e Sudeste.
        </p>
        <p class="text-sm text-base-content/70">
          Texto secundário: atualizado há 5 minutos por Márcia Gonçalves.
        </p>
        <ul class="list-disc pl-5">
          <li>Informação clara antes de cada ação</li>
          <li>Números sempre com unidade e período</li>
        </ul>
        <ol class="list-decimal pl-5">
          <li>Escolha o produto</li>
          <li>Confirme o endereço</li>
        </ol>
        <p>
          Leia o <.text_link href="#" color="primary">guia de devoluções</.text_link> antes de
          solicitar a troca.
        </p>
        <blockquote class="border-l-4 border-primary pl-4 italic">
          “Não há atalho para um lugar aonde vale a pena ir.”
        </blockquote>
        <p>Código no texto: <code class="rounded bg-base-200 px-1 font-mono">mix precommit</code></p>
        <pre class="overflow-x-auto rounded-box bg-base-200 p-3 font-mono text-sm"><code>def total(items), do: Enum.sum_by(items, & &1.price)</code></pre>
        <table class="table table-sm">
          <thead>
            <tr>
              <th>Mês</th>
              <th class="text-right">Pedidos</th>
              <th class="text-right">Receita</th>
            </tr>
          </thead>
          <tbody class="tabular-nums">
            <tr>
              <td>Setembro</td>
              <td class="text-right">1.114</td>
              <td class="text-right">R$ 28.571,40</td>
            </tr>
            <tr>
              <td>Outubro</td>
              <td class="text-right">1.287</td>
              <td class="text-right">R$ 32.009,11</td>
            </tr>
          </tbody>
        </table>
      </section>
    </div>
    """
  end

  def board(%{name: "forma"} = assigns) do
    assigns = assign(assigns, spacing: @spacing, icons: @icons)

    ~H"""
    <div class="space-y-8 p-4 sm:p-6">
      <.header>Forma e espaço</.header>

      <section class="space-y-3">
        <h2 class="text-lg font-bold">Raios</h2>
        <div class="grid grid-cols-1 gap-3 sm:grid-cols-3">
          <div class="rounded-box border border-base-300 bg-base-200 p-6">
            rounded-box · cartões e modais
          </div>
          <div class="rounded-field border border-base-300 bg-base-200 p-6">
            rounded-field · campos e botões
          </div>
          <div class="rounded-selector border border-base-300 bg-base-200 p-6">
            rounded-selector · checkbox, toggle e badge
          </div>
        </div>
      </section>

      <section class="space-y-3">
        <h2 class="text-lg font-bold">Borda, profundidade e ruído</h2>
        <div class="flex flex-wrap items-center gap-3">
          <button type="button" class="btn">Botão com borda</button>
          <button type="button" class="btn btn-primary">Botão primário</button>
          <span class="badge badge-primary badge-lg">Badge</span>
          <div class="alert alert-info w-auto">
            <.icon name="lucide-info" class="size-5" /> Alerta
          </div>
        </div>
      </section>

      <section class="space-y-3">
        <h2 class="text-lg font-bold">Sombras</h2>
        <div class="grid grid-cols-1 gap-4 sm:grid-cols-4">
          <div class="rounded-box bg-base-100 p-6 shadow-xs">shadow-xs</div>
          <div class="rounded-box bg-base-100 p-6 shadow-sm">shadow-sm</div>
          <div class="rounded-box bg-base-100 p-6 shadow-md">shadow-md</div>
          <div class="rounded-box bg-base-100 p-6 shadow-lg">shadow-lg</div>
        </div>
      </section>

      <section class="space-y-3">
        <h2 class="text-lg font-bold">Tamanhos, de xs a xl</h2>
        <div class="flex flex-wrap items-center gap-3">
          <button type="button" class="btn btn-xs">xs</button>
          <button type="button" class="btn btn-sm">sm</button>
          <button type="button" class="btn">md</button>
          <button type="button" class="btn btn-lg">lg</button>
          <button type="button" class="btn btn-xl">xl</button>
        </div>
        <div class="flex flex-wrap items-center gap-3">
          <input class="input input-xs w-20" aria-label="xs" placeholder="xs" />
          <input class="input input-sm w-20" aria-label="sm" placeholder="sm" />
          <input class="input w-20" aria-label="md" placeholder="md" />
          <input class="input input-lg w-20" aria-label="lg" placeholder="lg" />
          <input class="input input-xl w-20" aria-label="xl" placeholder="xl" />
        </div>
        <div class="flex flex-wrap items-center gap-3">
          <input type="checkbox" class="checkbox checkbox-xs" aria-label="xs" checked />
          <input type="checkbox" class="checkbox checkbox-sm" aria-label="sm" checked />
          <input type="checkbox" class="checkbox" aria-label="md" checked />
          <input type="checkbox" class="checkbox checkbox-lg" aria-label="lg" checked />
          <input type="checkbox" class="toggle toggle-xs" aria-label="xs" checked />
          <input type="checkbox" class="toggle toggle-sm" aria-label="sm" checked />
          <input type="checkbox" class="toggle" aria-label="md" checked />
          <input type="checkbox" class="toggle toggle-lg" aria-label="lg" checked />
        </div>
      </section>

      <section class="space-y-2">
        <h2 class="text-lg font-bold">Escala de espaçamento</h2>
        <div :for={{step, class} <- @spacing} class="flex items-center gap-3 font-mono text-xs">
          <span class="w-10">{step}</span>
          <span class={["block h-3 rounded-sm bg-primary", class]}></span>
        </div>
      </section>

      <section class="space-y-3">
        <h2 class="text-lg font-bold">Ícones (Lucide)</h2>
        <ul class="grid grid-cols-3 gap-2 text-center text-xs sm:grid-cols-6">
          <li :for={icon <- @icons} class="rounded-field border border-base-300 p-2">
            <.icon name={"lucide-#{icon}"} class="size-6" />
            <p class="truncate">{icon}</p>
          </li>
        </ul>
      </section>

      <section class="space-y-3">
        <h2 class="text-lg font-bold">Logo</h2>
        <div class="flex flex-wrap items-center gap-4">
          <div class="rounded-box border border-base-300 bg-base-100 p-4">
            <img
              :if={@logo}
              src={@logo}
              alt="Logo enviado"
              class="h-12 w-auto max-w-48 object-contain"
            />
            <span :if={!@logo} class="font-display text-lg font-bold">__APP_TITLE__</span>
          </div>
          <div class="rounded-box bg-neutral p-4 text-neutral-content">
            <img
              :if={@logo}
              src={@logo}
              alt="Logo enviado"
              class="h-12 w-auto max-w-48 object-contain"
            />
            <span :if={!@logo} class="font-display text-lg font-bold">__APP_TITLE__</span>
          </div>
        </div>
      </section>
    </div>
    """
  end

  def board(%{name: "componentes"} = assigns) do
    assigns = assign(assigns, groups: Catalog.groups())

    ~H"""
    <div class="space-y-8 p-4 sm:p-6">
      <.header>Componentes</.header>
      <nav aria-label="Grupos" class="flex flex-wrap gap-2">
        <a :for={{id, title} <- @groups} href={"#grupo-#{id}"} class="btn btn-sm">{title}</a>
      </nav>
      <section :for={{group, title} <- @groups} id={"grupo-#{group}"} class="space-y-3">
        <h2 class="text-xl font-bold">{title}</h2>
        <div class="columns-1 gap-4 lg:columns-2">
          <article
            :for={component <- Catalog.group(group)}
            id={"componente-#{component.id}"}
            class="mb-4 break-inside-avoid space-y-3 rounded-box border border-base-300 p-4"
          >
            <h3 class="flex items-baseline justify-between gap-2 font-bold">
              {component.title} <span class="font-mono text-xs font-normal">{component.id}</span>
            </h3>
            <Gallery.demo
              id={component.id}
              month={@month}
              selected_date={@selected_date}
              page={@page}
            />
          </article>
        </div>
      </section>
    </div>
    """
  end

  def board(%{name: "telas"} = assigns) do
    ~H"""
    <div class="p-4 sm:p-6">
      <Screens.screen id={@screen} page={@page} logo={@logo} />
    </div>
    """
  end

  def board(assigns) do
    assigns = assign(assigns, orders: Screens.orders())

    ~H"""
    <div class="space-y-4 p-4">
      <.navbar class="rounded-box border border-base-300">
        <:start><Screens.brand logo={@logo} class="h-8" /></:start>
        <:actions>
          <.indicator label="3">
            <.button variant="ghost" size="sm" aria-label="Avisos">
              <.icon name="lucide-bell" class="size-5" />
            </.button>
          </.indicator>
          <.avatar alt="Ana Souza" initials="AS" size="sm" />
        </:actions>
      </.navbar>

      <.stats>
        <:stat title="Pedidos" value="128" description="12% a mais que em setembro" />
        <:stat title="Receita" value="R$ 32 mil" description="Meta: R$ 40 mil" />
        <:stat title="Devoluções" value="3" />
      </.stats>

      <div class="columns-1 gap-4 md:columns-2 2xl:columns-3 *:mb-4 *:break-inside-avoid">
        <.card title="Criar conta">
          <form phx-submit="noop">
            <.input id="overview-name" name="name" value="" label="Nome" />
            <.input
              id="overview-email"
              name="email"
              value="ana@"
              type="email"
              label="E-mail"
              errors={["precisa ter um domínio"]}
            />
            <.input
              id="overview-plan"
              name="plan"
              type="select"
              label="Plano"
              options={[{"Mensal", "month"}, {"Anual", "year"}]}
              value="month"
            />
            <.toggle name="news" label="Receber novidades" checked />
            <div class="card-actions justify-end">
              <.button variant="ghost">Cancelar</.button>
              <.button variant="primary">Cadastrar</.button>
            </div>
          </form>
        </.card>

        <.card title="Pedidos recentes">
          <div class="overflow-x-auto">
            <.table id="overview-orders" rows={@orders}>
              <:col :let={order} label="Cliente">{order.customer}</:col>
              <:col :let={order} label="Status">
                <.badge color={elem(order.status, 0)} variant="soft">{elem(order.status, 1)}</.badge>
              </:col>
              <:col :let={order} label="Total">{order.total}</:col>
            </.table>
          </div>
        </.card>

        <.card title="Atendimento">
          <.chat>
            <:message author="Ana" time="12:45">O pedido já saiu?</:message>
            <:message author="Você" side="end" color="primary" note="Lida">
              Saiu hoje cedo, chega quinta.
            </:message>
            <:message author="Ana" time="12:50">Ótimo, obrigada!</:message>
          </.chat>
          <.join>
            <input class="input join-item w-full" aria-label="Mensagem" placeholder="Mensagem" />
            <button type="button" class="btn btn-primary join-item">Enviar</button>
          </.join>
        </.card>

        <.card title="Agenda de entregas">
          <div class="flex justify-center">
            <.calendar month={@month} selected={@selected_date} />
          </div>
        </.card>

        <.card title="Plano Pro">
          <p><span class="text-3xl font-bold">R$ 49</span> por mês</p>
          <ul class="space-y-1 text-sm">
            <li class="flex items-center gap-2">
              <.icon name="lucide-check" class="size-4 text-success" /> Pedidos ilimitados
            </li>
            <li class="flex items-center gap-2">
              <.icon name="lucide-check" class="size-4 text-success" /> 5 usuários
            </li>
          </ul>
          <:actions><.button variant="primary">Assinar</.button></:actions>
        </.card>

        <.card title="Envio do mês">
          <.steps label="Envio">
            <:step done>Separado</:step>
            <:step current>Em rota</:step>
            <:step>Entregue</:step>
          </.steps>
          <.progress label="Meta do mês" value={80} color="primary" />
          <.alert kind="success">Meta de setembro atingida.</.alert>
          <.alert kind="warning">Estoque de tênis acabando.</.alert>
          <div class="flex flex-wrap gap-2">
            <.button size="sm" variant="secondary">Secundário</.button>
            <.button size="sm" variant="accent">Destaque</.button>
            <.button size="sm" variant="neutral">Neutro</.button>
            <.button size="sm" variant="error">Apagar</.button>
          </div>
        </.card>
      </div>
    </div>
    """
  end

  defp scheme_name("light"), do: "claro"
  defp scheme_name("dark"), do: "escuro"

  # the weights a family can show
  defp weights(fonts, name) do
    case Enum.find(fonts.families, &(&1.name == name)) do
      nil ->
        [400, 500, 700]

      family ->
        family.faces
        |> Enum.flat_map(&face_weights(&1.weight))
        |> Enum.uniq()
        |> Enum.sort()
    end
  end

  # a variable font declares a range: "100 900"
  defp face_weights(weight) do
    case weight |> to_string() |> String.split() |> Enum.map(&String.to_integer/1) do
      [from, to] -> Enum.filter(100..900//100, &(&1 >= from and &1 <= to))
      weights -> weights
    end
  end
end
