defmodule __APP_WEB_MODULE__.DesignSystem.Patterns do
  @moduledoc """
  The screen patterns: the example screens of the preview and `design/padroes/<id>.md`. A
  variant is another screen of the same pattern, in `design/padroes/<id>-<variant>.md`.
  `width` is the one of `<Layouts.app>`, `header` false when it goes without the header of the
  app, and `signed_in` true on a screen that also opens with a session, where that header comes
  back. `public` is a page with a header of its own, `map` the need it answers, in the map of
  `AGENTS.md` (the states have none), and `notes` what to know when copying the screen that its
  code does not say.
  """

  def all do
    [
      pattern("login", "Login", "Entrar na conta, criar uma ou recuperar o acesso.",
        map: "Entrar, cadastrar ou recuperar o acesso",
        components: ~w(card input button link divider logo),
        width: "sm",
        # the card already has the logo; to log in, the screen also opens with a session
        header: false,
        signed_in: true,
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
          ),
          variant(
            "erro",
            "Erro de credenciais",
            "A entrada falhou: o e-mail ou a senha não conferem.",
            [
              "Não diga se o errado é o e-mail ou a senha: a resposta não pode revelar quem tem conta.",
              "Com `phx.gen.auth`, o erro vem do controller em `put_flash(:error, …)`, que vira o " <>
                "aviso do canto: troque a chave por `:login_error`, leia-a com " <>
                "`Phoenix.Flash.get/2` em `UserLive.Login` e ajuste os dois testes que a conferem."
            ],
            signed_in: true
          )
        ]
      ),
      pattern("painel", "Painel", "Visão geral com indicadores e itens recentes.",
        map: "Números e resumo",
        components: ~w(header stat card table badge progress input link icon),
        structure: [
          "Título da página com a ação principal à direita",
          "Indicadores em linha (empilham no celular)",
          "Abaixo, a tabela recente sob um título, sem `card` em volta, e o resumo ao lado " <>
            "em um cartão"
        ],
        states:
          "Carregando com skeleton, vazio com ação para criar o primeiro item, erro com tentar de novo",
        variants: [
          variant(
            "cartoes",
            "Indicadores e itens em cartões",
            "Cada indicador leva a uma tela, e há poucos itens em andamento, cada um com a sua situação.",
            [
              "O cartão do indicador é o próprio link: não ponha outro link nem botão dentro dele.",
              "Para muitos itens, use a `lista`, com paginação, no lugar dos cartões."
            ]
          )
        ]
      ),
      pattern("lista", "Lista com filtros e paginação", "Procurar entre muitos itens.",
        map: "Vários registros",
        components: ~w(header input filter table empty-state badge pagination dropdown bulk-actions modal tab accordion),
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
          ),
          variant(
            "grupos",
            "Agrupada",
            "Os itens se dividem em poucos conjuntos, vistos um por vez ou todos, como quem vai em cada turma.",
            [
              "No celular, cada linha vira um item de acordeão, com o resto ao tocar.",
              "Guarde a aba e os filtros na URL, com `patch`."
            ]
          )
        ]
      ),
      pattern("detalhe", "Detalhe", "Um item e as ações sobre ele.",
        map: "Um registro",
        components: ~w(breadcrumbs header badge tab list table card timeline modal button progress link),
        structure: [
          "Breadcrumbs e título com o status",
          "Abas abaixo do título, cada uma com a própria URL: dados, itens e histórico",
          "Dados em lista de rótulo e valor; itens em tabela",
          "Histórico em timeline, com quem fez, o quê e quando, do mais novo para o mais antigo",
          "Ação destrutiva em um cartão próprio, no fim da página, confirmada em modal"
        ],
        states: "Carregando, não encontrado, sem permissão",
        variants: [
          variant(
            "resumo",
            "Resumo em duas colunas",
            "O registro reúne o que falta resolver, partes com ocupação ou andamento e os dados dele.",
            [
              "No celular as colunas se empilham: ponha primeiro o que pede ação."
            ]
          ),
          variant(
            "nao-encontrado",
            "Não encontrado",
            "O endereço pede um registro que não existe ou foi excluído.",
            [
              "O topo continua, com os breadcrumbs e o `<.header>`: o `<.empty_state>` vai abaixo " <>
                "dele, nunca no lugar da tela inteira."
            ]
          )
        ]
      ),
      pattern("formulario", "Formulário com erros", "Criar ou editar um item.",
        map: "Criar ou editar",
        components: ~w(header input fieldset radio toggle error-summary alert button upload),
        width: "xl",
        structure: [
          "Uma coluna, rótulo acima do campo, grupos em fieldset",
          "Erro abaixo do campo e, depois de tentar salvar, o `<.error_summary>` no topo",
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
          ),
          variant(
            "escolha",
            "Escolha de um registro",
            "O formulário pede um registro que cresce com o uso, como o cliente de um pedido: busca, até 5 resultados e um `radio_group`.",
            [
              "Só para registros. Opções fixas vão no `radio_group` (até 5) ou no `select`.",
              "A busca tem o próprio `<.form>`, fora do formulário: assim o Enter só busca, e não salva.",
              "`search-customers` consulta com o termo (`ilike`, com `limit: 5`) e conta o total. O " <>
                "escolhido que ficar de fora entra no começo da lista. Escolher não refaz a busca, " <>
                "para as setas não reordenarem as opções."
            ]
          )
        ]
      ),
      pattern("modal", "Modal", "Editar poucos campos ou confirmar uma exclusão sem sair da tela.",
        map: "Edição curta ou exclusão",
        components: ~w(header card list table modal input button),
        structure: [
          "A tela continua atrás, com o botão que abre o modal, que nunca abre sozinho",
          "O título diz a ação; numa confirmação, é uma pergunta",
          "Ações no fim: a que conclui repete o verbo, e “Cancelar” ou “Voltar” fecha"
        ],
        states:
          "Fechado, aberto, enviando, erro no campo (continua aberto), concluído (fecha e avisa com flash)",
        variants: [
          variant(
            "exclusao",
            "Exclusão",
            "Apagar ou cancelar um item: o título pergunta e o botão repete o verbo."
          ),
          variant(
            "exclusao-ampla",
            "Exclusão ampla",
            "Irreversível e amplo (a conta, muitos itens): diga a consequência e peça para digitar " <>
              "“excluir”, em destaque.",
            [
              "Confira o texto digitado de novo no servidor, em `delete-account`: o botão " <>
                "desabilitado não protege nada."
            ]
          )
        ]
      ),
      pattern("etapas", "Etapas", "Uma tarefa longa em partes de ordem fixa, uma dependendo da outra.",
        map: "Tarefa longa com ordem fixa",
        components: ~w(header steps input radio fieldset card list table error-summary alert button),
        width: "xl",
        structure: [
          "Título, `steps` com a etapa atual e só os campos da etapa",
          "Voltar à esquerda e Continuar à direita; Continuar valida a etapa antes de avançar",
          "A última etapa revisa tudo, com “Alterar” em cada parte, e o botão diz a ação real"
        ],
        states: "Primeira etapa, etapa com erro, revisão, enviando",
        notes: [
          "Cada etapa é uma `live_action` da mesma LiveView, com a própria rota: o que já foi " <>
            "validado fica nos assigns, e avançar ou voltar é um `push_patch/2` ou `patch`.",
          "Quem abrir uma etapa adiante sem os dados anteriores volta para a primeira.",
          "Para escolher um registro em uma etapa, como o cliente, siga " <>
            "`design/padroes/formulario-escolha.md`."
        ],
        variants: [
          variant(
            "erro",
            "Etapa com erro",
            "Continuar com um campo inválido: a etapa não avança e diz o que corrigir."
          ),
          variant(
            "itens",
            "Etapa dos itens",
            "Uma etapa com linhas repetidas: adicionar, remover e ver o erro de cada uma.",
            ["Continuar só avança com todas as linhas válidas; Voltar mantém o que foi digitado."]
          ),
          variant(
            "revisao",
            "Revisão",
            "A última etapa: tudo o que foi informado, antes de concluir.",
            [
              "Cada parte fica em um `card` com `list`. Itens repetidos vão em um `<.table>` " <>
                "sob um `h2`, com o “Alterar” ao lado e sem `card` em volta: a tabela já tem " <>
                "moldura.",
              "Depois de enviar, leve à tela de sucesso (`design/padroes/sucesso.md`) com " <>
                "`push_navigate/2`."
            ]
          )
        ]
      ),
      pattern("sucesso", "Sucesso", "O fim de um fluxo (etapas, compra, cadastro).",
        map: "Fim de um fluxo",
        components: ~w(header alert card list button),
        width: "xl",
        structure: [
          "Título que diz o que houve, com o identificador no subtítulo: o número que a " <>
            "pessoa conhece (\"Pedido 1043\") ou, sem ele, o que a faz reconhecer o " <>
            "registro (o nome, ou o cliente e a data). Nunca o `id` do banco",
          "O que acontece agora, em um alerta de sucesso, e o resumo em um cartão",
          "O próximo passo como ação principal e, no máximo, mais uma saída"
        ],
        states: "Só o estado normal",
        notes: [
          "A tela tem rota própria, com o id do que foi criado: recarregar mostra o mesmo.",
          "Salvar e continuar no app não pede esta tela: basta o `flash`, de volta à lista ou ao " <>
            "detalhe."
        ]
      ),
      pattern("configuracoes", "Configurações", "Preferências da conta ou do projeto.",
        map: "Preferências",
        components: ~w(tab card input toggle select button table badge),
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
        states: "Carregando, esgotado (ação desabilitada com explicação), erro",
        variants: [
          variant("esgotado", "Esgotado", "O produto não tem estoque.", [
            "Confira o estoque também no `handle_event` da compra: o botão desabilitado não " <>
              "impede o envio do evento."
          ])
        ]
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
        structure: [
          "Ícone, título, uma frase que explica e a ação para começar",
          "Em lista com `<.table>`, o estado vazio vai no slot `:empty` dela, também com `stream`"
        ],
        states: "Vazio inicial e vazio por filtro têm textos diferentes"
      ),
      pattern("carregando", "Carregando", "Enquanto os dados não chegam.",
        components: ~w(skeleton),
        structure: [
          "Skeleton no formato do conteúdo que vai chegar, sem `<.loading>` junto: ele é só " <>
            "para ações pontuais, como dentro de um botão",
          "O skeleton não é lido pelo leitor de tela: diga o que está carregando em um " <>
            "`<p aria-live=\"polite\" class=\"sr-only\">`, sem `role=\"status\"`: com ele, " <>
            "o leitor de tela Orca não anuncia o texto"
        ],
        states: "Depois de erro, troca para o padrão de erro"
      ),
      pattern("erro", "Erro", "Algo falhou ao carregar ou salvar.",
        components: ~w(empty-state alert button),
        structure: [
          "O que aconteceu, em linguagem simples, e o que fazer: tentar de novo ou voltar",
          "O `<.header>` da tela continua acima do erro; para o registro que não existe, siga " <>
            "`design/padroes/detalhe-nao-encontrado.md`"
        ],
        states: "Sem detalhes técnicos nem stack trace na tela"
      ),
      pattern("sem-permissao", "Sem permissão", "A pessoa não pode ver a página.",
        components: ~w(header empty-state button),
        structure: [
          "`<.header>` com o nome da seção, sem nada do item",
          "Título claro, sem revelar o que existe, e o caminho de volta"
        ],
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
      {"Fluxos", ~w(modal etapas sucesso)},
      {"Venda", ~w(landing produto precos)},
      {"Estados", ~w(vazio carregando erro sem-permissao offline)}
    ]
  end

  defp pattern(id, title, when_to_use, extra) do
    %{id: id, title: title, when: when_to_use, variants: [], notes: []}
    |> Map.merge(%{map: nil, width: nil, public: false, header: true, signed_in: false})
    |> Map.merge(Map.new(extra))
  end

  # `notes` are added to the ones read from the code, under "Ao copiar"
  defp variant(id, title, when_to_use, notes \\ [], extra \\ []) do
    %{id: id, title: title, when: when_to_use, notes: notes, signed_in: false}
    |> Map.merge(Map.new(extra))
  end
end
