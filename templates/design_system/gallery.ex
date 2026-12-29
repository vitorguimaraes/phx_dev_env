defmodule __APP_WEB_MODULE__.DesignSystem.Gallery do
  @moduledoc """
  The examples of the component sections: each component of the catalog with its variants, sizes, colors and
  states. Text of classes is written in full so Tailwind generates them.
  """
  use __APP_WEB_MODULE__, :html

  alias __APP_WEB_MODULE__.DesignSystem.Screens

  @colors ~w(neutral primary secondary accent info success warning error)
  @sizes ~w(xs sm md lg xl)
  @photo "data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='240' height='160'%3E%3Crect width='240' height='160' fill='%23889'/%3E%3C/svg%3E"
  @photo2 "data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='240' height='160'%3E%3Crect width='240' height='160' fill='%23667'/%3E%3Ccircle cx='120' cy='80' r='40' fill='%23ccd'/%3E%3C/svg%3E"

  attr :id, :string, required: true, doc: "the component"
  attr :month, Date, required: true
  attr :selected_date, Date, required: true
  attr :page, :integer, required: true
  attr :upload, Phoenix.LiveView.UploadConfig, required: true, doc: "of the upload example"

  def demo(assigns) do
    assigns = assign(assigns, colors: @colors, sizes: @sizes, photo: @photo, photo2: @photo2)
    render_demo(assigns)
  end

  defp render_demo(%{id: "button"} = assigns) do
    ~H"""
    <.row label="Uso recomendado">
      <.button variant="primary"><.icon name="lucide-plus" class="size-4" /> Novo pedido</.button>
      <.button><.icon name="lucide-download" class="size-4" /> Exportar</.button>
      <.button variant="error"><.icon name="lucide-trash" class="size-4" /> Excluir</.button>
    </.row>
    <.row label="Estados">
      <.button variant="primary" disabled>Desabilitado</.button>
      <.button variant="primary" disabled><.loading size="sm" label="Salvando" /> Salvando</.button>
      <.button aria-label="Apagar"><.icon name="lucide-trash" class="size-4" /></.button>
      <.button navigate={~p"/design-system"}>Com navigate</.button>
    </.row>
    <.variations id="button">
      <.row label="Variantes">
        <.button>Padrão</.button>
        <.button
          :for={variant <- ["primary", "secondary", "accent", "neutral", "info", "success"]}
          variant={variant}
        >
          {variant}
        </.button>
        <.button variant="warning">warning</.button>
        <.button variant="error">error</.button>
        <.button variant="outline">outline</.button>
        <.button variant="ghost">ghost</.button>
        <.button variant="link">link</.button>
      </.row>
      <.row label="Tamanhos">
        <.button :for={size <- @sizes} variant="primary" size={size}>{size}</.button>
      </.row>
    </.variations>
    """
  end

  defp render_demo(%{id: "dropdown"} = assigns) do
    ~H"""
    <div class="min-h-56">
      <.row label="Aberto: a ação que apaga por último">
        <.dropdown id="demo-dropdown" label="Ações" open>
          <:item on_click="noop">Editar pedido</:item>
          <:item on_click="noop">Duplicar</:item>
          <:item navigate={~p"/design-system"}>Com navigate</:item>
          <:item on_click="noop" danger>Excluir</:item>
        </.dropdown>
      </.row>
    </div>
    <.row label="Fechado, alinhado ao fim">
      <.dropdown id="demo-dropdown-end" label="Mais" align="end">
        <:item on_click="noop">Exportar</:item>
      </.dropdown>
    </.row>
    """
  end

  defp render_demo(%{id: "fab"} = assigns) do
    ~H"""
    <div class="relative h-40 rounded-box border border-dashed border-base-300 [transform:translateZ(0)]">
      <.fab label="Novo">
        <:action>
          <.button aria-label="Novo pedido"><.icon name="lucide-package" class="size-5" /></.button>
        </:action>
        <:action>
          <.button aria-label="Novo cliente"><.icon name="lucide-user" class="size-5" /></.button>
        </:action>
      </.fab>
    </div>
    """
  end

  defp render_demo(%{id: "modal"} = assigns) do
    ~H"""
    <div class="rounded-box bg-neutral/40 p-4">
      <.modal
        id="demo-modal-inline"
        variant="danger"
        title="Cancelar o pedido?"
        subject="Pedido 1042"
        close_label="Manter pedido"
        inline
      >
        O valor volta para o cartão em até 7 dias. Essa ação não pode ser desfeita.
        <:actions><.button variant="error">Cancelar pedido</.button></:actions>
      </.modal>
    </div>
    <.button phx-click={show_modal("demo-modal")}>Abrir o modal</.button>
    <.modal id="demo-modal" variant="danger" title="Apagar o pedido?">
      Essa ação não pode ser desfeita.
      <:actions><.button variant="error">Apagar</.button></:actions>
    </.modal>
    <.button phx-click={show_modal("demo-modal-form")}>Abrir com formulário</.button>
    <.modal id="demo-modal-form" title="Editar o pedido">
      <form id="demo-modal-save" phx-submit="save-demo-modal">
        <.input id="demo-note" name="note" value="" label="Observação" />
      </form>
      <:actions>
        <.button variant="primary" form="demo-modal-save">Salvar e fechar</.button>
      </:actions>
    </.modal>
    """
  end

  defp render_demo(%{id: "swap"} = assigns) do
    ~H"""
    <.row label="Girar, virar e sem efeito">
      <.swap :for={effect <- ["rotate", "flip", "none"]} label={"Som, #{effect}"} effect={effect}>
        <:on><.icon name="lucide-volume-2" /></:on>
        <:off><.icon name="lucide-volume-x" /></:off>
      </.swap>
    </.row>
    """
  end

  defp render_demo(%{id: "theme-controller"} = assigns) do
    ~H"""
    <.theme_controller theme="dark" label="Ver no tema dark" />
    """
  end

  defp render_demo(%{id: "accordion"} = assigns) do
    ~H"""
    <.accordion id="demo-accordion">
      <:item title="Como funciona?" open>Você cria um pedido e acompanha o envio.</:item>
      <:item title="Posso cancelar?">Sim, até o envio.</:item>
    </.accordion>
    """
  end

  defp render_demo(%{id: "avatar"} = assigns) do
    ~H"""
    <.row label="Tamanhos">
      <.avatar :for={size <- @sizes} alt="Ana Souza" initials="AS" size={size} />
    </.row>
    <.row label="Formas, imagem e presença">
      <.avatar alt="Círculo" src={@photo2} />
      <.avatar alt="Squircle" src={@photo2} shape="squircle" />
      <.avatar alt="Quadrado" src={@photo2} shape="square" />
      <.avatar alt="Online" initials="JL" presence="online" />
      <.avatar alt="Offline" initials="MG" presence="offline" />
    </.row>
    """
  end

  defp render_demo(%{id: "badge"} = assigns) do
    ~H"""
    <.row label="Status de um pedido">
      <.badge color="warning"><.icon name="lucide-clock" class="size-3" /> Pendente</.badge>
      <.badge color="info"><.icon name="lucide-truck" class="size-3" /> Enviado</.badge>
      <.badge color="success"><.icon name="lucide-check" class="size-3" /> Entregue</.badge>
      <.badge color="error"><.icon name="lucide-x" class="size-3" /> Cancelado</.badge>
    </.row>
    <.variations id="badge">
      <.row :for={variant <- ["solid", "soft", "outline", "dash"]} label={variant}>
        <.badge variant={variant}>padrão</.badge>
        <.badge :for={color <- @colors} color={color} variant={variant}>{color}</.badge>
      </.row>
      <.row label="Ghost e tamanhos">
        <.badge variant="ghost">ghost</.badge>
        <.badge :for={size <- @sizes} size={size} color="primary">{size}</.badge>
      </.row>
    </.variations>
    """
  end

  defp render_demo(%{id: "status-badge"} = assigns) do
    ~H"""
    <.row label="Os cinco tipos">
      <.status_badge kind="neutral">Rascunho</.status_badge>
      <.status_badge kind="info">Enviado</.status_badge>
      <.status_badge kind="success">Pago</.status_badge>
      <.status_badge kind="warning">Aguardando</.status_badge>
      <.status_badge kind="error">Cancelado</.status_badge>
    </.row>
    """
  end

  defp render_demo(%{id: "bulk-actions"} = assigns) do
    ~H"""
    <.bulk_actions count={3} on_clear="noop">
      <.button size="sm">Exportar</.button>
      <.button size="sm" variant="error">Apagar</.button>
    </.bulk_actions>
    """
  end

  defp render_demo(%{id: "upload"} = assigns) do
    ~H"""
    <form id="demo-upload-form" phx-change="noop" phx-submit="noop">
      <.upload upload={@upload} label="Comprovante" hint="PDF ou imagem até 2 MB" />
    </form>
    """
  end

  defp render_demo(%{id: "card"} = assigns) do
    ~H"""
    <div class="grid gap-3 sm:grid-cols-2">
      <.card title="Com borda">
        Conteúdo do cartão.
        <:actions><.button variant="primary" size="sm">Ação</.button></:actions>
      </.card>
      <.card title="Tracejado" variant="dash" size="sm">Tamanho sm.</.card>
      <.card title="Sem borda" variant="plain" class="shadow-sm">Com sombra.</.card>
      <.card>
        <:figure><img src={@photo} alt="Exemplo" class="w-full" /></:figure>
        Com figura.
      </.card>
    </div>
    """
  end

  defp render_demo(%{id: "carousel"} = assigns) do
    ~H"""
    <.carousel id="demo-carousel" label="Exemplo">
      <:item><img src={@photo} alt="Primeira" class="h-40 w-full object-cover" /></:item>
      <:item><img src={@photo2} alt="Segunda" class="h-40 w-full object-cover" /></:item>
    </.carousel>
    """
  end

  defp render_demo(%{id: "chat"} = assigns) do
    ~H"""
    <.chat>
      <:message author="Ana" time="12:45">O pedido já saiu?</:message>
      <:message author="Você" side="end" color="primary" note="Lida">Saiu hoje cedo.</:message>
      <:message author="Ana" color="neutral">Ótimo, obrigada!</:message>
    </.chat>
    <.variations id="chat">
      <.chat>
        <:message :for={color <- @colors} author={color} side="end" color={color}>
          Balão {color}
        </:message>
      </.chat>
    </.variations>
    """
  end

  defp render_demo(%{id: "collapse"} = assigns) do
    ~H"""
    <.collapse id="demo-collapse" title="Detalhes técnicos">Identificador 8f2a-91c.</.collapse>
    <.collapse id="demo-collapse-open" title="Já aberto" open>Conteúdo visível.</.collapse>
    """
  end

  defp render_demo(%{id: "countdown"} = assigns) do
    ~H"""
    <.row label="Valores">
      <.countdown value={5} label="dias" />
      <.countdown value={42} label="segundos" />
      <.countdown value={128} label="vagas" />
    </.row>
    """
  end

  defp render_demo(%{id: "diff"} = assigns) do
    ~H"""
    <.diff label="Antes e depois">
      <:first>
        <div class="grid h-full place-content-center bg-primary text-4xl font-bold text-primary-content">
          Antes
        </div>
      </:first>
      <:second>
        <div class="grid h-full place-content-center bg-base-200 text-4xl font-bold">Depois</div>
      </:second>
    </.diff>
    """
  end

  defp render_demo(%{id: "hover3d"} = assigns) do
    ~H"""
    <.hover_3d class="mx-auto">
      <div class="rounded-box bg-primary p-10 text-primary-content">Passe o ponteiro</div>
    </.hover_3d>
    """
  end

  defp render_demo(%{id: "hovergallery"} = assigns) do
    ~H"""
    <.hover_gallery images={[%{src: @photo, alt: "Frente"}, %{src: @photo2, alt: "Verso"}]} />
    """
  end

  defp render_demo(%{id: "kbd"} = assigns) do
    ~H"""
    <.row label="Tamanhos">
      <.kbd :for={size <- @sizes} size={size}>Ctrl {size}</.kbd>
    </.row>
    <p class="text-sm">
      Salve com
      <.kbd size="sm">Ctrl</.kbd>
      <.kbd size="sm">S</.kbd>
    </p>
    """
  end

  defp render_demo(%{id: "list"} = assigns) do
    ~H"""
    <.list>
      <:item title="Cliente">Ana Souza</:item>
      <:item title="Total">R$ 249,90</:item>
    </.list>
    """
  end

  defp render_demo(%{id: "stat"} = assigns) do
    ~H"""
    <.stats>
      <:stat title="Pedidos" value="128" description="12% a mais" />
      <:stat title="Receita" value="R$ 32 mil" />
    </.stats>
    """
  end

  defp render_demo(%{id: "status"} = assigns) do
    ~H"""
    <.row label="Cores">
      <.status label="padrão" />
      <.status :for={color <- @colors} label={color} color={color} />
    </.row>
    <.row label="Tamanhos">
      <.status :for={size <- @sizes} label={size} size={size} color="success" />
    </.row>
    """
  end

  defp render_demo(%{id: "table"} = assigns) do
    assigns = assign(assigns, orders: Screens.orders())

    ~H"""
    <.table id="demo-table" rows={@orders}>
      <:col :let={order} label="Pedido">{order.id}</:col>
      <:col :let={order} label="Cliente">{order.customer}</:col>
      <:col :let={order} label="Status">
        <.status_badge kind={order.kind}>{order.status}</.status_badge>
      </:col>
      <:col :let={order} label="Total" numeric>{order.total}</:col>
    </.table>
    <.row label="Com seleção">
      <div class="w-full">
        <.table
          id="demo-table-selection"
          rows={@orders}
          selected={["1041"]}
          select_label={&"o pedido #{&1.id}"}
          on_select="noop"
          on_select_all="noop"
        >
          <:col :let={order} label="Pedido">{order.id}</:col>
          <:col :let={order} label="Cliente">{order.customer}</:col>
        </.table>
      </div>
    </.row>
    """
  end

  defp render_demo(%{id: "textrotate"} = assigns) do
    ~H"""
    <p class="text-2xl font-bold">
      Feito para <.text_rotate words={["lojas", "clínicas", "escolas"]} />
    </p>
    """
  end

  defp render_demo(%{id: "timeline"} = assigns) do
    ~H"""
    <.timeline>
      <:event time="09:12" done>Pedido criado</:event>
      <:event time="09:20" done>Pagamento aprovado</:event>
      <:event time="amanhã">Envio</:event>
    </.timeline>
    """
  end

  defp render_demo(%{id: "breadcrumbs"} = assigns) do
    ~H"""
    <.breadcrumbs>
      <:item navigate="/design-system">Início</:item>
      <:item navigate="/design-system">Pedidos</:item>
      <:item>Pedido 1042</:item>
    </.breadcrumbs>
    """
  end

  defp render_demo(%{id: "dock"} = assigns) do
    ~H"""
    <div class="relative h-24 [transform:translateZ(0)]">
      <.dock label="Principal">
        <:item label="Início" icon="lucide-house" navigate="/design-system" active />
        <:item label="Pedidos" icon="lucide-package" navigate="/design-system" />
        <:item label="Conta" icon="lucide-user" navigate="/design-system" />
      </.dock>
    </div>
    """
  end

  defp render_demo(%{id: "link"} = assigns) do
    ~H"""
    <.variations id="link">
      <.row label="Cores">
        <.text_link href="#">padrão</.text_link>
        <.text_link :for={color <- @colors} href="#" color={color}>{color}</.text_link>
        <.text_link href="#" hover>sublinha no hover</.text_link>
      </.row>
    </.variations>
    """
  end

  defp render_demo(%{id: "menu"} = assigns) do
    ~H"""
    <.menu class="w-56 border border-base-300">
      <:item icon="lucide-package" active>Pedidos</:item>
      <:item icon="lucide-users">Clientes</:item>
      <:item icon="lucide-settings">Ajustes</:item>
    </.menu>
    <.menu horizontal>
      <:item active>Início</:item>
      <:item>Preços</:item>
    </.menu>
    """
  end

  defp render_demo(%{id: "navbar"} = assigns) do
    ~H"""
    <.navbar class="rounded-box border border-base-300">
      <:start><.logo class="h-6 w-auto" /></:start>
      <:center>
        <.menu horizontal class="max-sm:hidden">
          <:item active>Painel</:item>
          <:item>Pedidos</:item>
          <:item>Clientes</:item>
        </.menu>
      </:center>
      <:actions><.avatar alt="Ana Souza" initials="AS" size="sm" /></:actions>
    </.navbar>
    """
  end

  defp render_demo(%{id: "pagination"} = assigns) do
    ~H"""
    <.pagination page={@page} total_pages={12} />
    """
  end

  defp render_demo(%{id: "steps"} = assigns) do
    ~H"""
    <.steps label="Compra">
      <:step done>Carrinho</:step>
      <:step current>Pagamento</:step>
      <:step>Envio</:step>
    </.steps>
    <.steps label="Vertical" vertical color="success">
      <:step done>Feito</:step>
      <:step>Pendente</:step>
    </.steps>
    """
  end

  defp render_demo(%{id: "tab"} = assigns) do
    ~H"""
    <.tabs :for={variant <- ["border", "lift", "box"]} label={variant} variant={variant}>
      <:tab patch={~p"/design-system/preview/componentes"} active>Perfil</:tab>
      <:tab patch={~p"/design-system/preview/componentes"}>Segurança</:tab>
    </.tabs>
    <.tabs :for={size <- @sizes} label={size} variant="box" size={size}>
      <:tab patch={~p"/design-system/preview/componentes"} active>{size}</:tab>
    </.tabs>
    """
  end

  defp render_demo(%{id: "alert"} = assigns) do
    ~H"""
    <p class="text-xs text-base-content/70">Dentro da página: suave</p>
    <.alert kind="info">A loja fecha às 14h hoje.</.alert>
    <.alert kind="warning" title="Restam 2 unidades no estoque.">
      Reponha antes do fim de semana.
      <:actions><.button size="sm">Repor</.button></:actions>
    </.alert>
    <.alert kind="error">O pagamento foi recusado. Tente outro cartão.</.alert>
    <p class="text-xs text-base-content/70">Flutuando sobre a página: sólido</p>
    <.alert kind="success" variant="solid">Pedido salvo.</.alert>
    <.variations id="alert">
      <div :for={variant <- ["soft", "solid", "outline", "dash"]} class="space-y-2">
        <p class="text-xs text-base-content/70">{variant}</p>
        <.alert :for={kind <- ["info", "success", "warning", "error"]} kind={kind} variant={variant}>
          Aviso {kind}.
        </.alert>
      </div>
    </.variations>
    """
  end

  defp render_demo(%{id: "error-summary"} = assigns) do
    errors = [name: {"não pode ficar em branco", []}, email: {"precisa ter um domínio", []}]
    assigns = assign(assigns, form: to_form(%{}, as: :summary, errors: errors))

    ~H"""
    <.error_summary form={@form} fields={[name: "Nome", email: "E-mail"]} />
    <.error_summary form={@form} fields={[email: "E-mail"]} action="continue" />
    """
  end

  defp render_demo(%{id: "flash"} = assigns) do
    ~H"""
    <div class="relative h-44 [transform:translateZ(0)]">
      <.flash id="demo-flash" kind={:info} title="Pronto">Pedido salvo.</.flash>
    </div>
    """
  end

  defp render_demo(%{id: "empty-state"} = assigns) do
    ~H"""
    <.empty_state title="Nenhum pedido ainda">
      Os pedidos aparecem aqui.
      <:actions><.button variant="primary">Criar pedido</.button></:actions>
    </.empty_state>
    """
  end

  defp render_demo(%{id: "loading"} = assigns) do
    ~H"""
    <.row label="Tipos">
      <.loading
        :for={type <- ["spinner", "dots", "ring", "ball", "bars", "infinity"]}
        type={type}
        label={type}
      />
    </.row>
    <.row label="Tamanhos">
      <.loading :for={size <- @sizes} size={size} label={size} />
    </.row>
    """
  end

  defp render_demo(%{id: "progress"} = assigns) do
    ~H"""
    <div class="space-y-1">
      <p class="text-sm">Importando 64 de 100 produtos</p>
      <.progress label="Importando produtos" value={64} color="primary" />
    </div>
    <.variations id="progress">
      <.progress label="Indeterminado" />
      <.progress label="padrão" value={40} />
      <.progress :for={color <- @colors} label={color} value={70} color={color} />
    </.variations>
    """
  end

  defp render_demo(%{id: "radialprogress"} = assigns) do
    ~H"""
    <.row label="Valores e cores">
      <.radial_progress label="padrão" value={20} />
      <.radial_progress
        :for={color <- ["primary", "success", "warning", "error"]}
        label={color}
        value={70}
        color={color}
      />
    </.row>
    """
  end

  defp render_demo(%{id: "skeleton"} = assigns) do
    ~H"""
    <div class="flex items-center gap-3">
      <.skeleton class="size-12 shrink-0 rounded-full" />
      <div class="w-full space-y-2">
        <.skeleton class="h-4 w-1/2" />
        <.skeleton class="h-4 w-full" />
      </div>
    </div>
    """
  end

  defp render_demo(%{id: "toast"} = assigns) do
    ~H"""
    <div class="relative h-32 rounded-box border border-dashed border-base-300 [transform:translateZ(0)]">
      <.toast position="bottom-end">
        <.alert kind="success">Arquivo enviado.</.alert>
      </.toast>
    </div>
    """
  end

  defp render_demo(%{id: "tooltip"} = assigns) do
    ~H"""
    <div class="flex flex-wrap gap-3 overflow-x-clip px-10 py-8">
      <.tooltip text="Baixar planilha">
        <.button size="sm" aria-label="Baixar planilha">
          <.icon name="lucide-download" class="size-4" />
        </.button>
      </.tooltip>
    </div>
    <.variations id="tooltip">
      <div class="flex flex-wrap gap-3 overflow-x-clip px-10 py-8">
        <.tooltip
          :for={position <- ["top", "bottom", "left", "right"]}
          text={position}
          position={position}
        >
          <.button size="sm">{position}</.button>
        </.tooltip>
        <.tooltip :for={color <- @colors} text={color} color={color}>
          <.button size="sm">{color}</.button>
        </.tooltip>
      </div>
    </.variations>
    """
  end

  defp render_demo(%{id: "calendar"} = assigns) do
    ~H"""
    <.calendar month={@month} selected={@selected_date} />
    """
  end

  defp render_demo(%{id: "checkbox"} = assigns) do
    ~H"""
    <.input id="demo-check" name="demo_check" type="checkbox" label="Desmarcado" />
    <.input id="demo-checked" name="demo_checked" type="checkbox" label="Marcado" checked />
    <.input
      id="demo-check-error"
      name="demo_check_error"
      type="checkbox"
      label="Com erro"
      errors={["precisa ser aceito"]}
    />
    <.variations id="checkbox">
      <.row label="Cores">
        <input
          :for={
            class <- [
              "checkbox-primary",
              "checkbox-secondary",
              "checkbox-accent",
              "checkbox-success",
              "checkbox-warning",
              "checkbox-error"
            ]
          }
          type="checkbox"
          class={["checkbox", class]}
          aria-label={class}
          checked
        />
      </.row>
    </.variations>
    """
  end

  defp render_demo(%{id: "fieldset"} = assigns) do
    ~H"""
    <.fieldset legend="Endereço">
      <.input id="demo-city" name="city" value="" label="Cidade" />
      <.input id="demo-street" name="street" value="" label="Rua" />
    </.fieldset>
    """
  end

  defp render_demo(%{id: "fileinput"} = assigns) do
    ~H"""
    <.file_input id="demo-file" name="file" label="Comprovante (PDF até 2 MB)" accept=".pdf" />
    <.file_input
      :for={size <- ["xs", "sm", "lg"]}
      id={"demo-file-#{size}"}
      name={"file_#{size}"}
      label={size}
      size={size}
      color="primary"
    />
    <.file_input id="demo-file-off" name="file_off" label="Desabilitado" disabled />
    """
  end

  defp render_demo(%{id: "filter"} = assigns) do
    ~H"""
    <.filter name="demo-filter" label="Status" options={["Pagos", "Pendentes", "Enviados"]} />
    """
  end

  defp render_demo(%{id: "input"} = assigns) do
    ~H"""
    <div>
      <.input id="demo-input" name="a" value="" label="E-mail" placeholder="nome@exemplo.com" />
      <p class="text-sm text-base-content/70">Enviamos o código de rastreio para este endereço.</p>
    </div>
    <.input
      id="demo-input-error"
      name="c"
      value="6012"
      label="CEP"
      errors={["Digite os 8 números do CEP."]}
    />
    <label class="input w-full">
      <.icon name="lucide-search" class="size-4" />
      <input type="search" name="q" placeholder="Buscar pedido" aria-label="Buscar pedido" />
    </label>
    <div class="flex flex-col gap-1">
      <.label for="demo-price">Preço</.label>
      <label class="input w-full">
        <span class="label">R$</span>
        <input id="demo-price" name="price" inputmode="decimal" value="120,00" />
      </label>
    </div>
    <.input id="demo-input-off" name="d" value="PED-1042" label="Código do pedido" disabled />
    <.variations id="input">
      <.input id="demo-input-date" name="e" type="date" value="2026-10-14" label="Data" />
      <.row label="Tamanhos">
        <input class="input input-xs" aria-label="xs" placeholder="xs" />
        <input class="input input-sm" aria-label="sm" placeholder="sm" />
        <input class="input input-md" aria-label="md" placeholder="md" />
        <input class="input input-lg" aria-label="lg" placeholder="lg" />
        <input class="input input-xl" aria-label="xl" placeholder="xl" />
      </.row>
    </.variations>
    """
  end

  defp render_demo(%{id: "label"} = assigns) do
    ~H"""
    <div class="flex flex-col gap-1">
      <.label for="demo-coupon">Cupom</.label>
      <input id="demo-coupon" class="input" />
    </div>
    <label class="floating-label">
      <span>Rótulo flutuante</span>
      <input class="input w-full" placeholder="Rótulo flutuante" />
    </label>
    """
  end

  defp render_demo(%{id: "radio"} = assigns) do
    ~H"""
    <.radio_group
      name="demo-plan"
      legend="Plano"
      options={[{"Mensal", "month"}, {"Anual", "year"}]}
      value="month"
    />
    <.radio_group
      name="demo-plan-error"
      legend="Com erro"
      options={[{"Mensal", "month"}, {"Anual", "year"}]}
      errors={["escolha um plano"]}
    />
    <.variations id="radio">
      <.row label="Cores e tamanhos">
        <.radio_group
          :for={{color, size} <- Enum.zip(@colors, Stream.cycle(@sizes))}
          name={"demo-radio-#{color}"}
          legend={"#{color} #{size}"}
          options={[{"", "a"}]}
          value="a"
          color={color}
          size={size}
        />
      </.row>
    </.variations>
    """
  end

  defp render_demo(%{id: "range"} = assigns) do
    ~H"""
    <.range name="demo-price" label="Preço máximo: R$ 250" value={250} max={500} />
    <.range
      :for={size <- ["xs", "sm", "lg"]}
      name={"demo-#{size}"}
      label={size}
      value={60}
      size={size}
    />
    <.range name="demo-success" label="success" value={30} color="success" />
    """
  end

  defp render_demo(%{id: "rating"} = assigns) do
    ~H"""
    <.row label="Editável e somente leitura">
      <.rating name="demo-score" label="Sua nota" value={3} />
      <.rating name="demo-average" label="Nota média" value={4} readonly />
    </.row>
    """
  end

  defp render_demo(%{id: "select"} = assigns) do
    ~H"""
    <.input
      id="demo-select"
      name="plan"
      type="select"
      label="Plano"
      prompt="Escolha"
      options={[{"Mensal", "month"}, {"Anual", "year"}]}
      value=""
    />
    <.input
      id="demo-select-error"
      name="plan_error"
      type="select"
      label="Com erro"
      options={[{"Mensal", "month"}]}
      value="month"
      errors={["não está disponível"]}
    />
    """
  end

  defp render_demo(%{id: "textarea"} = assigns) do
    ~H"""
    <.input id="demo-textarea" name="bio" type="textarea" value="" label="Sobre você" />
    <.input
      id="demo-textarea-error"
      name="bio_error"
      type="textarea"
      value="oi"
      label="Com erro"
      errors={["é curto demais"]}
    />
    """
  end

  defp render_demo(%{id: "toggle"} = assigns) do
    ~H"""
    <.toggle name="demo-off" label="Desligado" />
    <.toggle name="demo-on" label="Ligado" checked />
    <.toggle name="demo-disabled" label="Desabilitado" disabled />
    <.variations id="toggle">
      <.row label="Cores e tamanhos">
        <.toggle :for={color <- @colors} name={"demo-#{color}"} label={color} color={color} checked />
      </.row>
      <.row label="">
        <.toggle :for={size <- @sizes} name={"demo-size-#{size}"} label={size} size={size} />
      </.row>
    </.variations>
    """
  end

  defp render_demo(%{id: "validator"} = assigns) do
    ~H"""
    <.validator
      id="demo-user"
      name="user"
      label="Usuário"
      hint="De 3 a 30 letras minúsculas"
      pattern="[a-z]{3,30}"
      required
    />
    <.validator
      id="demo-mail"
      name="mail"
      label="E-mail"
      type="email"
      hint="Um e-mail válido"
      value="ana@"
      required
    />
    """
  end

  defp render_demo(%{id: "divider"} = assigns) do
    ~H"""
    <.divider>ou</.divider>
    <.divider color="primary">primary</.divider>
    <div class="flex h-16 items-center">
      <span class="grow text-center">Antes</span>
      <.divider horizontal />
      <span class="grow text-center">Depois</span>
    </div>
    """
  end

  defp render_demo(%{id: "drawer"} = assigns) do
    ~H"""
    <.drawer id="demo-drawer" label="Menu" class="h-48 [transform:translateZ(0)]">
      <:side>Pedidos</:side>
      <label for="demo-drawer" class="btn">Abrir o menu</label>
    </.drawer>
    """
  end

  defp render_demo(%{id: "footer"} = assigns) do
    ~H"""
    <.footer class="rounded-box">
      <nav>
        <h2 class="footer-title">Produto</h2>
        <.text_link href="#" hover>Preços</.text_link>
      </nav>
      <nav>
        <h2 class="footer-title">Empresa</h2>
        <.text_link href="#" hover>Sobre</.text_link>
      </nav>
    </.footer>
    """
  end

  defp render_demo(%{id: "header"} = assigns) do
    ~H"""
    <.header>
      Pedidos
      <:subtitle>Últimos 30 dias</:subtitle>
      <:actions><.button variant="primary">Novo pedido</.button></:actions>
    </.header>
    """
  end

  defp render_demo(%{id: "hero"} = assigns) do
    ~H"""
    <.hero class="bg-base-200 py-6">
      <h3 class="text-2xl font-bold">Seus pedidos em um lugar</h3>
      <.button variant="primary" class="btn btn-primary mt-3">Começar</.button>
    </.hero>
    """
  end

  defp render_demo(%{id: "icon"} = assigns) do
    ~H"""
    <.row label="Tamanhos">
      <.icon
        :for={class <- ["size-3", "size-4", "size-5", "size-6", "size-8"]}
        name="lucide-package"
        class={class}
      />
    </.row>
    """
  end

  defp render_demo(%{id: "indicator"} = assigns) do
    ~H"""
    <.row label="Cores">
      <.indicator
        :for={color <- ["primary", "secondary", "accent", "error"]}
        label="3"
        color={color}
      >
        <.button size="sm">{color}</.button>
      </.indicator>
    </.row>
    """
  end

  defp render_demo(%{id: "join"} = assigns) do
    ~H"""
    <.join>
      <input class="input join-item" aria-label="Buscar" placeholder="Buscar" />
      <button type="button" class="btn join-item">Buscar</button>
    </.join>
    <.join vertical>
      <button type="button" class="btn join-item">Um</button>
      <button type="button" class="btn join-item">Dois</button>
    </.join>
    """
  end

  defp render_demo(%{id: "logo"} = assigns) do
    ~H"""
    <.logo class="h-12 w-auto" />
    """
  end

  defp render_demo(%{id: "mask"} = assigns) do
    ~H"""
    <.row label="Formas">
      <.mask
        :for={
          shape <- [
            "squircle",
            "heart",
            "hexagon",
            "hexagon-2",
            "decagon",
            "pentagon",
            "diamond",
            "square",
            "circle",
            "star",
            "star-2",
            "triangle"
          ]
        }
        src={@photo2}
        alt={shape}
        shape={shape}
        class="size-14 object-cover"
      />
    </.row>
    """
  end

  defp render_demo(%{id: "stack"} = assigns) do
    ~H"""
    <.stack>
      <div class="card card-border bg-base-100 p-6">Novo</div>
      <div class="card card-border bg-base-200 p-6">Antigo</div>
      <div class="card card-border bg-base-300 p-6">Mais antigo</div>
    </.stack>
    """
  end

  defp render_demo(%{id: "mockup"} = assigns) do
    ~H"""
    <.mockup_browser url="exemplo.com.br">Página do produto</.mockup_browser>
    <.mockup_code>
      <:line>mix setup</:line>
      <:line prefix=">">pronto</:line>
    </.mockup_code>
    <.mockup_window>Janela</.mockup_window>
    <div class="flex justify-center overflow-hidden">
      <.mockup_phone>App</.mockup_phone>
    </div>
    """
  end

  attr :id, :string, required: true, doc: "the component"
  slot :inner_block, required: true

  # every color, style and size, closed: the recommended use comes first
  defp variations(assigns) do
    ~H"""
    <details id={"variations-#{@id}"} class="group" phx-mounted={JS.ignore_attributes(["open"])}>
      <summary class="inline-flex min-h-8 cursor-pointer list-none items-center gap-1.5 text-sm font-semibold">
        <.icon name="lucide-chevron-right" class="size-4 group-open:rotate-90" /> Todas as variações
      </summary>
      <div class="mt-3 space-y-3">{render_slot(@inner_block)}</div>
    </details>
    """
  end

  attr :label, :string, required: true
  slot :inner_block, required: true

  defp row(assigns) do
    ~H"""
    <div>
      <p :if={@label != ""} class="mb-1 text-xs text-base-content/70">{@label}</p>
      <div class="flex flex-wrap items-center gap-2">{render_slot(@inner_block)}</div>
    </div>
    """
  end
end
