defmodule __APP_WEB_MODULE__.DesignSystem.Screens do
  @moduledoc """
  The example screens of the preview, one for each pattern of `Patterns` and one for each of its
  variants, built with the application's components and made-up data. The clause of a variant
  comes before the one of its pattern, which would match it too.
  """
  use __APP_WEB_MODULE__, :html

  alias __APP_WEB_MODULE__.DesignSystem.ExampleForm

  # the HEEx of each screen, read from this file when it compiles: design/padroes/<id>.md and
  # /design-system carry it as the example of the pattern or of the variant
  @path Path.relative_to_cwd(__ENV__.file)
  @sources (for [id, variant, code] <-
                  Regex.scan(
                    ~r/^  def screen\(%\{id: "([a-z-]+)"(?:, variant: "([a-z-]+)")?\}.*?~H"""\n(.*?)\n    """$/ms,
                    File.read!(__ENV__.file),
                    capture: :all_but_first
                  ),
                into: %{} do
              # src previews the logo being edited: the screens of the app have only <.logo />
              code = code |> String.replace(~r/^    /m, "") |> String.replace(" src={@logo}", "")
              {{id, variant}, code}
            end)

  def path, do: @path
  # the group that did not match, on the screen of the pattern itself, is an empty string
  def source(id, variant \\ nil), do: Map.fetch!(@sources, {id, variant || ""})

  @orders [
    %{id: "1042", customer: "Ana Souza", kind: "success", status: "Pago", total: "R$ 249,90"},
    %{id: "1041", customer: "João Lima", kind: "warning", status: "Aguardando", total: "R$ 89,00"},
    %{
      id: "1040",
      customer: "Márcia Gonçalves",
      kind: "info", status: "Enviado",
      total: "R$ 1.320,50"
    },
    %{id: "1039", customer: "Caio Araújo", kind: "error", status: "Cancelado", total: "R$ 45,00"}
  ]

  def orders, do: @orders

  # of the variants with workshops: the cards of the dashboard, the summary and the grouped list
  @workshops [
    %{
      id: "ceramica",
      title: "Oficina de cerâmica",
      date: "24/10/2026",
      days: "Faltam 10 dias",
      taken: 9,
      seats: 12,
      vacancies: "3 vagas",
      pending: "2 inscritos com dados incompletos"
    },
    %{
      id: "fotografia",
      title: "Oficina de fotografia",
      date: "07/11/2026",
      days: "Faltam 24 dias",
      taken: 15,
      seats: 15,
      vacancies: "Lotada",
      pending: nil
    }
  ]

  @workshop_history [
    %{at: "15/10/2026 08:40", who: "Rafael Nunes", what: "mudou o local"},
    %{at: "14/10/2026 09:12", who: "Ana Souza", what: "criou a oficina"}
  ]

  @classes [
    %{id: "manha", name: "Turma da manhã", taken: 6, seats: 6, vacancies: "Lotada"},
    %{id: "tarde", name: "Turma da tarde", taken: 3, seats: 6, vacancies: "3 vagas"}
  ]

  @participants [
    %{id: "1", name: "Ana Souza", class: "manha", phone: "(85) 90000-0001", paid: true},
    %{id: "2", name: "João Lima", class: "manha", phone: "(85) 90000-0002", paid: false},
    %{id: "3", name: "Márcia Gonçalves", class: "tarde", phone: "(85) 90000-0003", paid: true}
  ]

  # of the order of the detail screen: its items and what happened to it, the newest first
  @order_items [
    %{id: "1", product: "Tênis de caminhada", quantity: 1, price: "R$ 199,90", total: "R$ 199,90"},
    %{id: "2", product: "Meia esportiva", quantity: 2, price: "R$ 25,00", total: "R$ 50,00"}
  ]

  # more than the 5 a search shows
  @customers [
    %{id: "1", name: "Ana Souza", email: "ana.souza@example.com"},
    %{id: "2", name: "Bruno Lima", email: "bruno.lima@example.com"},
    %{id: "3", name: "Carla Mendes", email: "carla.mendes@example.com"},
    %{id: "4", name: "Daniel Rocha", email: "daniel.rocha@example.com"},
    %{id: "5", name: "Elisa Prado", email: "elisa.prado@example.com"},
    %{id: "6", name: "Fábio Nunes", email: "fabio.nunes@example.com"},
    %{id: "7", name: "Gabriela Reis", email: "gabriela.reis@example.com"},
    %{id: "8", name: "Heitor Alves", email: "heitor.alves@example.com"},
    %{id: "9", name: "Ana Beatriz Costa", email: "ana.costa@example.com"},
    %{id: "10", name: "João Pereira", email: "joao.pereira@example.com"},
    %{id: "11", name: "Larissa Gomes", email: "larissa.gomes@example.com"},
    %{id: "12", name: "Marcos Vieira", email: "marcos.vieira@example.com"}
  ]

  @order_history [
    %{at: "15/10/2026 08:40", who: "Rafael Nunes", what: "alterou o endereço de entrega"},
    %{at: "14/10/2026 09:20", who: "Sistema", what: "aprovou o pagamento"},
    %{at: "14/10/2026 09:12", who: "Ana Souza", what: "criou o pedido"}
  ]

  # what was typed in the forms with an upload and with repeated rows, the second row wrong
  @new_expense %{"description" => "Táxi até o cliente"}

  @new_order %{
    "customer" => "Ana Souza",
    "items" => [
      %{"_persistent_id" => "0", "product" => "Tênis de caminhada", "quantity" => "1", "price" => "199,90"},
      %{"_persistent_id" => "1", "product" => "Meia esportiva", "quantity" => "0", "price" => "25,00"}
    ]
  }

  # of the screens with a modal and with steps
  @addresses [
    %{id: "1", name: "Casa", street: "Rua das Acácias, 120, São José"},
    %{id: "2", name: "Trabalho", street: "Avenida Brasil, 900, sala 42"}
  ]

  @delivery %{"name" => "Ana Souza", "address" => "Rua das Acácias, 120", "phone" => ""}

  def new_expense, do: @new_expense
  def new_order, do: @new_order

  @doc "The items as the step of the items opens: nothing wrong, and the same as the review."
  def new_step_order, do: put_in(@new_order, ["items", Access.at(1), "quantity"], "2")

  @doc "The choice of the customer of an order, as it opens."
  def new_choice,
    do: search_customers(%{params: %{"customer_id" => ""}, submitted?: false}, "")

  @doc """
  `choice` after a search for `term`: at most 5 customers, the chosen one among them even when
  the term does not match it, and how many matched. Choosing does not search again, so the
  options do not move under the arrow keys.
  """
  def search_customers(choice, term) do
    typed = term |> String.trim() |> String.downcase()

    matches =
      Enum.filter(@customers, &String.contains?(String.downcase("#{&1.name} #{&1.email}"), typed))

    chosen = Enum.find(@customers, &(&1.id == choice.params["customer_id"]))
    first = Enum.take(matches, 5)

    found =
      if chosen && chosen not in first, do: [chosen | Enum.take(first, 4)], else: first

    Map.merge(choice, %{term: term, found: found, total: length(matches)})
  end

  @doc "What allow_upload/3 takes for the file of the form with an upload."
  def upload_options,
    do: [accept: ~w(.pdf .png .jpg .jpeg), max_file_size: 2_000_000, auto_upload: true]

  @tabs ~w(dados itens historico)

  @settings_tabs ~w(perfil seguranca cobranca)

  @doc "The tabs of a screen, the first one being the one without `?tab=`."
  def screen_tabs("configuracoes"), do: @settings_tabs
  def screen_tabs("lista"), do: ~w(todas manha tarde)
  def screen_tabs(_id), do: @tabs

  @invoices [
    %{id: "3", date: "01/10/2026", total: "R$ 49,00"},
    %{id: "2", date: "01/09/2026", total: "R$ 49,00"},
    %{id: "1", date: "01/08/2026", total: "R$ 49,00"}
  ]

  # drawings in place of the product photos
  @photos [
    %{
      alt: "Vista lateral",
      src:
        "data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='240' height='240'%3E%3Crect width='240' height='240' fill='%23ddd'/%3E%3Cpath d='M30 150 L80 90 L130 125 L200 135 Q225 145 215 165 L30 165 Z' fill='%23667'/%3E%3C/svg%3E"
    },
    %{
      alt: "Sola",
      src:
        "data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='240' height='240'%3E%3Crect width='240' height='240' fill='%23ccc'/%3E%3Crect x='80' y='30' width='80' height='180' rx='40' fill='%23556'/%3E%3C/svg%3E"
    }
  ]

  @plans [
    %{
      name: "Grátis",
      price: "R$ 0",
      features: ["1 usuário", "50 pedidos por mês"],
      action: "Plano atual",
      recommended: false,
      current: true
    },
    %{
      name: "Pro",
      price: "R$ 49",
      features: ["5 usuários", "Pedidos ilimitados"],
      action: "Assinar o Pro",
      recommended: true,
      current: false
    },
    %{
      name: "Equipe",
      price: "R$ 129",
      features: ["20 usuários", "Relatórios e API"],
      action: "Assinar o Equipe",
      recommended: false,
      current: false
    }
  ]

  attr :id, :string, required: true
  attr :variant, :string, default: nil, doc: "of the pattern, or its own screen"
  attr :page, :integer, default: 1, doc: "of the list"
  attr :tab, :string, default: "dados", doc: "of the detail and settings screens, one of `screen_tabs/1`"
  attr :selected, :list, default: ["1042", "1041"], doc: "the ids marked in the list"
  attr :logo, :string, default: nil, doc: "the URL of the logo being edited"
  attr :expense, :map, doc: "what was typed in the form with an upload"
  attr :order, :map, doc: "what was typed in the form with repeated rows"
  attr :choice, :map, doc: "the search and the choice of the form that picks a record"
  attr :upload, Phoenix.LiveView.UploadConfig, doc: "of the form with an upload"
  attr :account, :map, doc: "what was typed to confirm that the account is deleted"

  def screen(%{id: "login", variant: "cadastro"} = assigns) do
    assigns = assign(assigns, form: to_form(%{"email" => ""}, as: :user))

    ~H"""
    <div class="mx-auto flex min-h-[32rem] w-full max-w-sm flex-col justify-center gap-4">
      <div class="flex justify-center"><.logo src={@logo} class="h-10" /></div>
      <.card>
        <h1 class="text-lg font-semibold">Criar conta</h1>
        <p class="text-sm">Enviamos um link ao seu e-mail para confirmar a conta.</p>
        <.form for={@form} id="register-form" phx-submit="register" class="flex flex-col" novalidate>
          <.input field={@form[:email]} type="email" label="E-mail" autocomplete="username" />
          <.button variant="primary" phx-disable-with="Criando…">Criar conta</.button>
        </.form>
        <p class="text-center text-sm">
          Já tem conta? <.text_link href="#">Entrar</.text_link>
        </p>
      </.card>
    </div>
    """
  end

  def screen(%{id: "login", variant: "recuperacao"} = assigns) do
    assigns = assign(assigns, form: to_form(%{"email" => ""}, as: :user))

    ~H"""
    <div class="mx-auto flex min-h-[32rem] w-full max-w-sm flex-col justify-center gap-4">
      <div class="flex justify-center"><.logo src={@logo} class="h-10" /></div>
      <.card>
        <h1 class="text-lg font-semibold">Recuperar senha</h1>
        <p class="text-sm">Informe o e-mail da conta para receber o link de uma senha nova.</p>
        <.form for={@form} id="recover-form" phx-submit="recover" class="flex flex-col" novalidate>
          <.input field={@form[:email]} type="email" label="E-mail" autocomplete="username" />
          <.button variant="primary" phx-disable-with="Enviando…">Enviar link</.button>
        </.form>
        <p class="text-center text-sm">
          <.text_link href="#">Voltar para o login</.text_link>
        </p>
      </.card>
    </div>
    """
  end

  def screen(%{id: "login", variant: "confira-email"} = assigns) do
    assigns = assign(assigns, email: "ana.souza@exemplo.com.br")

    ~H"""
    <div class="mx-auto flex min-h-[32rem] w-full max-w-sm flex-col justify-center gap-4">
      <div class="flex justify-center"><.logo src={@logo} class="h-10" /></div>
      <.card>
        <div class="flex flex-col items-center gap-2 text-center">
          <.icon name="lucide-mail-check" class="size-10" />
          <h1 class="text-lg font-semibold">Confira seu e-mail</h1>
          <p class="text-sm">
            Se houver uma conta para <strong class="break-all">{@email}</strong>, o link chega em
            alguns minutos.
          </p>
        </div>
        <.button phx-click="resend-link" phx-disable-with="Enviando…">Reenviar o link</.button>
        <p class="text-center text-sm">
          <.text_link href="#">Usar outro e-mail</.text_link>
        </p>
      </.card>
    </div>
    """
  end

  def screen(%{id: "login", variant: "erro"} = assigns) do
    # the e-mail stays as typed, the password does not
    assigns =
      assign(assigns,
        form: to_form(%{"email" => "ana.souza@exemplo.com.br", "password" => ""}, as: :user)
      )

    ~H"""
    <div class="mx-auto flex min-h-[32rem] w-full max-w-sm flex-col justify-center gap-4">
      <div class="flex justify-center"><.logo src={@logo} class="h-10" /></div>
      <.card>
        <h1 class="text-lg font-semibold">Entrar</h1>
        <.alert kind="error" title="Não foi possível entrar">E-mail ou senha incorretos.</.alert>
        <.form for={@form} id="login-form" phx-submit="log-in" class="flex flex-col" novalidate>
          <.input field={@form[:email]} type="email" label="E-mail" autocomplete="username" />
          <.input
            field={@form[:password]}
            type="password"
            label="Senha"
            autocomplete="current-password"
          />
          <.button variant="primary" phx-disable-with="Entrando…">Entrar</.button>
        </.form>
        <.divider>ou</.divider>
        <.button>Receber um link por e-mail</.button>
        <p class="text-center text-sm">
          Não tem conta? <.text_link href="#">Criar conta</.text_link>
        </p>
      </.card>
    </div>
    """
  end

  def screen(%{id: "login"} = assigns) do
    assigns = assign(assigns, form: to_form(%{"email" => "", "password" => ""}, as: :user))

    ~H"""
    <div class="mx-auto flex min-h-[32rem] w-full max-w-sm flex-col justify-center gap-4">
      <div class="flex justify-center"><.logo src={@logo} class="h-10" /></div>
      <.card>
        <h1 class="text-lg font-semibold">Entrar</h1>
        <.form for={@form} id="login-form" phx-submit="log-in" class="flex flex-col" novalidate>
          <.input field={@form[:email]} type="email" label="E-mail" autocomplete="username" />
          <.input
            field={@form[:password]}
            type="password"
            label="Senha"
            autocomplete="current-password"
          />
          <.button variant="primary" phx-disable-with="Entrando…">Entrar</.button>
        </.form>
        <.divider>ou</.divider>
        <.button>Receber um link por e-mail</.button>
        <p class="text-center text-sm">
          Não tem conta? <.text_link href="#">Criar conta</.text_link>
        </p>
      </.card>
    </div>
    """
  end

  def screen(%{id: "painel", variant: "cartoes"} = assigns) do
    assigns = assign(assigns, workshops: @workshops, search: to_form(%{"q" => ""}))

    ~H"""
    <div class="space-y-4">
      <.header>
        Visão geral
        <:actions><.button variant="primary">Nova oficina</.button></:actions>
      </.header>
      <div class="grid grid-cols-1 gap-3 sm:grid-cols-3">
        <.link
          :for={
            {title, value, description, icon} <- [
              {"Próxima oficina", "10 dias", "Oficina de cerâmica, 24/10/2026", "lucide-calendar"},
              {"Falta receber", "R$ 1.240,00", "Das inscrições ativas", "lucide-hand-coins"},
              {"Pendências", "2", "Nas oficinas abertas", "lucide-info"}
            ]
          }
          navigate="/design-system"
          class="group block"
        >
          <.card size="sm" class="h-full group-hover:bg-base-200">
            <div class="flex items-center gap-2">
              <.icon name={icon} class="size-6 shrink-0 text-primary" />
              <span class="grow text-sm font-semibold">{title}</span>
              <.icon name="lucide-chevron-right" class="size-4 shrink-0 text-base-content/70" />
            </div>
            <p class="font-display text-2xl font-bold tabular-nums">{value}</p>
            <p class="text-xs text-base-content/70">{description}</p>
          </.card>
        </.link>
      </div>
      <section class="space-y-2">
        <h2 class="text-xl font-semibold">Oficinas abertas</h2>
        <.form
          for={@search}
          id="workshop-search"
          phx-change="search"
          phx-submit="search"
          role="search"
          class="w-full max-w-sm"
          novalidate
        >
          <.input field={@search[:q]} type="search" label="Buscar por título" autocomplete="off" />
        </.form>
        <div class="grid grid-cols-1 gap-4 xl:grid-cols-2">
          <.card :for={workshop <- @workshops} size="sm" class="h-full overflow-hidden">
            <:figure>
              <div class="relative flex h-32 w-full items-center justify-center bg-base-200">
                <.icon name="lucide-image" class="size-10 text-base-content/40" />
                <div class="absolute top-2 right-2"><.badge>{workshop.days}</.badge></div>
              </div>
            </:figure>
            <h3 class="truncate text-base font-semibold">
              <.text_link href="#" hover>{workshop.title}</.text_link>
            </h3>
            <p class="flex items-center gap-2 text-sm">
              <.icon name="lucide-calendar" class="size-4 shrink-0 text-base-content/70" />
              {workshop.date}
            </p>
            <p class="text-sm font-semibold">{workshop.vacancies}</p>
            <.progress
              label={"Ocupação: #{workshop.title}"}
              value={workshop.taken}
              max={workshop.seats}
              color="primary"
            />
            <p :if={workshop.pending} class="flex items-center gap-2 text-sm">
              <.icon name="lucide-info" class="size-4 shrink-0 text-warning" />
              <.text_link href="#">{workshop.pending}</.text_link>
            </p>
          </.card>
        </div>
      </section>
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
        <section class="space-y-2 lg:col-span-2">
          <h2 class="text-lg font-semibold">Pedidos recentes</h2>
          <.table id="dashboard-orders" rows={@orders}>
            <:col :let={order} label="Pedido">{order.id}</:col>
            <:col :let={order} label="Cliente">{order.customer}</:col>
            <:col :let={order} label="Status">
              <.status_badge kind={order.kind}>{order.status}</.status_badge>
            </:col>
            <:col :let={order} label="Total" numeric>{order.total}</:col>
          </.table>
        </section>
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

  def screen(%{id: "lista", variant: "sem-resultado"} = assigns) do
    assigns = assign(assigns, orders: [], form: to_form(%{"q" => "Marina Alves"}, as: :search))

    ~H"""
    <div class="space-y-4">
      <.header>
        Pedidos
        <:actions>
          <.button variant="primary">Novo pedido</.button>
        </:actions>
      </.header>
      <.form
        for={@form}
        id="list-search-form"
        phx-change="search"
        phx-submit="search"
        class="w-full max-w-xs"
        novalidate
      >
        <.input field={@form[:q]} type="search" label="Buscar por cliente" />
      </.form>
      <.table id="list-orders" rows={@orders}>
        <:col :let={order} label="Pedido">{order.id}</:col>
        <:col :let={order} label="Cliente">{order.customer}</:col>
        <:col :let={order} label="Status">
          <.status_badge kind={order.kind}>{order.status}</.status_badge>
        </:col>
        <:col :let={order} label="Total" numeric>{order.total}</:col>
        <:action :let={order}>
          <.text_link href="#">Abrir<span class="sr-only"> o pedido {order.id}</span></.text_link>
        </:action>
        <:empty>
          <.empty_state title="Nenhum pedido para “Marina Alves”" icon="lucide-search-x">
            Confira o nome ou busque por outro cliente.
            <:actions><.button phx-click="clear-search">Limpar busca</.button></:actions>
          </.empty_state>
        </:empty>
      </.table>
    </div>
    """
  end

  def screen(%{id: "lista", variant: "selecao"} = assigns) do
    assigns = assign(assigns, orders: @orders)

    ~H"""
    <div class="space-y-4">
      <.header>
        Pedidos
        <:actions><.button variant="primary">Novo pedido</.button></:actions>
      </.header>
      <.bulk_actions count={length(@selected)}>
        <.button size="sm" phx-click="export-selected">Exportar</.button>
        <.button size="sm" variant="error" phx-click={show_modal("cancel-orders")}>
          Cancelar pedidos
        </.button>
      </.bulk_actions>
      <.table
        id="selection-orders"
        rows={@orders}
        selected={@selected}
        select_label={&"o pedido #{&1.id}"}
      >
        <:col :let={order} label="Pedido">{order.id}</:col>
        <:col :let={order} label="Cliente">{order.customer}</:col>
        <:col :let={order} label="Status">
          <.status_badge kind={order.kind}>{order.status}</.status_badge>
        </:col>
        <:col :let={order} label="Total" numeric>{order.total}</:col>
      </.table>
      <div class="flex flex-wrap items-center justify-between gap-2">
        <p class="text-sm">4 de 128 pedidos</p>
        <.pagination page={@page} total_pages={32} />
      </div>
      <.modal
        id="cancel-orders"
        variant="danger"
        title="Cancelar os pedidos marcados?"
        close_label="Voltar"
      >
        Pedidos marcados: {length(@selected)}. O valor é devolvido em até 7 dias. Essa ação não
        pode ser desfeita.
        <:actions>
          <.button variant="error" phx-click="cancel-selected" phx-disable-with="Cancelando…">
            Cancelar pedidos
          </.button>
        </:actions>
      </.modal>
    </div>
    """
  end

  def screen(%{id: "lista", variant: "grupos"} = assigns) do
    groups =
      for class <- @classes,
          assigns.tab in ["todas", class.id],
          do: {class, Enum.filter(@participants, &(&1.class == class.id))}

    assigns = assign(assigns, groups: groups, classes: @classes)

    ~H"""
    <div class="space-y-4">
      <.header>
        Lista de presença
        <:subtitle>Oficina de cerâmica, 24/10/2026</:subtitle>
      </.header>
      <div class="flex flex-wrap items-center justify-between gap-2">
        <.tabs label="Turmas" variant="box">
          <:tab
            patch={~p"/design-system/preview/lista?variant=grupos"}
            active={@tab == "todas"}
          >
            Todas
          </:tab>
          <:tab
            :for={class <- @classes}
            patch={~p"/design-system/preview/lista?variant=grupos&tab=#{class.id}"}
            active={@tab == class.id}
          >
            {class.name} · {class.taken}/{class.seats}
          </:tab>
        </.tabs>
        <.button size="sm"><.icon name="lucide-download" class="size-4" /> Baixar lista</.button>
      </div>
      <.form
        for={%{}}
        id="participant-filter"
        phx-change="filter"
        phx-submit="filter"
        class="grid grid-cols-1 gap-x-3 sm:grid-cols-2"
        novalidate
      >
        <.input name="q" value="" type="search" label="Buscar por nome" autocomplete="off" />
        <.input
          name="payment"
          value=""
          type="select"
          label="Pagamento"
          prompt="Todos"
          options={[{"Pago", "paid"}, {"Aguardando", "waiting"}]}
        />
      </.form>
      <section :for={{class, rows} <- @groups} class="space-y-2">
        <h2 class="flex flex-wrap items-center gap-2 text-lg font-semibold">
          {class.name}
          <span class="text-sm font-normal text-base-content/70">({length(rows)})</span>
        </h2>
        <div class="sm:hidden">
          <.accordion id={"participants-short-#{class.id}"}>
            <:item :for={person <- rows} title={person.name}>
              <.list>
                <:item title="Telefone">{person.phone}</:item>
                <:item title="Pagamento">
                  {if person.paid, do: "Pago", else: "Aguardando"}
                </:item>
              </.list>
            </:item>
          </.accordion>
        </div>
        <div class="hidden sm:block">
          <.table id={"participants-#{class.id}"} rows={rows}>
            <:col :let={person} label="Nome">{person.name}</:col>
            <:col :let={person} label="Telefone">{person.phone}</:col>
            <:col :let={person} label="Pagamento">
              <.status_badge kind={if person.paid, do: "success", else: "warning"}>
                {if person.paid, do: "Pago", else: "Aguardando"}
              </.status_badge>
            </:col>
          </.table>
        </div>
      </section>
    </div>
    """
  end

  def screen(%{id: "lista"} = assigns) do
    form = to_form(%{"q" => "", "status" => ""}, as: :search)
    assigns = assign(assigns, orders: @orders, form: form)

    ~H"""
    <div class="space-y-4">
      <.header>
        Pedidos
        <:actions>
          <.dropdown id="list-export" label="Exportar" align="end">
            <:item on_click="export-csv">CSV</:item>
            <:item on_click="export-pdf">PDF</:item>
          </.dropdown>
          <.button variant="primary">Novo pedido</.button>
        </:actions>
      </.header>
      <.form
        for={@form}
        id="list-search-form"
        phx-change="search"
        phx-submit="search"
        class="flex flex-wrap items-end justify-between gap-3"
        novalidate
      >
        <div class="w-full max-w-xs">
          <.input field={@form[:q]} type="search" label="Buscar por cliente" />
        </div>
        <div class="sm:mb-4">
          <.filter
            name={@form[:status].name}
            value={@form[:status].value}
            label="Status"
            options={["Pagos", "Pendentes", "Enviados"]}
          />
        </div>
      </.form>
      <.table id="list-orders" rows={@orders}>
        <:col :let={order} label="Pedido">{order.id}</:col>
        <:col :let={order} label="Cliente">{order.customer}</:col>
        <:col :let={order} label="Status">
          <.status_badge kind={order.kind}>{order.status}</.status_badge>
        </:col>
        <:col :let={order} label="Total" numeric>{order.total}</:col>
        <:action :let={order}>
          <.text_link href="#">Abrir<span class="sr-only"> o pedido {order.id}</span></.text_link>
        </:action>
        <:empty>
          <.empty_state title="Nenhum pedido ainda">
            Os pedidos aparecem aqui assim que o primeiro for criado.
            <:actions><.button>Criar o primeiro pedido</.button></:actions>
          </.empty_state>
        </:empty>
      </.table>
      <div class="flex flex-wrap items-center justify-between gap-2">
        <p class="text-sm">4 de 128 pedidos</p>
        <.pagination page={@page} total_pages={32} />
      </div>
    </div>
    """
  end

  def screen(%{id: "detalhe", variant: "nao-encontrado"} = assigns) do
    ~H"""
    <div class="space-y-4">
      <.breadcrumbs>
        <:item navigate="/design-system">Pedidos</:item>
        <:item>Pedido</:item>
      </.breadcrumbs>
      <.header>Pedido</.header>
      <.empty_state title="Pedido não encontrado" icon="lucide-search-x">
        Ele pode ter sido excluído, ou o endereço está errado.
        <:actions>
          <.button variant="primary" navigate="/design-system">Voltar aos pedidos</.button>
        </:actions>
      </.empty_state>
    </div>
    """
  end

  def screen(%{id: "detalhe", variant: "resumo"} = assigns) do
    assigns = assign(assigns, classes: @classes, history: @workshop_history)

    ~H"""
    <div class="space-y-4">
      <.breadcrumbs>
        <:item navigate="/design-system">Oficinas</:item>
        <:item>Oficina de cerâmica</:item>
      </.breadcrumbs>
      <.header>
        Oficina de cerâmica
        <.status_badge kind="info">Aberta</.status_badge>
        <:subtitle>Ateliê Central, 24/10/2026 às 09:00</:subtitle>
        <:actions><.button>Editar</.button></:actions>
      </.header>
      <div class="grid grid-cols-1 items-start gap-6 xl:grid-cols-3">
        <div class="min-w-0 space-y-6 xl:col-span-2">
          <section class="space-y-2">
            <h2 class="text-xl font-semibold">Pendências</h2>
            <ul class="grid grid-cols-1 gap-2 sm:grid-cols-2">
              <li :for={
                pending <- ["2 inscritos com dados incompletos", "1 inscrição sem pagamento"]
              }>
                <.link
                  navigate="/design-system"
                  class="flex h-full min-h-11 items-center gap-2 rounded-field border border-base-300 p-2 text-sm hover:bg-base-200"
                >
                  <.icon name="lucide-info" class="size-4 shrink-0 text-warning" />
                  <span class="grow">{pending}</span>
                  <.icon name="lucide-chevron-right" class="size-4 shrink-0 text-base-content/70" />
                </.link>
              </li>
            </ul>
          </section>
          <section class="space-y-2">
            <h2 class="text-xl font-semibold">Turmas</h2>
            <div class="grid grid-cols-1 gap-3 md:grid-cols-2">
              <.card :for={class <- @classes} size="sm" class="border-l-4 border-l-primary">
                <div class="flex items-center gap-3">
                  <span class="flex size-10 shrink-0 items-center justify-center rounded-field bg-neutral text-neutral-content">
                    <.icon name="lucide-users" class="size-6" />
                  </span>
                  <h3 class="grow text-base font-semibold">{class.name}</h3>
                </div>
                <p class="flex flex-wrap items-baseline gap-x-2">
                  <span class="font-display text-lg font-bold">{class.vacancies}</span>
                  <span class="text-sm tabular-nums text-base-content/70">
                    {class.taken} de {class.seats} ocupados
                  </span>
                </p>
                <.progress
                  label={"Ocupação: #{class.name}"}
                  value={class.taken}
                  max={class.seats}
                  color={if class.taken == class.seats, do: "success", else: "primary"}
                />
              </.card>
            </div>
          </section>
        </div>
        <div class="min-w-0 space-y-4">
          <.card title="Dados da oficina" size="sm">
            <dl class="grid grid-cols-1 gap-3 sm:grid-cols-2 xl:grid-cols-1">
              <div
                :for={
                  {label, value, icon} <- [
                    {"Local", "Ateliê Central", "lucide-map-pin"},
                    {"Data", "24/10/2026", "lucide-calendar"},
                    {"Preço por pessoa", "R$ 180,00", "lucide-banknote"}
                  ]
                }
                class="relative flex min-h-10 flex-col justify-center pl-13"
              >
                <dt class="text-xs text-base-content/70">
                  <span class="absolute top-0 left-0 flex size-10 items-center justify-center rounded-field bg-neutral text-neutral-content">
                    <.icon name={icon} class="size-5" />
                  </span>
                  {label}
                </dt>
                <dd class="text-base font-semibold wrap-anywhere">{value}</dd>
              </div>
            </dl>
          </.card>
          <.card title="Histórico" size="sm">
            <.timeline>
              <:event :for={event <- @history} time={event.at} done>
                <strong>{event.who}</strong> {event.what}
              </:event>
            </.timeline>
          </.card>
        </div>
      </div>
    </div>
    """
  end

  def screen(%{id: "detalhe"} = assigns) do
    assigns = assign(assigns, items: @order_items, history: @order_history)

    ~H"""
    <div class="space-y-4">
      <.breadcrumbs>
        <:item navigate="/design-system">Pedidos</:item>
        <:item>Pedido 1042</:item>
      </.breadcrumbs>
      <.header>
        Pedido 1042
        <.status_badge kind="success">Pago</.status_badge>
        <:subtitle>Criado em 14/10/2026</:subtitle>
        <:actions><.button>Editar</.button></:actions>
      </.header>
      <.tabs label="Pedido 1042">
        <:tab patch={~p"/design-system/preview/detalhe"} active={@tab == "dados"}>Dados</:tab>
        <:tab patch={~p"/design-system/preview/detalhe?tab=itens"} active={@tab == "itens"}>
          Itens
        </:tab>
        <:tab patch={~p"/design-system/preview/detalhe?tab=historico"} active={@tab == "historico"}>
          Histórico
        </:tab>
      </.tabs>
      <.card :if={@tab == "dados"}>
        <.list>
          <:item title="Cliente">Ana Souza</:item>
          <:item title="E-mail">ana@example.com</:item>
          <:item title="Endereço">Rua das Acácias, 120, São José</:item>
          <:item title="Total">R$ 249,90</:item>
        </.list>
      </.card>
      <.table :if={@tab == "itens"} id="order-items" rows={@items}>
        <:col :let={item} label="Produto">{item.product}</:col>
        <:col :let={item} label="Quantidade" numeric>{item.quantity}</:col>
        <:col :let={item} label="Preço" numeric>{item.price}</:col>
        <:col :let={item} label="Total" numeric>{item.total}</:col>
      </.table>
      <.card :if={@tab == "historico"}>
        <.timeline>
          <:event :for={event <- @history} time={event.at} done>
            <strong>{event.who}</strong> {event.what}
          </:event>
        </.timeline>
      </.card>
      <.card title="Cancelar o pedido">
        <p class="text-sm">O valor é devolvido em até 7 dias, e o pedido não volta a valer.</p>
        <:actions>
          <.button variant="error" phx-click={show_modal("cancel-order")}>Cancelar pedido</.button>
        </:actions>
      </.card>
      <.modal
        id="cancel-order"
        variant="danger"
        title="Cancelar o pedido?"
        subject="Pedido 1042"
        close_label="Voltar"
      >
        O valor é devolvido em até 7 dias. Essa ação não pode ser desfeita.
        <:actions>
          <.button variant="error" phx-click="cancel-order" phx-disable-with="Cancelando…">
            Cancelar pedido
          </.button>
        </:actions>
      </.modal>
    </div>
    """
  end

  def screen(%{id: "formulario", variant: "arquivo"} = assigns) do
    assigns =
      assigns
      |> assign_new(:expense, &new_expense/0)
      |> assign_new(:upload, &empty_upload/0)

    assigns = assign(assigns, form: to_form(assigns.expense, as: :expense))

    ~H"""
    <div class="mx-auto w-full max-w-xl space-y-4">
      <.header>Nova despesa</.header>
      <.form for={@form} id="expense-form" phx-change="validate" phx-submit="save" class="space-y-3" novalidate>
        <.input field={@form[:description]} label="Descrição" />
        <.upload upload={@upload} label="Comprovante" hint="PDF ou imagem, até 2 MB" />
        <div class="flex justify-end gap-2">
          <.button variant="ghost" navigate={~p"/design-system/preview/lista"}>Cancelar</.button>
          <.button variant="primary" phx-disable-with="Salvando…">Salvar despesa</.button>
        </div>
      </.form>
    </div>
    """
  end

  def screen(%{id: "formulario", variant: "itens"} = assigns) do
    assigns = assign_new(assigns, :order, &new_order/0)
    invalid? = Enum.any?(assigns.order["items"], &(ExampleForm.row_errors(&1) != []))
    assigns = assign(assigns, form: ExampleForm.new(assigns.order), invalid?: invalid?)

    ~H"""
    <div class="mx-auto w-full max-w-xl space-y-4">
      <.header>Novo pedido</.header>
      <.alert :if={@invalid?} kind="error" title="Há itens para corrigir">
        Veja os campos marcados abaixo.
      </.alert>
      <.form for={@form} id="order-form" phx-change="validate" phx-submit="save" class="space-y-3" novalidate>
        <.input field={@form[:customer]} label="Cliente" />
        <.fieldset legend="Itens">
          <.inputs_for :let={item} field={@form[:items]}>
            <div class="grid grid-cols-[1fr_1fr_auto] items-start gap-x-2 border-b border-base-300 sm:grid-cols-[1fr_6rem_8rem_auto]">
              <div class="col-span-3 sm:col-span-1">
                <.input field={item[:product]} label="Produto" />
              </div>
              <.input field={item[:quantity]} type="number" label="Quantidade" />
              <%!-- com Ecto, o preço é do tipo `Money` e leva `value={Money.input_value(...)}` --%>
              <.input field={item[:price]} label="Preço (R$)" inputmode="decimal" />
              <div class="pt-6">
                <.button
                  type="button"
                  variant="ghost"
                  phx-click="remove-item"
                  phx-value-index={item.index}
                  aria-label={"Remover o item #{item.index + 1}"}
                >
                  <.icon name="lucide-trash" />
                </.button>
              </div>
            </div>
          </.inputs_for>
          <div>
            <.button type="button" phx-click="add-item">
              <.icon name="lucide-plus" class="size-4" /> Adicionar item
            </.button>
          </div>
        </.fieldset>
        <div class="flex justify-end gap-2">
          <.button variant="ghost" navigate={~p"/design-system/preview/lista"}>Cancelar</.button>
          <.button variant="primary" phx-disable-with="Salvando…">Salvar pedido</.button>
        </div>
      </.form>
    </div>
    """
  end

  def screen(%{id: "formulario", variant: "escolha"} = assigns) do
    choice = Map.get_lazy(assigns, :choice, &new_choice/0)
    missing? = choice.submitted? and choice.params["customer_id"] == ""
    errors = if missing?, do: [customer_id: {"escolha um cliente", []}], else: []

    assigns =
      assign(assigns,
        customers: choice.found,
        total: choice.total,
        submitted?: choice.submitted?,
        search: to_form(%{"q" => choice.term}),
        form: to_form(choice.params, as: :purchase, errors: errors)
      )

    ~H"""
    <div class="mx-auto w-full max-w-xl space-y-4">
      <.header>Novo pedido</.header>
      <.error_summary :if={@submitted?} form={@form} fields={[customer_id: "Cliente"]} />
      <.form
        for={@search}
        id="customer-search"
        phx-change="search-customers"
        phx-submit="search-customers"
        novalidate
      >
        <.input
          field={@search[:q]}
          type="search"
          label="Buscar por nome ou e-mail"
          phx-debounce="300"
        />
      </.form>
      <p aria-live="polite" class="text-sm text-base-content/70">
        <span :if={@total == 0}>Nenhum cliente encontrado.</span>
        <span :if={@total == 1}>1 cliente encontrado.</span>
        <span :if={@total > 1}>{@total} clientes encontrados.</span>
        <span :if={@total > 5}>Escreva mais para ver os outros.</span>
      </p>
      <.form
        for={@form}
        id="purchase-form"
        phx-change="validate"
        phx-submit="save"
        class="space-y-3"
        novalidate
      >
        <.radio_group
          field={@form[:customer_id]}
          legend="Cliente"
          options={
            for customer <- @customers, do: {"#{customer.name} · #{customer.email}", customer.id}
          }
        />
        <div class="flex justify-end gap-2">
          <.button variant="ghost" navigate={~p"/design-system/preview/lista"}>Cancelar</.button>
          <.button variant="primary" phx-disable-with="Salvando…">Salvar pedido</.button>
        </div>
      </.form>
    </div>
    """
  end

  def screen(%{id: "formulario"} = assigns) do
    params = %{"name" => "", "email" => "ana@", "notes" => "", "person" => "person"}
    errors = [name: {"não pode ficar em branco", []}, email: {"precisa ter um domínio", []}]
    assigns = assign(assigns, form: to_form(params, as: :customer, errors: errors))
    assigns = assign_new(assigns, :submitted?, fn -> true end)

    ~H"""
    <div class="mx-auto w-full max-w-xl space-y-4">
      <.header>Novo cliente</.header>
      <.error_summary :if={@submitted?} form={@form} fields={[name: "Nome", email: "E-mail"]} />
      <.form
        for={@form}
        id="customer-form"
        phx-change="validate"
        phx-submit="save"
        class="space-y-3"
        novalidate
      >
        <.fieldset legend="Contato">
          <.input field={@form[:name]} label="Nome" />
          <.input field={@form[:email]} type="email" label="E-mail" />
          <.input field={@form[:notes]} type="textarea" label="Observações" />
        </.fieldset>
        <.radio_group
          field={@form[:person]}
          legend="Tipo"
          options={[{"Pessoa física", "person"}, {"Empresa", "company"}]}
        />
        <.toggle field={@form[:news]} label="Enviar novidades por e-mail" />
        <div class="flex justify-end gap-2">
          <.button variant="ghost" navigate={~p"/design-system/preview/lista"}>Cancelar</.button>
          <.button variant="primary" phx-disable-with="Salvando…">Salvar cliente</.button>
        </div>
      </.form>
    </div>
    """
  end

  def screen(%{id: "modal", variant: "exclusao"} = assigns) do
    assigns = assign(assigns, addresses: @addresses)

    ~H"""
    <div class="space-y-4">
      <.header>
        Endereços
        <:actions><.button variant="primary">Novo endereço</.button></:actions>
      </.header>
      <.table id="addresses" rows={@addresses}>
        <:col :let={address} label="Nome">{address.name}</:col>
        <:col :let={address} label="Endereço">{address.street}</:col>
        <:action :let={address}>
          <.button variant="ghost" size="sm" phx-click={show_modal("delete-address-#{address.id}")}>
            Excluir<span class="sr-only"> o endereço {address.name}</span>
          </.button>
          <.modal
            id={"delete-address-#{address.id}"}
            variant="danger"
            title="Excluir o endereço?"
            subject={address.name}
            close_label="Voltar"
          >
            Os pedidos já feitos continuam com ele. Essa ação não pode ser desfeita.
            <:actions>
              <.button
                variant="error"
                phx-click={
                  JS.push("delete-address", value: %{id: address.id})
                  |> hide_modal("delete-address-#{address.id}")
                }
              >
                Excluir endereço
              </.button>
            </:actions>
          </.modal>
        </:action>
      </.table>
    </div>
    """
  end

  def screen(%{id: "modal", variant: "exclusao-ampla"} = assigns) do
    assigns = assign_new(assigns, :account, fn -> %{"name" => ""} end)
    assigns = assign(assigns, form: to_form(assigns.account, as: :account))

    ~H"""
    <div class="space-y-4">
      <.header>Conta</.header>
      <.card title="Apagar a conta">
        <p class="text-sm">Os 128 pedidos e os 3 acessos são apagados junto.</p>
        <:actions>
          <.button variant="error" phx-click={show_modal("delete-account")}>Apagar conta</.button>
        </:actions>
      </.card>
      <.modal
        id="delete-account"
        variant="danger"
        title="Apagar a conta?"
        subject="Loja Aurora"
        close_label="Voltar"
      >
        <p>
          Os 128 pedidos e os 3 acessos são apagados. Essa ação não pode ser desfeita.
        </p>
        <.form
          for={@form}
          id="delete-account-form"
          phx-change="validate"
          phx-submit="delete-account"
          class="mt-3"
          novalidate
        >
          <p id="delete-account-instruction" class="mb-2">
            Para confirmar, digite
            <strong class="rounded-field bg-error px-2 py-0.5 text-lg text-error-content">
              excluir
            </strong>
          </p>
          <.input
            field={@form[:name]}
            label="Confirmação"
            aria-describedby="delete-account-instruction"
            autocomplete="off"
            autocapitalize="none"
          />
        </.form>
        <:actions>
          <.button
            variant="error"
            form="delete-account-form"
            disabled={@form[:name].value != "excluir"}
            phx-disable-with="Apagando…"
          >
            Apagar conta
          </.button>
        </:actions>
      </.modal>
    </div>
    """
  end

  def screen(%{id: "modal"} = assigns) do
    assigns = assign(assigns, form: to_form(@delivery, as: :delivery))

    ~H"""
    <div class="space-y-4">
      <.header>
        Pedido 1042
        <:subtitle>Criado em 14/10/2026</:subtitle>
        <:actions>
          <.button variant="primary" phx-click={show_modal("edit-delivery")}>Editar entrega</.button>
        </:actions>
      </.header>
      <.card title="Entrega">
        <.list>
          <:item title="Destinatário">Ana Souza</:item>
          <:item title="Endereço">Rua das Acácias, 120</:item>
          <:item title="Telefone">Não informado</:item>
        </.list>
      </.card>
      <.modal id="edit-delivery" title="Editar a entrega" close_label="Cancelar">
        <.form for={@form} id="delivery-form" phx-submit="save" novalidate>
          <.input field={@form[:name]} label="Destinatário" />
          <.input field={@form[:address]} label="Endereço" />
          <.input field={@form[:phone]} type="tel" label="Telefone" />
        </.form>
        <:actions>
          <.button variant="primary" form="delivery-form" phx-disable-with="Salvando…">
            Salvar entrega
          </.button>
        </:actions>
      </.modal>
    </div>
    """
  end

  def screen(%{id: "etapas", variant: "erro"} = assigns) do
    params = %{"zip" => "0100", "address" => "Rua das Acácias, 120", "shipping" => "normal"}
    errors = [zip: {"precisa ter 8 números", []}]
    assigns = assign(assigns, form: to_form(params, as: :delivery, errors: errors))
    assigns = assign_new(assigns, :submitted?, fn -> true end)

    ~H"""
    <div class="mx-auto w-full max-w-xl space-y-4">
      <.header>Novo pedido</.header>
      <.steps label="Etapas do pedido">
        <:step done>Cliente</:step>
        <:step done>Itens</:step>
        <:step current>Entrega</:step>
        <:step>Revisão</:step>
      </.steps>
      <.error_summary :if={@submitted?} form={@form} fields={[zip: "CEP"]} action="continue" />
      <.form
        for={@form}
        id="delivery-step"
        phx-change="validate"
        phx-submit="next"
        class="space-y-3"
        novalidate
      >
        <.input field={@form[:zip]} label="CEP" inputmode="numeric" />
        <.input field={@form[:address]} label="Endereço" />
        <.radio_group
          field={@form[:shipping]}
          legend="Envio"
          options={[{"Normal, 5 dias", "normal"}, {"Expresso, 1 dia", "express"}]}
        />
        <div class="flex justify-between gap-2">
          <.button variant="ghost" patch={~p"/design-system/preview/etapas?variant=itens"}>
            Voltar
          </.button>
          <.button variant="primary" phx-disable-with="Validando…">Continuar</.button>
        </div>
      </.form>
    </div>
    """
  end

  def screen(%{id: "etapas", variant: "itens"} = assigns) do
    assigns = assign_new(assigns, :order, &new_step_order/0)
    invalid? = Enum.any?(assigns.order["items"], &(ExampleForm.row_errors(&1) != []))
    assigns = assign(assigns, form: ExampleForm.new(assigns.order), invalid?: invalid?)

    ~H"""
    <div class="mx-auto w-full max-w-xl space-y-4">
      <.header>Novo pedido</.header>
      <.steps label="Etapas do pedido">
        <:step done>Cliente</:step>
        <:step current>Itens</:step>
        <:step>Entrega</:step>
        <:step>Revisão</:step>
      </.steps>
      <.alert :if={@invalid?} kind="error" title="Há itens para corrigir">
        Veja os campos marcados abaixo.
      </.alert>
      <.form for={@form} id="items-step" phx-change="validate" phx-submit="next" class="space-y-3" novalidate>
        <.fieldset legend="Itens">
          <.inputs_for :let={item} field={@form[:items]}>
            <div class="grid grid-cols-[1fr_1fr_auto] items-start gap-x-2 border-b border-base-300 sm:grid-cols-[1fr_6rem_8rem_auto]">
              <div class="col-span-3 sm:col-span-1">
                <.input field={item[:product]} label="Produto" />
              </div>
              <.input field={item[:quantity]} type="number" label="Quantidade" />
              <%!-- com Ecto, o preço é do tipo `Money` e leva `value={Money.input_value(...)}` --%>
              <.input field={item[:price]} label="Preço (R$)" inputmode="decimal" />
              <div class="pt-6">
                <.button
                  type="button"
                  variant="ghost"
                  phx-click="remove-item"
                  phx-value-index={item.index}
                  aria-label={"Remover o item #{item.index + 1}"}
                >
                  <.icon name="lucide-trash" />
                </.button>
              </div>
            </div>
          </.inputs_for>
          <div>
            <.button type="button" phx-click="add-item">
              <.icon name="lucide-plus" class="size-4" /> Adicionar item
            </.button>
          </div>
        </.fieldset>
        <div class="flex justify-between gap-2">
          <.button variant="ghost" patch={~p"/design-system/preview/etapas"}>Voltar</.button>
          <.button variant="primary" phx-disable-with="Validando…">Continuar</.button>
        </div>
      </.form>
    </div>
    """
  end

  def screen(%{id: "etapas", variant: "revisao"} = assigns) do
    assigns = assign(assigns, items: @order_items)

    ~H"""
    <div class="mx-auto w-full max-w-xl space-y-4">
      <.header>Novo pedido</.header>
      <.steps label="Etapas do pedido">
        <:step done>Cliente</:step>
        <:step done>Itens</:step>
        <:step done>Entrega</:step>
        <:step current>Revisão</:step>
      </.steps>
      <.card title="Cliente">
        <.list>
          <:item title="Nome">Ana Souza</:item>
          <:item title="E-mail">ana@example.com</:item>
        </.list>
        <:actions>
          <.button variant="ghost" size="sm" patch={~p"/design-system/preview/etapas"}>
            Alterar<span class="sr-only"> o cliente</span>
          </.button>
        </:actions>
      </.card>
      <section class="space-y-2">
        <div class="flex items-center justify-between gap-2">
          <h2 class="text-lg font-semibold">Itens</h2>
          <.button variant="ghost" size="sm" patch={~p"/design-system/preview/etapas?variant=itens"}>
            Alterar<span class="sr-only"> os itens</span>
          </.button>
        </div>
        <.table id="review-items" rows={@items}>
          <:col :let={item} label="Produto">{item.product}</:col>
          <:col :let={item} label="Quantidade" numeric>{item.quantity}</:col>
          <:col :let={item} label="Preço" numeric>{item.price}</:col>
          <:col :let={item} label="Total" numeric>{item.total}</:col>
        </.table>
      </section>
      <.card title="Entrega">
        <.list>
          <:item title="Endereço">Rua das Acácias, 120, 01001-000</:item>
          <:item title="Envio">Normal, 5 dias</:item>
        </.list>
        <:actions>
          <.button variant="ghost" size="sm" patch={~p"/design-system/preview/etapas?variant=erro"}>
            Alterar<span class="sr-only"> a entrega</span>
          </.button>
        </:actions>
      </.card>
      <div class="flex justify-between gap-2">
        <.button variant="ghost" patch={~p"/design-system/preview/etapas?variant=erro"}>Voltar</.button>
        <.button variant="primary" phx-click="send-order" phx-disable-with="Enviando…">
          Enviar pedido
        </.button>
      </div>
    </div>
    """
  end

  def screen(%{id: "etapas"} = assigns) do
    params = %{"name" => "Ana Souza", "email" => "ana@example.com"}
    assigns = assign(assigns, form: to_form(params, as: :customer))

    ~H"""
    <div class="mx-auto w-full max-w-xl space-y-4">
      <.header>Novo pedido</.header>
      <.steps label="Etapas do pedido">
        <:step current>Cliente</:step>
        <:step>Itens</:step>
        <:step>Entrega</:step>
        <:step>Revisão</:step>
      </.steps>
      <.form
        for={@form}
        id="customer-step"
        phx-change="validate"
        phx-submit="next"
        class="space-y-3"
        novalidate
      >
        <.input field={@form[:name]} label="Nome" />
        <.input field={@form[:email]} type="email" label="E-mail" />
        <div class="flex justify-between gap-2">
          <.button variant="ghost" navigate={~p"/design-system/preview/lista"}>Cancelar</.button>
          <.button variant="primary" phx-disable-with="Validando…">Continuar</.button>
        </div>
      </.form>
    </div>
    """
  end

  def screen(%{id: "sucesso"} = assigns) do
    ~H"""
    <div class="mx-auto w-full max-w-xl space-y-4">
      <.header>
        Pedido enviado
        <:subtitle>Pedido 1043</:subtitle>
      </.header>
      <.alert kind="success" title="Recebemos o pedido">
        O comprovante chega a ana@example.com em alguns minutos.
      </.alert>
      <.card title="Resumo">
        <.list>
          <:item title="Cliente">Ana Souza</:item>
          <:item title="Envio">Normal, 5 dias</:item>
          <:item title="Total">R$ 249,90</:item>
        </.list>
      </.card>
      <div class="flex flex-wrap justify-end gap-2">
        <.button variant="ghost" navigate={~p"/design-system/preview/etapas"}>Fazer outro pedido</.button>
        <.button variant="primary" navigate={~p"/design-system/preview/detalhe"}>
          Acompanhar o pedido
        </.button>
      </div>
    </div>
    """
  end

  def screen(%{id: "configuracoes"} = assigns) do
    params = %{"name" => "Ana Souza", "language" => "pt", "weekly" => true}
    assigns = assign_new(assigns, :account, fn -> %{"name" => ""} end)

    # the default of the attribute is a tab of the detail screen
    tab = if assigns[:tab] in @settings_tabs, do: assigns.tab, else: "perfil"

    assigns =
      assign(assigns,
        tab: tab,
        invoices: @invoices,
        password_form: to_form(%{}, as: :password),
        form: to_form(params, as: :profile),
        delete_form: to_form(assigns.account, as: :account)
      )

    ~H"""
    <div class="mx-auto w-full max-w-2xl space-y-4">
      <.header>Configurações</.header>
      <.tabs label="Seções">
        <:tab patch={~p"/design-system/preview/configuracoes"} active={@tab == "perfil"}>
          Perfil
        </:tab>
        <:tab
          patch={~p"/design-system/preview/configuracoes?tab=seguranca"}
          active={@tab == "seguranca"}
        >
          Segurança
        </:tab>
        <:tab
          patch={~p"/design-system/preview/configuracoes?tab=cobranca"}
          active={@tab == "cobranca"}
        >
          Cobrança
        </:tab>
      </.tabs>
      <.card :if={@tab == "perfil"} title="Perfil">
        <.form for={@form} id="profile-form" phx-submit="save-profile" novalidate>
          <.input field={@form[:name]} label="Nome" />
          <.input
            field={@form[:language]}
            type="select"
            label="Idioma"
            options={[{"Português", "pt"}, {"English", "en"}]}
          />
          <.toggle field={@form[:weekly]} label="Resumo semanal por e-mail" />
          <div class="flex justify-end">
            <.button variant="primary" phx-disable-with="Salvando…">Salvar perfil</.button>
          </div>
        </.form>
      </.card>
      <.card :if={@tab == "seguranca"} title="Senha">
        <.form for={@password_form} id="password-form" phx-submit="save-password" novalidate>
          <.input
            field={@password_form[:current]}
            type="password"
            label="Senha atual"
            autocomplete="current-password"
          />
          <.input
            field={@password_form[:new]}
            type="password"
            label="Nova senha"
            autocomplete="new-password"
          />
          <.input
            field={@password_form[:confirmation]}
            type="password"
            label="Repita a nova senha"
            autocomplete="new-password"
          />
          <div class="flex justify-end">
            <.button variant="primary" phx-disable-with="Salvando…">Salvar senha</.button>
          </div>
        </.form>
      </.card>
      <.card :if={@tab == "cobranca"} title="Plano">
        <p class="text-sm">Pro, R$ 49 por mês. Próxima cobrança em 01/11/2026.</p>
        <:actions>
          <.button>Mudar de plano</.button>
        </:actions>
      </.card>
      <.card :if={@tab == "cobranca"} title="Forma de pagamento">
        <p class="text-sm">Cartão com final 4242, válido até 08/2028.</p>
        <:actions>
          <.button>Trocar o cartão</.button>
        </:actions>
      </.card>
      <.card :if={@tab == "cobranca"} title="Faturas">
        <.table id="invoices" rows={@invoices}>
          <:col :let={invoice} label="Data">{invoice.date}</:col>
          <:col :let={invoice} label="Valor">{invoice.total}</:col>
          <:col label="Situação"><.status_badge kind="success">Pago</.status_badge></:col>
        </.table>
      </.card>
      <.card :if={@tab == "perfil"} title="Apagar a conta">
        <p class="text-sm">Os dados são removidos e não podem ser recuperados.</p>
        <:actions>
          <.button variant="error" phx-click={show_modal("delete-account")}>Apagar conta</.button>
        </:actions>
      </.card>
      <.modal
        :if={@tab == "perfil"}
        id="delete-account"
        variant="danger"
        title="Apagar a conta?"
        subject="Ana Souza"
        close_label="Voltar"
      >
        <p>Os dados são removidos. Essa ação não pode ser desfeita.</p>
        <.form
          for={@delete_form}
          id="delete-account-form"
          phx-change="validate"
          phx-submit="delete-account"
          class="mt-3"
          novalidate
        >
          <p id="delete-account-instruction" class="mb-2">
            Para confirmar, digite
            <strong class="rounded-field bg-error px-2 py-0.5 text-lg text-error-content">
              excluir
            </strong>
          </p>
          <.input
            field={@delete_form[:name]}
            label="Confirmação"
            aria-describedby="delete-account-instruction"
            autocomplete="off"
            autocapitalize="none"
          />
        </.form>
        <:actions>
          <.button
            variant="error"
            form="delete-account-form"
            disabled={@delete_form[:name].value != "excluir"}
            phx-disable-with="Apagando…"
          >
            Apagar conta
          </.button>
        </:actions>
      </.modal>
    </div>
    """
  end

  def screen(%{id: "landing"} = assigns) do
    ~H"""
    <div class="space-y-6">
      <.navbar>
        <:start><.logo src={@logo} /></:start>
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

  def screen(%{id: "produto", variant: "esgotado"} = assigns) do
    assigns = assign(assigns, photos: @photos)

    ~H"""
    <div class="space-y-4">
      <.breadcrumbs>
        <:item navigate="/design-system">Calçados</:item>
        <:item>Tênis de corrida</:item>
      </.breadcrumbs>
      <.header>Tênis de corrida</.header>
      <div class="grid grid-cols-1 gap-6 md:grid-cols-2">
        <.carousel id="product-photos" label="Fotos do produto">
          <:item :for={photo <- @photos}>
            <.mask src={photo.src} alt={photo.alt} shape="square" class="aspect-square w-full" />
          </:item>
        </.carousel>
        <div class="space-y-3">
          <div class="flex items-center gap-2">
            <.rating name="product-score" label="Nota média" value={4} readonly />
            <span class="text-sm">420 avaliações</span>
          </div>
          <p>
            <span class="text-3xl font-bold">R$ 329</span>
            <.badge color="warning">Esgotado</.badge>
          </p>
          <.button variant="primary" size="lg" disabled aria-describedby="sold-out-reason">
            <.icon name="lucide-shopping-bag" class="size-5" /> Adicionar à sacola
          </.button>
          <p id="sold-out-reason" class="text-sm text-base-content/70">
            Sem estoque em todas as numerações.
            <.text_link href="#">Ver outros calçados</.text_link>
          </p>
          <.accordion id="product-details">
            <:item title="Descrição" open>Leve, com amortecimento para treinos longos.</:item>
            <:item title="Trocas">Até 30 dias, sem custo.</:item>
          </.accordion>
        </div>
      </div>
    </div>
    """
  end

  def screen(%{id: "produto"} = assigns) do
    assigns = assign(assigns, photos: @photos, form: to_form(%{"size" => "39"}, as: :item))

    ~H"""
    <div class="space-y-4">
      <.breadcrumbs>
        <:item navigate="/design-system">Calçados</:item>
        <:item>Tênis de corrida</:item>
      </.breadcrumbs>
      <.header>Tênis de corrida</.header>
      <div class="grid grid-cols-1 gap-6 md:grid-cols-2">
        <.carousel id="product-photos" label="Fotos do produto">
          <:item :for={photo <- @photos}>
            <.mask src={photo.src} alt={photo.alt} shape="square" class="aspect-square w-full" />
          </:item>
        </.carousel>
        <div class="space-y-3">
          <div class="flex items-center gap-2">
            <.rating name="product-score" label="Nota média" value={4} readonly />
            <span class="text-sm">420 avaliações</span>
          </div>
          <p>
            <span class="text-3xl font-bold">R$ 329</span>
            <span class="text-sm text-base-content/70 line-through">R$ 399</span>
            <.badge color="success">Oferta</.badge>
          </p>
          <.form for={@form} id="buy-form" phx-submit="add-to-cart" class="space-y-3" novalidate>
            <.radio_group
              field={@form[:size]}
              legend="Numeração"
              options={[{"38", "38"}, {"39", "39"}, {"40", "40"}]}
            />
            <.button variant="primary" size="lg">
              <span class="contents phx-submit-loading:hidden">
                <.icon name="lucide-shopping-bag" class="size-5" /> Adicionar à sacola
              </span>
              <span class="hidden phx-submit-loading:contents">Adicionando…</span>
            </.button>
          </.form>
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
    assigns = assign(assigns, plans: @plans, form: to_form(%{"yearly" => false}, as: :billing))

    ~H"""
    <div class="space-y-4">
      <.header>
        Planos
        <:subtitle>Troque de plano quando quiser</:subtitle>
      </.header>
      <.form for={@form} id="billing-form" phx-change="change-billing" novalidate>
        <.toggle field={@form[:yearly]} label="Cobrança anual (2 meses grátis)" />
      </.form>
      <div class="grid grid-cols-1 gap-4 md:grid-cols-3">
        <.card
          :for={plan <- @plans}
          title={plan.name}
          class={plan.recommended && "border-2 border-primary"}
        >
          <.badge :if={plan.recommended} color="primary">Recomendado</.badge>
          <.badge :if={plan.current} color="neutral">Plano atual</.badge>
          <p><span class="text-3xl font-bold">{plan.price}</span> por mês</p>
          <ul class="space-y-1 text-sm">
            <li :for={feature <- plan.features} class="flex items-center gap-2">
              <.icon name="lucide-check" class="size-4 text-success" /> {feature}
            </li>
          </ul>
          <:actions>
            <.button variant={if plan.recommended, do: "primary"} disabled={plan.current}>
              {plan.action}
            </.button>
          </:actions>
        </.card>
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
      <.header>Pedidos</.header>
      <p aria-live="polite" class="sr-only">Carregando os pedidos</p>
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
    <div class="space-y-4">
      <.header>Pedidos</.header>
      <.empty_state title="Você não tem acesso a esta página" icon="lucide-lock">
        Peça acesso a quem administra a conta.
        <:actions>
          <.button variant="primary" navigate="/design-system">Voltar ao início</.button>
        </:actions>
      </.empty_state>
    </div>
    """
  end

  def screen(%{id: "offline"} = assigns) do
    assigns = assign(assigns, orders: @orders)

    ~H"""
    <div class="space-y-4">
      <.header>Pedidos</.header>
      <.alert kind="warning" title="Sem conexão">
        Os dados abaixo podem estar desatualizados.
        <:actions><.loading size="sm" label="Reconectando" /></:actions>
      </.alert>
      <.table id="offline-orders" rows={@orders}>
        <:col :let={order} label="Pedido">{order.id}</:col>
        <:col :let={order} label="Cliente">{order.customer}</:col>
      </.table>
    </div>
    """
  end

  defp empty_upload do
    %Phoenix.LiveView.Socket{}
    |> Phoenix.LiveView.allow_upload(:receipt, upload_options())
    |> then(& &1.assigns.uploads.receipt)
  end
end
