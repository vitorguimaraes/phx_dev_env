defmodule __APP_WEB_MODULE__.DesignSystem.Catalog do
  @moduledoc """
  Every component of the project: the ones of daisyUI, plus the project's own. It drives the
  component sections of the page and `design/componentes/<id>.md`. The attributes are not written here:
  they are read from the component's declarations. `rule` is optional: the one thing
  to get right, shown next to the example.
  """
  alias __APP_WEB_MODULE__.CoreComponents, as: Core
  alias __APP_WEB_MODULE__.UI.Actions
  alias __APP_WEB_MODULE__.UI.Brand
  alias __APP_WEB_MODULE__.UI.DataDisplay
  alias __APP_WEB_MODULE__.UI.DataInput
  alias __APP_WEB_MODULE__.UI.Feedback
  alias __APP_WEB_MODULE__.UI.Layout
  alias __APP_WEB_MODULE__.UI.Mockup
  alias __APP_WEB_MODULE__.UI.Navigation

  @groups [
    {"acoes", "Ações"},
    {"exibicao", "Exibição de dados"},
    {"navegacao", "Navegação"},
    {"retorno", "Retorno"},
    {"entrada", "Entrada"},
    {"layout", "Layout"},
    {"mockups", "Mockups"}
  ]

  def groups, do: @groups
  def all, do: actions() ++ display() ++ navigation() ++ feedback() ++ input() ++ layout()
  def get(id), do: Enum.find(all(), &(&1.id == id))
  def group(group), do: Enum.filter(all(), &(&1.group == group))

  defp actions do
    [
      entry("button", "Botão", "acoes", Core, :button,
        when: "Disparar uma ação. Para ir a outra página, use com `navigate`.",
        rule:
          "`primary` conclui a tarefa da tela, uma por área. As outras ações visíveis vão sem `variant`; `ghost` é para cancelar, voltar e ações de barra; `error` só apaga ou cancela algo, inclusive na confirmação. O rótulo começa pelo verbo. O botão de salvar leva `phx-disable-with=\"Salvando…\"` (com ícone, veja os estados); dentro de um `<.form>`, o que não envia leva `type=\"button\"`. `class` troca todas as classes do botão: para ocupar a largura, ponha-o em um `flex flex-col`.",
        when_not: "Texto que só leva a outro lugar no meio de um parágrafo: use `link`.",
        states:
          "Normal, hover, foco, desabilitado (`disabled`), enviando (`phx-disable-with`). Em botão com ícone, que o `phx-disable-with` apagaria, use dois `<span>`: o do ícone e rótulo com `contents phx-submit-loading:hidden`, e o do aviso com `hidden phx-submit-loading:contents`. Com `phx-click`, troque nos dois por `phx-click-loading`.",
        keyboard: "Tab foca; Enter e Espaço acionam.",
        example: ~S"""
        <.button variant="primary" phx-disable-with="Salvando…">Salvar</.button>
        <.button phx-click="export"><.icon name="lucide-download" class="size-4" /> Exportar</.button>
        <.button variant="ghost" navigate="/">Cancelar</.button>
        """,
        forbidden:
          "Mais de um botão `primary` por área; botão só com ícone sem `aria-label`; `secondary` para a ação secundária; `secondary`, `accent`, `neutral`, `info`, `success`, `warning`, `outline` e `link` nas telas do app sem um pedido explícito."
      ),
      entry("dropdown", "Menu suspenso", "acoes", Actions, :dropdown,
        when: "Poucas ações ou opções secundárias de um mesmo item.",
        rule:
          "Cada item é uma ação (`on_click`) ou um link (`navigate`, `patch`, `href`), sem `<button>` escrito à mão. A ação que apaga fica por último, com `danger`.",
        when_not: "A ação principal da tela, ou uma lista longa: use botão ou `select`.",
        states: "Fechado e aberto; fecha ao clicar fora ou ao escolher uma ação.",
        keyboard: "Tab foca o botão; Enter abre e fecha; Tab percorre os itens.",
        example: ~S"""
        <.dropdown id="order-actions" label="Ações">
          <:item on_click="duplicate">Duplicar</:item>
          <:item navigate="/">Ver histórico</:item>
          <:item on_click={show_modal("delete-order")} danger>Excluir</:item>
        </.dropdown>
        """,
        forbidden: "Esconder a ação principal dentro dele."
      ),
      entry("modal", "Modal", "acoes", Actions, :modal,
        when: "Confirmar que se apaga ou cancela algo, ou editar até 3 campos sem sair da tela.",
        rule:
          "Se dá para desfazer, não confirme: execute e avise com `flash`. Ao apagar ou cancelar um item, o título faz a pergunta e o botão repete o verbo, nunca \"Sim\" e \"Não\". Se for irreversível e amplo (conta, muitos itens), diga a consequência e peça para digitar “excluir”, mostrado em destaque. O que apaga ou cancela se confirma com `variant=\"danger\"`, e o nome do que vai embora vai em `subject`, fora do título. Com formulário, o botão de salvar leva `form` com o id dele, e a LiveView fecha com `push_hide_modal(socket, id)` só depois de salvar.",
        when_not:
          "Edição com mais de 3 campos, ou que se queira abrir por link: use uma página de formulário.",
        states:
          "Fechado e aberto. Abre com o foco no primeiro campo ou, sem campo, no botão que fecha.",
        keyboard: "Esc fecha; Tab percorre só o que está dentro.",
        example: ~S"""
        <.button phx-click={show_modal("cancel-order")}>Cancelar pedido</.button>
        <.modal
          id="cancel-order"
          variant="danger"
          title="Cancelar o pedido?"
          subject="Pedido 1042"
          close_label="Manter pedido"
        >
          O valor volta para o cartão em até 7 dias. Essa ação não pode ser desfeita.
          <:actions>
            <.button variant="error" phx-click="cancel" phx-disable-with="Cancelando…">
              Cancelar pedido
            </.button>
          </:actions>
        </.modal>

        <.modal id="edit-order" title="Editar o pedido">
          <.form for={@form} id="edit-order-form" phx-submit="save">
            <.input field={@form[:note]} label="Observação" />
          </.form>
          <:actions>
            <.button variant="primary" form="edit-order-form" phx-disable-with="Salvando…">
              Salvar pedido
            </.button>
          </:actions>
        </.modal>
        """,
        forbidden:
          "`data-confirm`; modal sobre modal; abrir sozinho ao carregar a página; modal só para dizer que deu certo."
      ),
      entry("bulk-actions", "Ações em massa", "acoes", Actions, :bulk_actions,
        when: "Agir sobre vários itens marcados em uma tabela.",
        rule:
          "Fica acima da tabela e só aparece com algo marcado. A ação que apaga confirma em `modal`, com a quantidade.",
        when_not: "Ação sobre um item só: fica na linha ou no detalhe.",
        states: "Oculta sem seleção; com a quantidade, as ações e \"Limpar seleção\".",
        keyboard: "Tab percorre as ações; a quantidade é anunciada.",
        example: ~S"""
        <.bulk_actions count={length(@selected)}>
          <.button size="sm" phx-click="export">Exportar</.button>
          <.button size="sm" variant="error" phx-click={show_modal("delete-orders")}>Apagar</.button>
        </.bulk_actions>
        """,
        forbidden: "Ações que não usam a seleção."
      ),
      entry("swap", "Alternar", "acoes", Actions, :swap,
        when: "Alternar entre dois estados representados por ícones.",
        when_not: "Uma configuração com nome: use `toggle`.",
        states: "Marcado e desmarcado.",
        keyboard: "Tab foca; Espaço alterna.",
        example: ~S"""
        <.swap label="Som" name="sound">
          <:on><.icon name="lucide-volume-2" /></:on>
          <:off><.icon name="lucide-volume-x" /></:off>
        </.swap>
        """,
        forbidden: "Sem `label`: o ícone sozinho não diz o que muda."
      ),
      entry("fab", "Botão flutuante", "acoes", Actions, :fab,
        when: "A ação de criar em telas de celular com listas longas.",
        when_not: "Desktop, formulários ou quando já há um botão visível para a mesma ação.",
        states: "Fechado e aberto (no foco).",
        keyboard: "Tab foca o botão e abre; Tab percorre as ações.",
        example: ~S"""
        <.fab label="Novo">
          <:action><.button aria-label="Novo pedido"><.icon name="lucide-plus" /></.button></:action>
        </.fab>
        """,
        forbidden: "Cobrir conteúdo sem deixar espaço no fim da página; ações sem rótulo."
      ),
      entry("theme-controller", "Controle de tema", "acoes", Actions, :theme_controller,
        when: "Experimentar outro tema só nesta página, com CSS puro.",
        when_not: "O seletor do app: use `Layouts.theme_toggle/1`, que lembra a escolha.",
        states: "Marcado aplica o tema.",
        keyboard: "Tab foca; Espaço alterna.",
        example: ~S"""
        <.theme_controller theme="dark" label="Ver no escuro" />
        """,
        forbidden: "Nomes de tema que não existem em design/tokens.json."
      )
    ]
  end

  defp display do
    [
      entry("table", "Tabela", "exibicao", Core, :table,
        when: "Muitos itens com as mesmas colunas.",
        rule:
          "O status usa `status_badge`, e a coluna de número leva `numeric`. A moldura, a rolagem e as linhas empilhadas no celular já vêm prontas. Para marcar linhas, use `selected` com a lista da página, nunca com `stream`, junto de `bulk_actions`. O que aparece sem nenhuma linha vai no slot `:empty`, também com `stream`: um `empty_state` com a ação de criar o primeiro item ou, com busca ou filtro, a de limpar. Com título próprio, use um `h2` acima da tabela, nunca um `card` em volta.",
        when_not: "Um item só: use `list`.",
        states:
          "Vazia (slot `:empty` com `empty-state`), carregando, linha clicável (`row_click`), com seleção.",
        keyboard: "As caixas de seleção, os links e os botões das linhas recebem foco.",
        example: ~S"""
        <.table id="orders" rows={@rows}>
          <:col :let={order} label="Cliente">{order.name}</:col>
          <:col :let={order} label="Status">
            <.status_badge kind="success">{order.status}</.status_badge>
          </:col>
          <:col :let={order} label="Total" numeric>{order.total}</:col>
        </.table>
        """,
        forbidden:
          "Tabela sem cabeçalho; outra moldura em volta; rolagem horizontal da página inteira."
      ),
      entry("badge", "Selo", "exibicao", DataDisplay, :badge,
        when: "Categoria ou marcação curta de um item.",
        rule:
          "O status não é categoria: use `status_badge`, que fica ao lado do título na tela do item.",
        when_not: "Status (use `status-badge`) e ações: um selo não é clicável.",
        states: "Cores conforme a categoria.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.badge>Calçados</.badge>
        <.badge color="primary">Novo</.badge>
        """,
        forbidden: "Comunicar algo só pela cor: o texto diz o que é."
      ),
      entry("status-badge", "Selo de status", "exibicao", DataDisplay, :status_badge,
        when: "O status de um item: pedido, pagamento, tarefa.",
        rule:
          "`kind` define a cor e o ícone, e o texto diz o status. Cada recurso traduz os seus status para `kind` em uma única função, e o mesmo status aparece igual em todas as telas. Na tela do item, fica ao lado do título.",
        when_not: "Categoria ou marcação que não é status: use `badge`.",
        states:
          "`neutral` (rascunho), `info` (em andamento), `success` (concluído), `warning` (aguardando), `error` (cancelado ou com falha).",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.status_badge kind="success">Pago</.status_badge>
        <.status_badge kind="warning">Aguardando</.status_badge>
        """,
        forbidden: "Escolher cor e ícone à mão para um status."
      ),
      entry("stat", "Indicadores", "exibicao", DataDisplay, :stats,
        when: "Poucos números que resumem a situação.",
        rule: "No máximo quatro por linha. A comparação diz com o quê.",
        when_not: "Detalhe de um item ou muitos valores: use `list` ou `table`.",
        states: "Normal; carregando com `skeleton`.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.stats>
          <:stat title="Pedidos" value="128" description="12% a mais que no mês passado" />
          <:stat title="Receita" value="R$ 32 mil" />
        </.stats>
        """,
        forbidden: "Número sem unidade ou sem período."
      ),
      entry("card", "Cartão", "exibicao", DataDisplay, :card,
        when: "Agrupar um assunto com título e ações.",
        rule: "Um assunto por cartão. Ações no rodapé, à direita.",
        when_not: "Envolver a página inteira ou um cartão dentro de outro.",
        states: "Normal; carregando com `skeleton` no lugar do conteúdo.",
        keyboard: "Não recebe foco; as ações dentro dele sim.",
        example: ~S"""
        <.card title="Plano Pro">
          Projetos ilimitados e suporte.
          <:actions><.button variant="primary">Assinar</.button></:actions>
        </.card>
        """,
        forbidden: "Cartão inteiro clicável sem um link dentro."
      ),
      entry("list", "Lista de dados", "exibicao", Core, :list,
        when: "Rótulos e valores de um item.",
        when_not: "Muitos itens com as mesmas colunas: use `table`.",
        states: "Normal; vazio com um texto no valor.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.list>
          <:item title="Cliente">Ana Souza</:item>
          <:item title="Total">R$ 120,00</:item>
        </.list>
        """,
        forbidden: "Valor sem rótulo."
      ),
      entry("avatar", "Avatar", "exibicao", DataDisplay, :avatar,
        when: "Identificar uma pessoa ou organização.",
        rule: "Sem foto, use as iniciais.",
        when_not: "Imagem de produto ou ilustração.",
        states: "Com imagem, com iniciais, online e offline.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.avatar alt="Ana Souza" initials="AS" presence="online" />
        """,
        forbidden: "`alt` vazio ou genérico."
      ),
      entry("status", "Ponto de status", "exibicao", DataDisplay, :status,
        when: "Um indicador pequeno ao lado de um texto.",
        when_not: "Quando não há texto ao lado: use `badge`.",
        states: "Cores semânticas.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <span class="flex items-center gap-2"><.status color="success" label="Online" /> Online</span>
        """,
        forbidden: "Ser o único sinal do estado."
      ),
      entry("timeline", "Linha do tempo", "exibicao", DataDisplay, :timeline,
        when: "Histórico de eventos ou etapas já datadas.",
        when_not: "Progresso de um fluxo que a pessoa está preenchendo: use `steps`.",
        states: "Concluído e pendente.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.timeline>
          <:event time="10:00" done>Pedido criado</:event>
          <:event time="12:30">Envio</:event>
        </.timeline>
        """,
        forbidden: "Estado só pela cor."
      ),
      entry("accordion", "Sanfona", "exibicao", DataDisplay, :accordion,
        when: "Várias seções em que uma por vez interessa, como perguntas frequentes.",
        when_not: "Conteúdo que precisa ser comparado ou que todos precisam ler.",
        states: "Cada item aberto ou fechado.",
        keyboard: "Tab percorre os títulos; Enter abre.",
        example: ~S"""
        <.accordion id="faq">
          <:item title="Como funciona?" open>Você cria um pedido e acompanha o envio.</:item>
          <:item title="Posso cancelar?">Sim, até o envio.</:item>
        </.accordion>
        """,
        forbidden: "Esconder erros ou informações obrigatórias."
      ),
      entry("collapse", "Recolhível", "exibicao", DataDisplay, :collapse,
        when: "Um detalhe opcional que ocuparia espaço demais.",
        when_not: "Várias seções relacionadas: use `accordion`.",
        states: "Aberto e fechado.",
        keyboard: "Tab foca o título; Enter abre.",
        example: ~S"""
        <.collapse id="details" title="Detalhes técnicos">Identificador 8f2a.</.collapse>
        """,
        forbidden: "Esconder campos obrigatórios de um formulário."
      ),
      entry("chat", "Conversa", "exibicao", DataDisplay, :chat,
        when: "Mensagens trocadas entre pessoas ou com um assistente.",
        when_not: "Comentários com formatação ou histórico de eventos: use `timeline`.",
        states: "Enviada, lida (nota abaixo da mensagem).",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.chat>
          <:message author="Ana" time="12:45">Chegou o pedido?</:message>
          <:message author="Você" side="end" color="primary" note="Lida">Chegou.</:message>
        </.chat>
        """,
        forbidden: "Autor identificado só pelo lado ou pela cor."
      ),
      entry("kbd", "Tecla", "exibicao", DataDisplay, :kbd,
        when: "Mostrar um atalho de teclado.",
        when_not: "Código ou comandos: use `font-mono`.",
        states: "Um só.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        Salve com <.kbd>Ctrl</.kbd> <.kbd>S</.kbd>
        """,
        forbidden: "Atalho que não existe."
      ),
      entry("carousel", "Carrossel", "exibicao", DataDisplay, :carousel,
        when: "Poucas imagens do mesmo item, como fotos de um produto.",
        when_not: "Conteúdo importante: o que não aparece costuma não ser visto.",
        states: "Item visível.",
        keyboard: "Tab foca a área; setas rolam.",
        example: ~S"""
        <.carousel id="photos" label="Fotos do produto">
          <:item><div class="flex h-40 w-full items-center justify-center bg-base-200">1</div></:item>
          <:item><div class="flex h-40 w-full items-center justify-center bg-base-300">2</div></:item>
        </.carousel>
        """,
        forbidden: "Passar sozinho."
      ),
      entry("countdown", "Contagem", "exibicao", DataDisplay, :countdown,
        when: "Um número que muda, como o tempo restante.",
        when_not: "Números estáticos.",
        states: "O valor atual.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.countdown value={42} label="segundos restantes" />
        """,
        forbidden: "Criar urgência falsa."
      ),
      entry("diff", "Comparação", "exibicao", DataDisplay, :diff,
        when: "Comparar duas versões da mesma imagem.",
        when_not: "Comparar textos ou dados: use uma tabela.",
        states: "Posição do divisor.",
        keyboard: "Tab foca; o foco revela cada lado.",
        example: ~S"""
        <.diff label="Antes e depois">
          <:first><div class="grid h-full place-content-center bg-base-200">Antes</div></:first>
          <:second><div class="grid h-full place-content-center bg-base-300">Depois</div></:second>
        </.diff>
        """,
        forbidden: "Imagens sem descrição."
      ),
      entry("hover3d", "Cartão 3D", "exibicao", DataDisplay, :hover_3d,
        when: "Destaque decorativo em uma landing page.",
        when_not: "Telas de trabalho, listas e formulários.",
        states: "Inclina no hover.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.hover_3d>
          <figure class="rounded-box bg-base-200 p-10">Cartão</figure>
        </.hover_3d>
        """,
        forbidden: "Informação que só aparece no hover; botões dentro."
      ),
      entry("hovergallery", "Galeria no hover", "exibicao", DataDisplay, :hover_gallery,
        when: "Espiar fotos de um produto em uma grade, no desktop.",
        when_not: "Quando as fotos são necessárias para decidir: não há hover no toque.",
        states: "A foto sob o ponteiro.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.hover_gallery images={[%{src: "/images/logo.svg", alt: "Frente"}]} />
        """,
        forbidden: "Ser a única forma de ver as fotos."
      ),
      entry("textrotate", "Texto rotativo", "exibicao", DataDisplay, :text_rotate,
        when: "Um efeito decorativo em um título de landing page.",
        when_not: "Informação que a pessoa precisa ler.",
        states: "Alterna sozinho.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        Feito para <.text_rotate words={["lojas", "clínicas", "escolas"]} />
        """,
        forbidden: "Mais de um na mesma tela."
      )
    ]
  end

  defp navigation do
    [
      entry("navbar", "Barra superior", "navegacao", Navigation, :navbar,
        when: "Cabeçalho com logo, navegação e conta.",
        rule: "Marca à esquerda, conta à direita. O item atual recebe `aria-current`.",
        when_not: "Barra de ações de uma lista: use `header`.",
        states: "No celular, a navegação vai para um `dropdown` ou `dock`.",
        keyboard: "Tab percorre logo, links e ações.",
        example: ~S"""
        <.navbar>
          <:start><.logo /></:start>
          <:center>
            <.menu horizontal>
              <:item navigate="/" active>Pedidos</:item>
              <:item navigate="/">Clientes</:item>
            </.menu>
          </:center>
          <:actions><.avatar alt="Ana Souza" initials="AS" size="sm" /></:actions>
        </.navbar>
        """,
        forbidden: "Alterar o logo (cor, recorte ou proporção)."
      ),
      entry("menu", "Menu", "navegacao", Navigation, :menu,
        when: "Lista de seções, na lateral ou em uma barra.",
        rule: "O item atual leva `active`, que também põe o `aria-current`.",
        when_not: "Ações de um item: use `dropdown`.",
        states: "Item ativo.",
        keyboard: "Tab percorre os itens.",
        example: ~S"""
        <.menu>
          <:item navigate="/" icon="lucide-package" active>Pedidos</:item>
          <:item navigate="/" icon="lucide-users">Clientes</:item>
        </.menu>
        """,
        forbidden: "Mais de dois níveis."
      ),
      entry("tab", "Abas", "navegacao", Navigation, :tabs,
        when: "Poucas visões do mesmo assunto, cada uma com sua URL (`patch`).",
        rule:
          "Ficam abaixo do `header`. `border` troca o conteúdo da página; `box` filtra uma lista.",
        when_not: "Passos em ordem (use `steps`) ou muitas opções (use `menu`).",
        states: "Aba ativa.",
        keyboard: "Tab percorre; Enter abre.",
        example: ~S"""
        <.tabs label="Conta">
          <:tab patch="/" active>Perfil</:tab>
          <:tab patch="/">Segurança</:tab>
        </.tabs>
        """,
        forbidden: "Abas que disparam ações."
      ),
      entry("breadcrumbs", "Trilha", "navegacao", Navigation, :breadcrumbs,
        when: "Páginas em dois ou mais níveis.",
        rule: "Use a partir do segundo nível.",
        when_not: "Um nível só.",
        states: "A última é a página atual.",
        keyboard: "Tab percorre os links.",
        example: ~S"""
        <.breadcrumbs>
          <:item navigate="/">Início</:item>
          <:item>Pedido 1042</:item>
        </.breadcrumbs>
        """,
        forbidden: "Link para a própria página."
      ),
      entry("pagination", "Paginação", "navegacao", Navigation, :pagination,
        when: "Listas grandes, divididas em páginas.",
        when_not: "Listas curtas.",
        states: "Página atual; anterior e próxima desabilitadas nos extremos.",
        keyboard: "Tab percorre; Enter abre a página.",
        example: ~S"""
        <.pagination page={2} total_pages={8} on_page="page" />
        """,
        forbidden: "Perder os filtros ao trocar de página."
      ),
      entry("steps", "Etapas", "navegacao", Navigation, :steps,
        when: "Um fluxo com três ou mais partes em ordem fixa, quando uma depende da outra.",
        rule:
          "Cada etapa tem URL e valida ao avançar; voltar não perde dados. A última revisa tudo, e o botão diz a ação real (\"Enviar pedido\", não \"Concluir\").",
        when_not:
          "Menos de três partes, ou partes independentes: um formulário só com `fieldset`. Seções vistas em qualquer ordem: `tab`.",
        states: "Concluída, atual, pendente.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.steps label="Compra">
          <:step done>Carrinho</:step>
          <:step current>Pagamento</:step>
          <:step>Envio</:step>
        </.steps>
        """,
        forbidden: "Mais de 6 etapas."
      ),
      entry("dock", "Barra inferior", "navegacao", Navigation, :dock,
        when: "As 3 a 5 seções principais no celular.",
        rule: "Só no celular, com até cinco destinos.",
        when_not: "Desktop, ou ações em vez de destinos.",
        states: "Item ativo.",
        keyboard: "Tab percorre os itens.",
        example: ~S"""
        <.dock label="Principal">
          <:item label="Início" icon="lucide-house" navigate="/" active />
          <:item label="Conta" icon="lucide-user" navigate="/" />
        </.dock>
        """,
        forbidden: "Mais de 5 itens."
      ),
      entry("link", "Link", "navegacao", Navigation, :text_link,
        when: "Ir a outro lugar a partir de um texto.",
        when_not: "Disparar uma ação: use `button`.",
        states: "Normal, hover, foco.",
        keyboard: "Tab foca; Enter segue.",
        example: ~S"""
        <.text_link navigate="/">Voltar ao início</.text_link>
        """,
        forbidden: "Texto como \"clique aqui\"."
      )
    ]
  end

  defp feedback do
    [
      entry("alert", "Aviso", "retorno", Feedback, :alert,
        when: "Uma mensagem que fica na tela, ligada ao conteúdo.",
        rule: "Sólido para avisos que flutuam, suave para avisos dentro da página.",
        when_not: "Confirmação passageira de uma ação: use o `flash`.",
        states: "info, success, warning, error.",
        keyboard: "Só as ações recebem foco.",
        example: ~S"""
        <.alert kind="warning" title="Pagamento pendente">O pedido será enviado após o pagamento.</.alert>
        """,
        forbidden: "Detalhes técnicos ou stack trace no texto."
      ),
      entry("error-summary", "Resumo de erros", "retorno", Feedback, :error_summary,
        when: "No topo de um formulário que não pôde ser salvo ou continuado.",
        rule:
          "Mostre depois de a pessoa tentar: `:submitted?` começa `false` e vira `true` quando " <>
            "salvar falha. Em `fields`, os campos na ordem da tela, cada um com o rótulo dele; o " <>
            "erro de cada um continua abaixo do campo.",
        when_not:
          "Itens que se repetem (o erro vai na linha) ou falha que não é de um campo: use `alert`.",
        states: "Sem erros (não aparece), um campo, vários campos; para salvar ou continuar.",
        keyboard:
          "Recebe o foco depois de um envio que falha, e é assim que o leitor de tela o anuncia: " <>
            "mostre-o só em resposta a um formulário enviado.",
        example: ~S"""
        <%!-- No mount: assign(socket, :submitted?, false). Vira true quando o salvar falha. --%>
        <.error_summary :if={@submitted?} form={@form} fields={[name: "Nome", email: "E-mail"]} />
        <.form for={@form} id="customer-form" phx-change="validate" phx-submit="save" novalidate>
          <.input field={@form[:name]} label="Nome" />
          <.input field={@form[:email]} type="email" label="E-mail" />
        </.form>
        """,
        forbidden: "Escrever outro resumo à mão ou mostrá-lo enquanto a pessoa ainda digita."
      ),
      entry("flash", "Mensagem passageira", "retorno", Core, :flash,
        when: "Retorno de uma ação (`put_flash/3`).",
        rule:
          "Diga o que aconteceu e o que fazer agora. Ao salvar, volte à lista ou ao detalhe com o `flash`. Se a mudança já aparece na tela (ligar, marcar), não avise. O fim de um fluxo (etapas, compra, cadastro) pede uma tela de sucesso: o que houve, o identificador e o próximo passo.",
        when_not: "Erros de campo (vão no campo) ou avisos permanentes (use `alert`).",
        states: "info e error; some ao clicar.",
        keyboard: "O botão de fechar recebe foco.",
        example: ~S"""
        <.flash kind={:info} flash={@flash}>Pedido salvo.</.flash>
        """,
        forbidden: "Chamar `flash_group` fora do `Layouts`."
      ),
      entry("empty-state", "Estado vazio", "retorno", Feedback, :empty_state,
        when: "Lista vazia, filtro sem resultado, erro ou sem permissão.",
        rule: "Explique por que está vazio e ofereça o próximo passo.",
        when_not: "Enquanto carrega: use `skeleton`.",
        states: "Vazio, erro, sem permissão (mudam ícone, texto e ação).",
        keyboard: "As ações recebem foco.",
        example: ~S"""
        <.empty_state title="Nenhum pedido ainda">
          Os pedidos aparecem aqui.
          <:actions><.button variant="primary">Criar pedido</.button></:actions>
        </.empty_state>
        """,
        forbidden: "Tela em branco sem explicar o que fazer."
      ),
      entry("loading", "Carregando", "retorno", Feedback, :loading,
        when: "Uma ação curta em andamento, como dentro de um botão.",
        when_not: "Conteúdo de página: use `skeleton`.",
        states: "Um só.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.loading size="sm" label="Enviando" />
        """,
        forbidden: "Sem `label`; tela inteira bloqueada por um spinner."
      ),
      entry("skeleton", "Esqueleto", "retorno", Feedback, :skeleton,
        when: "Reservar o lugar do conteúdo que vai chegar.",
        rule: "Até 1 segundo, não mostre nada; depois, o esqueleto do conteúdo.",
        when_not: "Ações: use `loading`.",
        states: "Só enquanto carrega.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.skeleton class="h-32 w-full" />
        """,
        forbidden: "Ficar para sempre quando dá erro: troque pelo estado de erro."
      ),
      entry("tooltip", "Dica", "retorno", Feedback, :tooltip,
        when: "Explicar um botão de ícone ou um termo.",
        rule: "Poucas palavras. Nunca esconda nela algo essencial.",
        when_not: "Informação necessária: não há hover no toque.",
        states: "Visível no hover e no foco.",
        keyboard: "Aparece quando o elemento recebe foco.",
        example: ~S"""
        <.tooltip text="Copiar o link">
          <.button size="sm" aria-label="Copiar o link"><.icon name="lucide-link" /></.button>
        </.tooltip>
        """,
        forbidden:
          "Ser o único rótulo de um botão; dica à esquerda ou à direita junto da borda da tela."
      ),
      entry("progress", "Barra de progresso", "retorno", Feedback, :progress,
        when: "Um processo com quantidade conhecida, como um envio.",
        rule: "Use quando o total é conhecido, e escreva quanto já foi.",
        when_not: "Sem saber quanto falta: use `loading`.",
        states: "Valor de 0 ao máximo; sem valor, indeterminado.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.progress label="Envio do arquivo" value={40} color="primary" />
        """,
        forbidden: "Progresso falso."
      ),
      entry("toast", "Pilha de avisos", "retorno", Feedback, :toast,
        when: "Posicionar avisos no canto da tela.",
        when_not: "Mensagens de ações: o `flash` já faz isso.",
        states: "Posições.",
        keyboard: "Segue o conteúdo de dentro.",
        example: ~S"""
        <.toast position="bottom-end"><.alert>Nova mensagem.</.alert></.toast>
        """,
        forbidden: "Cobrir botões da tela."
      ),
      entry("radialprogress", "Progresso circular", "retorno", Feedback, :radial_progress,
        when: "Uma porcentagem em destaque, como uma pontuação.",
        when_not: "Vários itens comparados: use barras.",
        states: "De 0 a 100.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.radial_progress label="Perfil completo" value={70} />
        """,
        forbidden: "Sem o número visível."
      )
    ]
  end

  defp input do
    [
      entry("input", "Campo de texto", "entrada", Core, :input,
        when: "Uma linha de texto, número, e-mail, senha ou data.",
        rule: "O erro diz o que fazer e aparece logo abaixo do campo.",
        when_not: "Texto longo (`textarea`) ou opções fixas (`select`).",
        states: "Vazio, preenchido, foco, erro, desabilitado.",
        keyboard: "Tab foca.",
        example: ~S"""
        <.input field={@form[:email]} type="email" label="E-mail" />
        <p class="text-sm text-base-content/70">Enviamos o código de rastreio para ele.</p>

        <label class="input">
          <.icon name="lucide-search" class="size-4" />
          <input type="search" name="q" placeholder="Buscar pedido" aria-label="Buscar pedido" />
        </label>
        """,
        forbidden: "Placeholder no lugar do rótulo."
      ),
      entry("textarea", "Texto longo", "entrada", Core, :input,
        when: "Várias linhas, como uma descrição.",
        rule: "Altura mínima de três linhas.",
        when_not: "Uma linha: use `input`.",
        states: "Vazio, preenchido, erro.",
        keyboard: "Tab sai do campo.",
        example: ~S"""
        <.input field={@form[:bio]} type="textarea" label="Sobre você" />
        """,
        forbidden: "Limite de caracteres sem avisar."
      ),
      entry("select", "Seleção", "entrada", Core, :input,
        when: "Uma escolha entre 6 ou mais opções já conhecidas.",
        rule: "Até 5 opções, prefira `radio`; acima disso, `select`.",
        when_not:
          "Até 5 opções: use `radio`, que mostra todas. Um registro que cresce com o uso " <>
            "(cliente, produto): busca, como em `design/padroes/formulario-escolha.md`.",
        states: "Vazio (`prompt`), selecionado, erro.",
        keyboard: "Setas trocam; digitar procura.",
        example: ~S"""
        <.input field={@form[:plan]} type="select" label="Plano" options={["Mensal": "month", "Anual": "year"]} />
        """,
        forbidden: "Menu próprio imitando um `select`."
      ),
      entry("checkbox", "Caixa de seleção", "entrada", Core, :input,
        when: "Marcar uma ou várias opções em um formulário, ou aceitar algo.",
        rule:
          "`checkbox` para várias opções, `radio` para uma só, `toggle` para ligar e desligar.",
        when_not: "Ligar e desligar uma configuração: use `toggle`. Uma opção entre várias: `radio`.",
        states: "Marcado, desmarcado, erro, desabilitado.",
        keyboard: "Tab foca; Espaço marca.",
        example: ~S"""
        <.input field={@form[:terms]} type="checkbox" label="Aceito os termos" />
        """,
        forbidden: "Já vir marcada para aceitar algo."
      ),
      entry("radio", "Opções exclusivas", "entrada", DataInput, :radio_group,
        when: "Uma escolha entre 2 a 5 opções visíveis.",
        rule: "Em formulário, use `field`: ele traz o nome, o valor e o erro abaixo das opções.",
        when_not:
          "Muitas opções fixas: use `select`. Um registro entre muitos (o cliente de um " <>
            "pedido): busca, como em `design/padroes/formulario-escolha.md`.",
        states: "Selecionada, erro, desabilitada.",
        keyboard: "Setas trocam a opção.",
        example: ~S"""
        <.radio_group field={@form[:plan]} legend="Plano" options={[{"Mensal", "month"}, {"Anual", "year"}]} />
        """,
        forbidden: "Nenhuma opção padrão quando a escolha é obrigatória e há uma óbvia."
      ),
      entry("toggle", "Chave", "entrada", DataInput, :toggle,
        when: "Ligar ou desligar uma configuração ou um estado, como \"ativo\".",
        rule:
          "Fora de formulário, vale na hora. Em formulário com botão de salvar, vale ao salvar.",
        when_not: "Aceite de termos: use `checkbox`.",
        states: "Ligado, desligado, desabilitado.",
        keyboard: "Tab foca; Espaço alterna.",
        example: ~S"""
        <.toggle name="news" label="Receber novidades" checked />
        """,
        forbidden: "Rótulo que muda conforme o estado."
      ),
      entry("fieldset", "Grupo de campos", "entrada", DataInput, :fieldset,
        when: "Campos que formam um assunto, como um endereço.",
        when_not: "Um campo só.",
        states: "Um só.",
        keyboard: "Segue os campos.",
        example: ~S"""
        <.fieldset legend="Endereço">
          <.input field={@form[:city]} label="Cidade" />
        </.fieldset>
        """,
        forbidden: "Sem `legend`."
      ),
      entry("label", "Rótulo", "entrada", DataInput, :label,
        when: "Nomear um campo montado à mão.",
        when_not: "Com `<.input>`: ele já tem o atributo `label`.",
        states: "Um só.",
        keyboard: "Clicar foca o campo.",
        example: ~S"""
        <.label for="code">Cupom</.label>
        <input id="code" name="code" class="input" />
        """,
        forbidden: "Rótulo sem `for`."
      ),
      entry("validator", "Campo com regra", "entrada", DataInput, :validator,
        when: "Uma regra que o navegador verifica, como tamanho mínimo.",
        when_not: "Regras do servidor: os erros do changeset já aparecem no `input`.",
        states: "Neutro, válido, inválido (mostra a regra).",
        keyboard: "Tab foca.",
        example: ~S"""
        <.validator id="user" name="user" label="Usuário" hint="De 3 a 30 letras" pattern="[a-z]{3,30}" required />
        """,
        forbidden: "Substituir a validação no servidor."
      ),
      entry("fileinput", "Arquivo", "entrada", DataInput, :file_input,
        when: "Enviar arquivo em um formulário comum.",
        when_not: "LiveView com arrastar, progresso e erro por arquivo: use `upload`.",
        states: "Vazio, escolhido, desabilitado.",
        keyboard: "Tab foca; Enter abre o seletor.",
        example: ~S"""
        <.file_input id="receipt" name="receipt" label="Comprovante" accept=".pdf" />
        """,
        forbidden: "Não dizer os formatos e o tamanho aceitos."
      ),
      entry("upload", "Envio de arquivo", "entrada", DataInput, :upload,
        when: "Enviar arquivo em uma LiveView, com arrastar e soltar e progresso.",
        rule:
          "Vai em um `<.form>` com `phx-change` e `phx-submit`. A LiveView chama `allow_upload/3`, com `auto_upload: true`, e no evento `remove-upload`, `cancel_upload/3`. A dica diz os tipos e o tamanho aceitos. O arquivo recusado mostra o motivo, e o enviado, a palavra “Enviado”.",
        when_not: "Página sem LiveView: use `fileinput`.",
        states: "Vazio, enviando com progresso, arquivo recusado, enviado.",
        keyboard:
          "Tab foca a área; Enter ou Espaço abrem a escolha. Cada arquivo tem o botão de remover.",
        example: ~S"""
        <.form for={@form} id="receipt-form" phx-change="validate" phx-submit="save">
          <.upload upload={@uploads.receipt} label="Comprovante" hint="PDF até 2 MB" />
          <.button variant="primary" phx-disable-with="Enviando…">Enviar comprovante</.button>
        </.form>
        """,
        forbidden: "`live_file_input` solto na tela."
      ),
      entry("filter", "Filtro", "entrada", DataInput, :filter,
        when: "Poucas categorias exclusivas acima de uma lista.",
        when_not: "Muitas opções: use `select`.",
        states: "Uma selecionada ou todas.",
        keyboard: "Setas trocam a opção.",
        example: ~S"""
        <.filter name="status" label="Status" options={["Pagos", "Pendentes"]} />
        """,
        forbidden: "Filtrar sem mostrar que há filtro ativo."
      ),
      entry("range", "Intervalo", "entrada", DataInput, :range,
        when: "Um valor aproximado em uma faixa, como preço máximo.",
        when_not: "Valor exato: use `input type=\"number\"`.",
        states: "Valor atual.",
        keyboard: "Setas mudam o valor.",
        example: ~S"""
        <.range name="price" label="Preço máximo" value={50} />
        """,
        forbidden: "Não mostrar o valor escolhido."
      ),
      entry("rating", "Avaliação", "entrada", DataInput, :rating,
        when: "Dar ou mostrar uma nota em estrelas.",
        when_not: "Escalas com texto: use `radio`.",
        states: "Nota atual; somente leitura.",
        keyboard: "Setas trocam a nota.",
        example: ~S"""
        <.rating name="score" label="Sua nota" value={4} />
        """,
        forbidden: "Nota sem a quantidade de avaliações, quando for média."
      ),
      entry("calendar", "Calendário", "entrada", DataInput, :calendar,
        when: "Escolher um dia vendo o mês.",
        when_not: "Datas conhecidas, como nascimento: use `input type=\"date\"`.",
        states: "Hoje, selecionado, outros dias.",
        keyboard:
          "Um Tab chega aos dias; setas andam por dia e semana, Home e End vão às pontas da semana, Page Up e Page Down trocam o mês; Enter seleciona.",
        example: ~S"""
        <%!-- No mount: assign(socket, :today, brasilia_today()). Date.utc_today() já é amanhã a partir das 21h. --%>
        <.calendar month={@today} selected={@today} />
        """,
        forbidden: "Usar outra biblioteca de calendário sem aprovação."
      )
    ]
  end

  defp layout do
    [
      entry("header", "Título de página", "layout", Core, :header,
        when: "O título da página, com subtítulo e ações.",
        rule:
          "Toda tela do app começa com ele: título, subtítulo opcional e as ações à direita, só uma `primary`. `breadcrumbs` vem acima, apenas em telas dentro de outra; o status fica ao lado do título.",
        when_not:
          "Título de cartão: use o `title` do `card`. A landing põe o título no `hero`, e o login, no cartão.",
        states: "Um só.",
        keyboard: "As ações recebem foco.",
        example: ~S"""
        <.header>
          Pedidos
          <:actions><.button variant="primary">Novo pedido</.button></:actions>
        </.header>
        """,
        forbidden: "Dois por página."
      ),
      entry("icon", "Ícone", "layout", Core, :icon,
        when: "Reforçar um rótulo ou um botão. Os nomes são do Lucide (`lucide-...`).",
        when_not: "Decorar texto sem necessidade.",
        states: "Um só; a cor é a do texto.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.icon name="lucide-package" class="size-5" />
        """,
        forbidden: "Outra biblioteca de ícones ou SVG colado na tela."
      ),
      entry("logo", "Logo", "layout", Brand, :logo,
        when: "Identificar o projeto no cabeçalho, no login e no rodapé.",
        when_not: "Como ícone ou enfeite repetido.",
        states: "Com o arquivo enviado, ou o logo do Phoenix.",
        keyboard: "Não recebe foco; dentro de um link, o link sim.",
        example: ~S"""
        <.logo />
        """,
        forbidden: "Recolorir, recortar, distorcer, converter ou redesenhar o logo."
      ),
      entry("divider", "Divisor", "layout", Layout, :divider,
        when: "Separar grupos com um rótulo opcional, como \"ou\".",
        when_not: "Só espaço basta.",
        states: "Um só.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.divider>ou</.divider>
        """,
        forbidden: "Vários seguidos."
      ),
      entry("join", "Elementos unidos", "layout", Layout, :join,
        when: "Controles que formam um só, como busca e botão.",
        when_not: "Botões independentes.",
        states: "Horizontal ou vertical.",
        keyboard: "Tab percorre.",
        example: ~S"""
        <.join><input class="input join-item" aria-label="Buscar" /><button class="btn join-item">Buscar</button></.join>
        """,
        forbidden: "Filhos sem a classe `join-item`."
      ),
      entry("indicator", "Marcador", "layout", Layout, :indicator,
        when: "Uma contagem sobre um botão ou ícone.",
        when_not: "Status em texto: use `badge`.",
        states: "Um só.",
        keyboard: "Segue o elemento marcado.",
        example: ~S"""
        <.indicator label="3"><.button>Mensagens</.button></.indicator>
        """,
        forbidden: "Contagem sem contexto para leitores de tela."
      ),
      entry("drawer", "Gaveta lateral", "layout", Layout, :drawer,
        when: "Navegação ou filtros que não cabem no celular.",
        when_not: "Conteúdo principal.",
        states: "Aberta e fechada.",
        keyboard: "Tab chega ao controle; Espaço abre e fecha.",
        example: ~S"""
        <.drawer id="menu" label="Menu" class="min-h-40">
          <:side>Pedidos</:side>
          <label for="menu" class="btn">Abrir o menu</label>
        </.drawer>
        """,
        forbidden: "Esconder a única navegação no desktop."
      ),
      entry("footer", "Rodapé", "layout", Layout, :footer,
        when: "Links institucionais no fim de páginas públicas.",
        when_not: "Telas internas de trabalho.",
        states: "Empilha no celular.",
        keyboard: "Tab percorre os links.",
        example: ~S"""
        <.footer><nav><h2 class="footer-title">Empresa</h2><a class="link link-hover" href="/">Sobre</a></nav></.footer>
        """,
        forbidden: "Ações importantes só no rodapé."
      ),
      entry("hero", "Destaque", "layout", Layout, :hero,
        when: "A abertura de uma landing page.",
        when_not: "Telas internas.",
        states: "Um só.",
        keyboard: "Segue o conteúdo.",
        example: ~S"""
        <.hero>
          <h1 class="text-4xl font-bold">Seus pedidos em um lugar</h1>
          <.button variant="primary">Começar</.button>
        </.hero>
        """,
        forbidden: "Mais de uma ação principal."
      ),
      entry("mask", "Máscara", "layout", Layout, :mask,
        when: "Recortar uma imagem em uma forma.",
        when_not: "No logo.",
        states: "Uma forma por vez.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.mask src="/images/logo.svg" alt="Exemplo" shape="hexagon" />
        """,
        forbidden: "Usar no logo."
      ),
      entry("stack", "Pilha", "layout", Layout, :stack,
        when: "Sugerir vários itens empilhados.",
        when_not: "Quando todos precisam ser lidos.",
        states: "O primeiro fica em cima.",
        keyboard: "Não recebe foco.",
        example: ~S"""
        <.stack><div class="card card-border bg-base-100 p-6">Novo</div><div class="card card-border bg-base-200 p-6">Antigo</div></.stack>
        """,
        forbidden: "Botões nos itens de baixo."
      ),
      entry(
        "mockup",
        "Mockups",
        "mockups",
        Mockup,
        [:mockup_browser, :mockup_code, :mockup_phone, :mockup_window],
        when: "Mostrar o produto em uma landing page ou documentação.",
        when_not: "Como moldura das telas do app.",
        states: "Navegador, código, celular e janela.",
        keyboard: "Segue o conteúdo.",
        example: ~S"""
        <.mockup_browser url="exemplo.com.br">Página</.mockup_browser>
        <.mockup_code><:line>mix setup</:line></.mockup_code>
        <.mockup_phone>App</.mockup_phone>
        <.mockup_window>Janela</.mockup_window>
        """,
        forbidden: "Imagem de interface que o produto não tem."
      )
    ]
  end

  defp entry(id, title, group, module, functions, docs) do
    Map.merge(
      %{id: id, title: title, group: group, module: module, functions: List.wrap(functions)},
      Map.new(docs)
    )
  end
end
