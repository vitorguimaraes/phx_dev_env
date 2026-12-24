defmodule __APP_WEB_MODULE__.DesignSystem.Patterns do
  @moduledoc """
  The screen patterns: the example screens of the preview and `design/padroes/<id>.md`. A
  variant is another screen of the same pattern, in `design/padroes/<id>-<variant>.md`.
  `width` is the one of `<Layouts.app>`, `public` a page without the header of the app, `map`
  the need it answers, in the map of `AGENTS.md` (the states have none), and `notes` what to
  know when copying the screen that its code does not say.
  """

  def all do
    [
      pattern("login", "Login", "Entrar na conta, criar uma ou recuperar o acesso.",
        map: "Entrar, cadastrar ou recuperar o acesso",
        components: ~w(card input button link divider logo),
        width: "sm",
        structure: [
          "Cartão central com largura máxima de 24rem, logo acima do título",
          "Um formulário com um campo por linha e a ação principal em largura total",
          "Links secundários abaixo do formulário",
          "Cadastro, recuperação e “Confira seu e-mail” usam o mesmo cartão"
        ],
        states:
          "Enviando (botão desabilitado com loading), erro de credenciais em alert acima do formulário",
        notes: [
          "Com `phx.gen.auth`, entrar, cadastrar e confirmar já existem em `live/user_live/`: " <>
            "ajuste essas telas em vez de criar outras.",
          "O login gerado entra por senha ou por link no e-mail, e envia o formulário ao " <>
            "controller: mantenha o `action` e o `phx-trigger-action`, que criam a sessão.",
          "O `phx.gen.auth` não gera recuperação de senha, porque o link no e-mail já resolve a " <>
            "senha esquecida: não crie esse fluxo sem um pedido."
        ],
        variants: [
          variant(
            "cadastro",
            "Cadastro",
            "Criar a conta, só com o e-mail: o link enviado a confirma."
          ),
          variant(
            "recuperacao",
            "Recuperar senha",
            "Só quando o projeto entra por senha e pediu a recuperação.",
            [
              "Com `phx.gen.auth`, não crie esta tela sem um pedido: entrar por link no e-mail " <>
                "já resolve a senha esquecida.",
              "Responda sempre igual, exista ou não a conta: mostre “Confira seu e-mail” e só " <>
                "envie a mensagem se houver conta. Nunca diga que o e-mail não foi encontrado.",
              "Ponha o link “Esqueceu a senha?” abaixo do campo de senha, no login."
            ]
          ),
          variant(
            "confira-email",
            "Confira seu e-mail",
            "Depois de pedir um link: cadastro, entrada por link ou recuperação de senha.",
            [
              "Ao pedir um link ou recuperar a senha, mantenha o “Se houver uma conta”: o texto " <>
                "não revela quem tem conta. Logo após o cadastro, pode afirmar que o link foi enviado."
            ]
          )
        ]
      ),
      pattern("painel", "Painel", "Visão geral com indicadores e itens recentes.",
        map: "Números e resumo",
        components: ~w(header stat card table badge progress),
        structure: [
          "Título da página com a ação principal à direita",
          "Indicadores em linha (empilham no celular)",
          "Conteúdo em cartões: tabela recente e resumo ao lado"
        ],
        states:
          "Carregando com skeleton, vazio com ação para criar o primeiro item, erro com tentar de novo"
      ),
      pattern("lista", "Lista com filtros e paginação", "Procurar entre muitos itens.",
        map: "Vários registros",
        components: ~w(header input filter table badge pagination dropdown bulk-actions modal),
        structure: [
          "Título e ação principal",
          "Busca e filtros acima da tabela, que no celular empilha cada linha com o nome das colunas",
          "Paginação abaixo, com o total de itens"
        ],
        states: "Carregando, vazio sem itens, vazio por filtro (com limpar filtros), erro",
        variants: [
          variant(
            "sem-resultado",
            "Busca sem resultado",
            "A busca não encontrou nada: repete o termo, mantém a busca e oferece limpar."
          ),
          variant(
            "selecao",
            "Seleção com ação em massa",
            "Agir sobre vários itens de uma vez: marcar linhas ou a página, exportar ou cancelar."
          )
        ]
      ),
      pattern("detalhe", "Detalhe", "Um item e as ações sobre ele.",
        map: "Um registro",
        components: ~w(breadcrumbs header badge tab list table card timeline modal button),
        structure: [
          "Breadcrumbs e título com o status",
          "Abas abaixo do título, cada uma com a própria URL: dados, itens e histórico",
          "Dados em lista de rótulo e valor; itens em tabela",
          "Histórico em timeline, com quem fez, o quê e quando, do mais novo para o mais antigo",
          "Ação destrutiva em um cartão próprio, no fim da página, confirmada em modal"
        ],
        states: "Carregando, não encontrado, sem permissão"
      ),
      pattern("formulario", "Formulário com erros", "Criar ou editar um item.",
        map: "Criar ou editar",
        components: ~w(header input fieldset radio toggle alert button upload),
        width: "xl",
        structure: [
          "Uma coluna, rótulo acima do campo, grupos em fieldset",
          "Erro abaixo do campo e um resumo em alert no topo",
          "Ação principal e cancelar ao fim; enquanto envia, o botão fica desabilitado e diz “Salvando…”"
        ],
        states: "Inválido, enviando, salvo (flash)",
        variants: [
          variant(
            "arquivo",
            "Envio de arquivo",
            "O formulário recebe um arquivo: área de soltar, progresso, recusa e envio concluído."
          ),
          variant(
            "itens",
            "Itens que se repetem",
            "Uma lista dentro do formulário, como os itens de um pedido: adicionar, remover e erro por linha."
          )
        ]
      ),
      pattern("configuracoes", "Configurações", "Preferências da conta ou do projeto.",
        map: "Preferências",
        components: ~w(tab card input toggle select button),
        width: "2xl",
        structure: [
          "Seções em abas ou em cartões, cada uma com o próprio botão de salvar",
          "Ações perigosas em um cartão à parte, no fim"
        ],
        states: "Salvando, salvo, erro"
      ),
      pattern("landing", "Landing page", "Apresentar o produto e levar ao cadastro.",
        map: "Página pública",
        components: ~w(navbar hero button card footer logo),
        public: true,
        structure: [
          "Navbar com logo e entrar",
          "Hero com uma frase, um parágrafo e uma ação principal",
          "Três benefícios em cartões e rodapé"
        ],
        states: "Só o estado normal; imagens com texto alternativo"
      ),
      pattern("produto", "Produto", "Detalhe de um produto à venda.",
        map: "Um produto à venda",
        components: ~w(breadcrumbs carousel mask badge rating radio button tab),
        structure: [
          "Imagem e informações lado a lado (empilham no celular)",
          "Preço visível junto da ação de comprar"
        ],
        states: "Carregando, esgotado (ação desabilitada com explicação), erro"
      ),
      pattern("precos", "Preços", "Comparar planos.",
        map: "Planos e preços",
        components: ~w(card badge toggle button),
        structure: [
          "Um cartão por plano, o recomendado destacado com badge",
          "Lista do que cada plano inclui e uma ação por cartão"
        ],
        states: "Plano atual marcado e sem ação"
      ),
      pattern("vazio", "Vazio", "Uma lista ou área sem nenhum item.",
        components: ~w(empty-state button),
        structure: ["Ícone, título, uma frase que explica e a ação para começar"],
        states: "Vazio inicial e vazio por filtro têm textos diferentes"
      ),
      pattern("carregando", "Carregando", "Enquanto os dados não chegam.",
        components: ~w(skeleton loading),
        structure: [
          "Skeleton no formato do conteúdo que vai chegar; loading só em ações pontuais"
        ],
        states: "Depois de erro, troca para o padrão de erro"
      ),
      pattern("erro", "Erro", "Algo falhou ao carregar ou salvar.",
        components: ~w(empty-state alert button),
        structure: [
          "O que aconteceu, em linguagem simples, e o que fazer: tentar de novo ou voltar"
        ],
        states: "Sem detalhes técnicos nem stack trace na tela"
      ),
      pattern("sem-permissao", "Sem permissão", "A pessoa não pode ver a página.",
        components: ~w(empty-state button),
        structure: ["Título claro, sem revelar o que existe, e o caminho de volta"],
        states: "Não mostrar dados do item"
      ),
      pattern("offline", "Offline", "A conexão caiu.",
        map: "A conexão caiu",
        components: ~w(flash alert loading),
        structure: ["Aviso fixo que some ao reconectar; os dados já na tela continuam visíveis"],
        states: "Desconectado e reconectando"
      )
    ]
  end

  def ids, do: Enum.map(all(), & &1.id)

  def get(id), do: Enum.find(all(), &(&1.id == id))

  @doc """
  Every pattern by where it shows up, as listed beside the preview.
  """
  def groups do
    [
      {"No app", ~w(login painel lista detalhe formulario configuracoes)},
      {"Venda", ~w(landing produto precos)},
      {"Estados", ~w(vazio carregando erro sem-permissao offline)}
    ]
  end

  defp pattern(id, title, when_to_use, extra) do
    %{id: id, title: title, when: when_to_use, variants: [], map: nil, width: nil, public: false, notes: []}
    |> Map.merge(Map.new(extra))
  end

  # `notes` are added to the ones read from the code, under "Ao copiar"
  defp variant(id, title, when_to_use, notes \\ []),
    do: %{id: id, title: title, when: when_to_use, notes: notes}
end
