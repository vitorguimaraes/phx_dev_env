defmodule __APP_WEB_MODULE__.DesignSystem.Screens do
  @moduledoc """
  The example screens of the preview, one for each pattern of `Patterns`, built with the
  application's components and made-up data.
  """
  use __APP_WEB_MODULE__, :html

  # the HEEx of each screen, read from this file when it compiles: design/padroes/<id>.md and
  # /design-system carry it as the example of the pattern
  @path Path.relative_to_cwd(__ENV__.file)
  @sources (for [id, code] <-
                  Regex.scan(
                    ~r/^  def screen\(%\{id: "([a-z-]+)"\}.*?~H"""\n(.*?)\n    """$/ms,
                    File.read!(__ENV__.file),
                    capture: :all_but_first
                  ),
                into: %{} do
              {id, String.replace(code, ~r/^    /m, "")}
            end)

  def path, do: @path
  def source(id), do: Map.fetch!(@sources, id)

  @orders [
    %{id: "1042", customer: "Ana Souza", status: {"success", "Pago"}, total: "R$ 249,90"},
    %{id: "1041", customer: "João Lima", status: {"warning", "Aguardando"}, total: "R$ 89,00"},
    %{
      id: "1040",
      customer: "Márcia Gonçalves",
      status: {"info", "Enviado"},
      total: "R$ 1.320,50"
    },
    %{id: "1039", customer: "Caio Araújo", status: {"error", "Cancelado"}, total: "R$ 45,00"}
  ]

  def orders, do: @orders

  attr :logo, :string, default: nil
  attr :class, :any, default: "h-8"

  @doc """
  `<.logo>` with the logo being edited: the component shows the saved file.
  """
  def brand(assigns) do
    ~H"""
    <img
      src={@logo || ~p"/images/phoenix-logo.svg"}
      alt="__APP_TITLE__"
      class={["w-auto max-w-48 object-contain", @class]}
    />
    """
  end

  attr :id, :string, required: true
  attr :page, :integer, default: 1, doc: "of the list"
  attr :logo, :string, default: nil, doc: "the URL of the logo being edited"

  def screen(%{id: "login"} = assigns) do
    ~H"""
    <div class="mx-auto flex min-h-[32rem] w-full max-w-sm flex-col justify-center gap-4">
      <div class="flex justify-center"><.brand logo={@logo} class="h-10" /></div>
      <.card>
        <h1 class="card-title">Entrar</h1>
        <form id="login-form" phx-submit="noop">
          <.input id="login-email" name="email" value="" type="email" label="E-mail" />
          <.input id="login-password" name="password" value="" type="password" label="Senha" />
          <.button variant="primary" class="btn btn-primary mt-2 w-full">Entrar</.button>
        </form>
        <.divider>ou</.divider>
        <.button variant="outline">Receber um link por e-mail</.button>
        <p class="text-center text-sm">
          Não tem conta? <.text_link href="#">Criar conta</.text_link>
        </p>
      </.card>
    </div>
    """
  end

  def screen(%{id: "painel"} = assigns) do
    assigns = assign(assigns, orders: @orders)

    ~H"""
    <div class="space-y-4">
      <.header>
        Painel
        <:subtitle>Resumo de outubro</:subtitle>
        <:actions><.button variant="primary">Novo pedido</.button></:actions>
      </.header>
      <.stats>
        <:stat title="Pedidos" value="128" description="12% a mais que em setembro" />
        <:stat title="Receita" value="R$ 32 mil" description="Meta: R$ 40 mil" />
        <:stat title="Clientes novos" value="19" />
      </.stats>
      <div class="grid grid-cols-1 gap-4 lg:grid-cols-3">
        <.card title="Pedidos recentes" class="lg:col-span-2">
          <div class="overflow-x-auto">
            <.table id="dashboard-orders" rows={@orders}>
              <:col :let={order} label="Pedido">{order.id}</:col>
              <:col :let={order} label="Cliente">{order.customer}</:col>
              <:col :let={order} label="Status">
                <.badge color={elem(order.status, 0)} variant="soft">{elem(order.status, 1)}</.badge>
              </:col>
              <:col :let={order} label="Total">{order.total}</:col>
            </.table>
          </div>
        </.card>
        <.card title="Meta do mês">
          <div class="flex justify-center">
            <.radial_progress label="Meta atingida" value={80} color="primary" />
          </div>
          <p class="text-sm">Estoque de tênis</p>
          <.progress label="Estoque de tênis" value={35} color="warning" />
        </.card>
      </div>
    </div>
    """
  end

  def screen(%{id: "lista"} = assigns) do
    assigns = assign(assigns, orders: @orders)

    ~H"""
    <div class="space-y-4">
      <.header>
        Pedidos
        <:actions>
          <.dropdown id="list-export" label="Exportar" align="end">
            <:item><button type="button">CSV</button></:item>
            <:item><button type="button">PDF</button></:item>
          </.dropdown>
          <.button variant="primary">Novo pedido</.button>
        </:actions>
      </.header>
      <div class="flex flex-wrap items-end justify-between gap-3">
        <form id="list-search-form" phx-change="noop" phx-submit="noop" class="w-full max-w-xs">
          <.input id="list-search" name="q" value="" type="search" label="Buscar por cliente" />
        </form>
        <.filter name="list-status" label="Status" options={["Pagos", "Pendentes", "Enviados"]} />
      </div>
      <div class="overflow-x-auto rounded-box border border-base-300">
        <.table id="list-orders" rows={@orders}>
          <:col :let={order} label="Pedido">{order.id}</:col>
          <:col :let={order} label="Cliente">{order.customer}</:col>
          <:col :let={order} label="Status">
            <.badge color={elem(order.status, 0)} variant="soft">{elem(order.status, 1)}</.badge>
          </:col>
          <:col :let={order} label="Total">{order.total}</:col>
          <:action :let={order}>
            <.text_link href="#">Abrir<span class="sr-only"> o pedido {order.id}</span></.text_link>
          </:action>
        </.table>
      </div>
      <div class="flex flex-wrap items-center justify-between gap-2">
        <p class="text-sm">4 de 128 pedidos</p>
        <.pagination page={@page} total_pages={32} />
      </div>
    </div>
    """
  end

  def screen(%{id: "detalhe"} = assigns) do
    ~H"""
    <div class="space-y-4">
      <.breadcrumbs>
        <:item navigate="/design-system">Pedidos</:item>
        <:item>Pedido 1042</:item>
      </.breadcrumbs>
      <.header>
        Pedido 1042
        <.badge color="success">Pago</.badge>
        <:subtitle>Criado em 14 de outubro</:subtitle>
        <:actions><.button>Editar</.button></:actions>
      </.header>
      <div class="grid grid-cols-1 gap-4 lg:grid-cols-2">
        <.card title="Dados">
          <.list>
            <:item title="Cliente">Ana Souza</:item>
            <:item title="Endereço">Rua das Acácias, 120, São José</:item>
            <:item title="Total">R$ 249,90</:item>
          </.list>
        </.card>
        <.card title="Histórico">
          <.timeline>
            <:event time="14/10 09:12" done>Pedido criado</:event>
            <:event time="14/10 09:20" done>Pagamento aprovado</:event>
            <:event time="15/10">Envio</:event>
          </.timeline>
        </.card>
      </div>
      <div class="flex justify-end">
        <.button variant="error" phx-click={show_modal("cancel-order")}>Cancelar pedido</.button>
      </div>
      <.modal id="cancel-order" title="Cancelar o pedido 1042?" close_label="Voltar">
        O valor é devolvido em até 7 dias. Essa ação não pode ser desfeita.
        <:actions><.button variant="error">Cancelar pedido</.button></:actions>
      </.modal>
    </div>
    """
  end

  def screen(%{id: "formulario"} = assigns) do
    ~H"""
    <div class="mx-auto w-full max-w-xl space-y-4">
      <.header>Novo cliente</.header>
      <.alert kind="error" title="Corrija 2 campos para salvar">
        Nome e e-mail precisam de atenção.
      </.alert>
      <form id="order-form" phx-submit="noop" class="space-y-3">
        <.fieldset legend="Contato">
          <.input
            id="form-name"
            name="name"
            value=""
            label="Nome"
            errors={["não pode ficar em branco"]}
          />
          <.input
            id="form-email"
            name="email"
            value="ana@"
            type="email"
            label="E-mail"
            errors={["precisa ter um domínio"]}
          />
          <.input id="form-notes" name="notes" value="" type="textarea" label="Observações" />
        </.fieldset>
        <.radio_group
          name="person"
          legend="Tipo"
          options={[{"Pessoa física", "person"}, {"Empresa", "company"}]}
          value="person"
        />
        <.toggle name="news" label="Enviar novidades por e-mail" />
        <div class="flex justify-end gap-2">
          <.button variant="ghost">Cancelar</.button>
          <.button variant="primary">Salvar cliente</.button>
        </div>
      </form>
    </div>
    """
  end

  def screen(%{id: "configuracoes"} = assigns) do
    ~H"""
    <div class="mx-auto w-full max-w-2xl space-y-4">
      <.header>Configurações</.header>
      <.tabs label="Seções">
        <:tab patch={~p"/design-system/preview/configuracoes"} active>Perfil</:tab>
        <:tab patch={~p"/design-system/preview/configuracoes"}>Segurança</:tab>
        <:tab patch={~p"/design-system/preview/configuracoes"}>Cobrança</:tab>
      </.tabs>
      <.card title="Perfil">
        <form id="profile-form" phx-submit="noop">
          <.input id="settings-name" name="name" value="Ana Souza" label="Nome" />
          <.input
            id="settings-language"
            name="language"
            type="select"
            label="Idioma"
            options={[{"Português", "pt"}, {"English", "en"}]}
            value="pt"
          />
          <.toggle name="weekly" label="Resumo semanal por e-mail" checked />
          <div class="card-actions justify-end">
            <.button variant="primary">Salvar perfil</.button>
          </div>
        </form>
      </.card>
      <.card title="Apagar a conta">
        <p class="text-sm">Os dados são removidos e não podem ser recuperados.</p>
        <:actions><.button variant="error">Apagar conta</.button></:actions>
      </.card>
    </div>
    """
  end

  def screen(%{id: "landing"} = assigns) do
    ~H"""
    <div class="space-y-6">
      <.navbar>
        <:start><.brand logo={@logo} /></:start>
        <:actions>
          <.button variant="ghost" size="sm">Entrar</.button>
          <.button variant="primary" size="sm">Criar conta</.button>
        </:actions>
      </.navbar>
      <.hero>
        <h1 class="text-4xl font-bold">Seus pedidos em um só lugar</h1>
        <p class="py-4">Acompanhe vendas, estoque e clientes sem planilhas.</p>
        <.button variant="primary" size="lg">Começar de graça</.button>
      </.hero>
      <div class="grid grid-cols-1 gap-4 md:grid-cols-3">
        <.card title="Rápido">Um pedido novo em menos de um minuto.</.card>
        <.card title="Claro">O que falta enviar aparece primeiro.</.card>
        <.card title="Seguro">Cópia de segurança diária dos seus dados.</.card>
      </div>
      <.footer class="rounded-box">
        <nav>
          <h2 class="footer-title">Produto</h2>
          <.text_link href="#" hover>Preços</.text_link>
          <.text_link href="#" hover>Ajuda</.text_link>
        </nav>
        <nav>
          <h2 class="footer-title">Empresa</h2>
          <.text_link href="#" hover>Sobre</.text_link>
          <.text_link href="#" hover>Contato</.text_link>
        </nav>
      </.footer>
    </div>
    """
  end

  def screen(%{id: "produto"} = assigns) do
    ~H"""
    <div class="space-y-4">
      <.breadcrumbs>
        <:item navigate="/design-system">Calçados</:item>
        <:item>Tênis de corrida</:item>
      </.breadcrumbs>
      <div class="grid grid-cols-1 gap-6 md:grid-cols-2">
        <.carousel id="product-photos" label="Fotos do produto">
          <:item><.photo tone="bg-base-200" label="Vista lateral" /></:item>
          <:item><.photo tone="bg-base-300" label="Sola" /></:item>
        </.carousel>
        <div class="space-y-3">
          <h1 class="text-3xl font-bold">Tênis de corrida</h1>
          <div class="flex items-center gap-2">
            <.rating name="product-score" label="Nota média" value={4} readonly />
            <span class="text-sm">420 avaliações</span>
          </div>
          <p>
            <span class="text-3xl font-bold">R$ 329</span>
            <span class="text-sm text-base-content/70 line-through">R$ 399</span>
            <.badge color="success">Oferta</.badge>
          </p>
          <.radio_group
            name="size"
            legend="Numeração"
            options={[{"38", "38"}, {"39", "39"}, {"40", "40"}]}
            value="39"
          />
          <.button variant="primary" size="lg">
            <.icon name="lucide-shopping-bag" class="size-5" /> Adicionar à sacola
          </.button>
          <.accordion id="product-details">
            <:item title="Descrição" open>Leve, com amortecimento para treinos longos.</:item>
            <:item title="Trocas">Até 30 dias, sem custo.</:item>
          </.accordion>
        </div>
      </div>
    </div>
    """
  end

  def screen(%{id: "precos"} = assigns) do
    ~H"""
    <div class="space-y-4 text-center">
      <h1 class="text-3xl font-bold">Planos</h1>
      <.toggle name="yearly" label="Cobrança anual (2 meses grátis)" />
      <div class="grid grid-cols-1 gap-4 text-left md:grid-cols-3">
        <.price name="Grátis" value="R$ 0" features={["1 usuário", "50 pedidos por mês"]}>
          <.button>Plano atual</.button>
        </.price>
        <.price name="Pro" value="R$ 49" recommended features={["5 usuários", "Pedidos ilimitados"]}>
          <.button variant="primary">Assinar o Pro</.button>
        </.price>
        <.price name="Equipe" value="R$ 129" features={["20 usuários", "Relatórios e API"]}>
          <.button variant="outline">Assinar o Equipe</.button>
        </.price>
      </div>
    </div>
    """
  end

  def screen(%{id: "vazio"} = assigns) do
    ~H"""
    <div class="space-y-4">
      <.header>Pedidos</.header>
      <.empty_state title="Nenhum pedido ainda">
        Os pedidos aparecem aqui assim que o primeiro for criado.
        <:actions><.button variant="primary">Criar o primeiro pedido</.button></:actions>
      </.empty_state>
      <.empty_state title="Nada com esse filtro" icon="lucide-search-x">
        Nenhum pedido cancelado em outubro.
        <:actions><.button>Limpar filtros</.button></:actions>
      </.empty_state>
    </div>
    """
  end

  def screen(%{id: "carregando"} = assigns) do
    ~H"""
    <div class="space-y-4" aria-busy="true">
      <div class="flex items-center justify-between">
        <.skeleton class="h-8 w-40" />
        <.loading label="Carregando os pedidos" />
      </div>
      <div class="grid grid-cols-1 gap-4 sm:grid-cols-3">
        <.skeleton class="h-24 w-full" />
        <.skeleton class="h-24 w-full" />
        <.skeleton class="h-24 w-full" />
      </div>
      <.skeleton :for={_row <- 1..5} class="h-10 w-full" />
    </div>
    """
  end

  def screen(%{id: "erro"} = assigns) do
    ~H"""
    <div class="space-y-4">
      <.header>Pedidos</.header>
      <.alert kind="error" title="Não foi possível salvar">
        Verifique sua conexão e tente de novo.
        <:actions><.button size="sm">Tentar de novo</.button></:actions>
      </.alert>
      <.empty_state title="Não foi possível carregar os pedidos" icon="lucide-triangle-alert">
        Tente de novo em alguns instantes.
        <:actions><.button variant="primary">Tentar de novo</.button></:actions>
      </.empty_state>
    </div>
    """
  end

  def screen(%{id: "sem-permissao"} = assigns) do
    ~H"""
    <div class="flex min-h-[24rem] flex-col justify-center">
      <.empty_state title="Você não tem acesso a esta página" icon="lucide-lock">
        Peça acesso a quem administra a conta.
        <:actions><.button variant="primary">Voltar ao início</.button></:actions>
      </.empty_state>
    </div>
    """
  end

  def screen(%{id: "offline"} = assigns) do
    assigns = assign(assigns, orders: @orders)

    ~H"""
    <div class="space-y-4">
      <.alert kind="warning" title="Sem conexão">
        Os dados abaixo podem estar desatualizados.
        <:actions><.loading size="sm" label="Reconectando" /></:actions>
      </.alert>
      <.header>Pedidos</.header>
      <div class="overflow-x-auto">
        <.table id="offline-orders" rows={@orders}>
          <:col :let={order} label="Pedido">{order.id}</:col>
          <:col :let={order} label="Cliente">{order.customer}</:col>
        </.table>
      </div>
    </div>
    """
  end

  attr :tone, :string, required: true
  attr :label, :string, required: true

  defp photo(assigns) do
    ~H"""
    <div
      role="img"
      aria-label={@label}
      class={["flex aspect-square w-full items-center justify-center", @tone]}
    >
      <.icon name="lucide-footprints" class="size-24 opacity-70" />
    </div>
    """
  end

  attr :name, :string, required: true
  attr :value, :string, required: true
  attr :features, :list, required: true
  attr :recommended, :boolean, default: false
  slot :inner_block, required: true

  defp price(assigns) do
    ~H"""
    <.card class={@recommended && "border-2 border-primary"}>
      <div class="flex items-center justify-between">
        <h2 class="card-title">{@name}</h2>
        <.badge :if={@recommended} color="primary">Recomendado</.badge>
      </div>
      <p><span class="text-3xl font-bold">{@value}</span> por mês</p>
      <ul class="space-y-1 text-sm">
        <li :for={feature <- @features} class="flex items-center gap-2">
          <.icon name="lucide-check" class="size-4 text-success" /> {feature}
        </li>
      </ul>
      <div class="card-actions">{render_slot(@inner_block)}</div>
    </.card>
    """
  end
end
