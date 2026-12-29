defmodule __APP_WEB_MODULE__.DesignSystem.Documents do
  @moduledoc """
  The files that tell the AI how to build the interface: `design/DESIGN.md`, one file per
  component and per screen pattern, the decisions and the "Interface" section of `AGENTS.md`.
  The same design system always gives the same text, without dates.
  """
  alias __APP_WEB_MODULE__.DesignSystem.Catalog
  alias __APP_WEB_MODULE__.DesignSystem.Color
  alias __APP_WEB_MODULE__.DesignSystem.Model
  alias __APP_WEB_MODULE__.DesignSystem.Patterns
  alias __APP_WEB_MODULE__.DesignSystem.Screens
  alias __APP_WEB_MODULE__.DesignSystem.Theme
  alias __APP_WEB_MODULE__.DesignSystem.TypeScale

  @generated "<!-- Gerado por /design-system. Não edite: altere na página e salve. -->"

  # which component or behavior to use when more than one would work
  @which_one ~S"""
  ## Qual usar

  ### Botões

  | Papel | Código | Regra |
  | --- | --- | --- |
  | Principal | `variant="primary"` | Um por área; conclui a tarefa da tela |
  | Secundário | sem `variant` | As outras ações visíveis |
  | Discreto | `variant="ghost"` | Cancelar, voltar, ações de barra |
  | Perigoso | `variant="error"` | Só apagar ou cancelar algo, e na confirmação disso |

  Ação secundária não é `variant="secondary"`. Essa variante, `accent`, `neutral`, `info`,
  `success`, `warning`, `outline` e `link` ficam fora das telas do app sem um pedido explícito.

  ### Confirmação e modal

  | Situação | O que usar |
  | --- | --- |
  | Dá para desfazer | Execute direto e avise com `flash` |
  | Apaga ou cancela um item | Modal: o título pergunta, o botão repete o verbo |
  | Irreversível e amplo (conta, muitos itens) | Modal com a consequência e a digitação de “excluir”, em destaque |
  | Edição de até 3 campos, sem precisar de URL | Modal com formulário |
  | Edição maior, ou que se queira abrir por link | Página de formulário |

  Nunca: `data-confirm`, modal sobre modal, modal que abre sozinho ou modal só para dizer que deu
  certo.

  ### Etapas

  - Use com três ou mais partes em ordem fixa, quando uma depende da outra. Senão, um formulário só
    com `fieldset`.
  - Cada etapa tem URL e valida ao avançar. Voltar não perde dados.
  - A última etapa revisa tudo, e seu botão diz a ação real ("Enviar pedido", não "Concluir").

  ### Sucesso

  | Situação | O que mostrar |
  | --- | --- |
  | Salvou e continua no app | `flash`, de volta à lista ou ao detalhe |
  | A mudança já aparece na tela (ligar, marcar) | Só a própria mudança |
  | Terminou um fluxo (etapas, compra, cadastro) | Tela de sucesso: o que houve, o identificador (nunca o `id` do banco) e o próximo passo |

  ### Topo e largura

  - Toda tela do app começa com `<.header>`: título, subtítulo opcional e ações à direita, com uma
    só `primary`. `<.breadcrumbs>` vem acima, só em telas dentro de outra.
  - O status usa `<.status_badge>` e fica ao lado do título. As abas ficam abaixo do `<.header>`.
  - Título próprio só na landing (dentro de `<.hero>`) e no login (dentro do cartão).
  - Larguras, pelo `width` do `<Layouts.app>`: login `sm`, formulário, etapas e sucesso `xl`,
    configurações `2xl`; as demais, sem `width`, usam a largura toda.
  """

  @doc """
  The "Interface" section of `AGENTS.md`, with the map of which screen pattern to follow.
  """
  def interface do
    """
    ## Interface
    - DEVE ler design/DESIGN.md antes de criar ou alterar uma tela.
    - DEVE ler o arquivo do componente antes de usá-lo.
    - DEVE reutilizar os componentes e padrões existentes.
    - NUNCA usar cor, fonte, espaçamento ou sombra fora do tema.
    - NUNCA criar componente ou variante sem aprovação.
    - NUNCA alterar o logo.
    - DEVE tratar carregando, vazio e erro em telas com dados.
    - DEVE funcionar a partir de 320 px de largura.
    - DEVE definir o `page_title` de toda tela nova: é o nome que aparece na aba do navegador.
    - DEVE ligar toda tela nova do app às que já existem: a de criar, ao botão do topo e ao do estado
      vazio da lista; sem lista, e as outras telas, a um link onde a pessoa vai procurá-las.
    - NUNCA declarar uma tela pronta sem rodar mix precommit.

    ### Qual tela seguir

    Antes de criar uma tela, leia o arquivo do modelo e siga a estrutura dele.

    #{screen_map()}
    Toda tela com dados trata: vazio, busca sem resultado, carregando, erro e sem permissão
    (design/padroes/vazio.md, design/padroes/lista-sem-resultado.md, design/padroes/carregando.md,
    design/padroes/erro.md, design/padroes/sem-permissao.md).

    Nenhum modelo serve? Pergunte antes de inventar um padrão.
    """
  end

  defp screen_map do
    for %{map: need, id: id} when is_binary(need) <- Patterns.all(), into: "" do
      "- #{need} → design/padroes/#{id}.md\n"
    end
  end

  @doc """
  Every document as `{path, content}`, except the ones that keep hand-written text around the
  generated section. `extra` are the component files written by hand, listed in the index.
  """
  def files(model, extra) do
    [{"design/DESIGN.md", design(model, extra)}] ++
      for(component <- Catalog.all(), do: {component_path(component.id), component(component)}) ++
      for(pattern <- Patterns.all(), do: {"design/padroes/#{pattern.id}.md", pattern(pattern)}) ++
      for(
        pattern <- Patterns.all(),
        variant <- pattern.variants,
        do: {"design/padroes/#{pattern.id}-#{variant.id}.md", variant(pattern, variant)}
      )
  end

  def component_path(id), do: "design/componentes/#{id}.md"

  def design(model, extra) do
    """
    #{@generated}

    # Design system

    Os valores estão em `design/tokens.json` e o CSS em `assets/css/theme.css`. Os dois são
    gravados por `/design-system`; não os edite à mão.

    ## Regras

    - Use os componentes de `CoreComponents` e de `UI`. Leia `design/componentes/<nome>.md` antes.
    - Siga o padrão de `design/padroes/` para o tipo de tela.
    - Cores só pelas classes do tema (`bg-base-100`, `text-base-content`, `btn-primary`). Nunca
      `text-gray-500`, `bg-white`, `#hex` nem valores entre colchetes.
    - Espaçamento pela escala do Tailwind (`p-4`, `gap-2`), sombra por `shadow-sm` ou `shadow-md`,
      raio por `rounded-box`, `rounded-field` e `rounded-selector`.
    - Texto pelos tamanhos `text-xs` a `text-6xl` e pelas classes de fonte abaixo.
    - Ícones: `<.icon name="lucide-..." />`. Logo: `<.logo />`, sem alterá-lo.
    - Data na tela como dd/mm/aaaa (`Calendar.strftime(data, "%d/%m/%Y")`); com hora,
      dd/mm/aaaa HH:MM (`"%d/%m/%Y %H:%M"`). Vale em lista, detalhe, subtítulo e histórico.
    - Valor em reais como R$ 1.234,56, e no campo do formulário com vírgula nos centavos. Com Ecto,
      o app tem o tipo e a formatação prontos: o módulo `Money`, descrito no `AGENTS.md`.
    - Funciona a partir de 320 px; `<.table>` já rola na própria moldura e empilha as linhas
      no celular.
    - Toda tela com dados trata carregando, vazio e erro.
    - Componente ou variante novos só com aprovação, com o arquivo em `design/componentes/`.

    #{@which_one}
    ## Temas

    #{themes(model)}
    ## Cores

    | Token | Uso |
    | --- | --- |
    #{Enum.map_join(Theme.colors(), "", fn color -> "| `#{color}` | #{Theme.use_of(color)} |\n" end)}
    #{text_colors(model)}
    ## Fontes

    | Classe | Família | Quando usar |
    | --- | --- | --- |
    #{Enum.map_join(model.fonts.roles, "", fn role -> "| `font-#{role.token}` | #{role.family} | #{role.usage} |\n" end)}
    ## Tipografia

    Texto base de #{model.typography.base} px, altura de linha #{Color.number(model.typography.line_height, 3)}, espaçamento
    entre letras dos títulos de #{Color.number(model.typography.tracking, 3)} em. O texto base é o tamanho da raiz da
    página: `1rem` vale #{model.typography.base} px, e os componentes, medidos em rem, crescem junto.

    | Classe | Tamanho | Uso |
    | --- | --- | --- |
    #{Enum.map_join(TypeScale.steps(model.typography), "", &type_row/1)}
    ## Componentes

    #{component_index(extra)}
    ## Padrões de tela

    #{Enum.map_join(Patterns.all(), "", fn pattern -> "- [#{pattern.title}](padroes/#{pattern.id}.md): #{pattern.when}\n" end)}\
    """
  end

  defp themes(model) do
    rows =
      Enum.map_join(model.themes, "", fn theme ->
        role =
          [theme.default && "padrão", theme.prefersdark && "padrão no modo escuro"]
          |> Enum.filter(& &1)
          |> Enum.join(", ")

        "| `#{theme.name}` | #{theme.scheme} | #{role} | #{shape(theme)} |\n"
      end)

    "| Tema | Esquema | Papel | Forma |\n| --- | --- | --- | --- |\n" <> rows
  end

  defp shape(theme) do
    vars = theme.vars

    "raio #{vars["--radius-box"]}/#{vars["--radius-field"]}/#{vars["--radius-selector"]}, " <>
      "borda #{vars["--border"]}, depth #{vars["--depth"]}, noise #{vars["--noise"]}"
  end

  @doc """
  The colors that are not readable as text on the page in every theme: the AI is told not to
  use them as text. neutral is left out, a surface color that is never used as text.
  """
  def not_text_colors(model) do
    for color <- Theme.as_text_colors(),
        not Enum.all?(model.themes, &readable?(&1, color)),
        do: color
  end

  # which colors can be text on the page, and what that means for the components
  defp text_colors(model) do
    restricted = not_text_colors(model)

    readable =
      for color <- ["base-content" | Theme.as_text_colors() -- restricted],
          Enum.all?(model.themes, &readable?(&1, color)),
          do: "`text-#{color}`"

    other = Enum.map(restricted, &"`text-#{&1}`")

    """
    Como texto sobre os fundos `base`, use: #{join(readable, "nenhuma cor atinge 4,5:1 em todos os temas")}.
    Não use como texto: #{join(other, "nenhuma restrição")}.
    #{restrictions(restricted)}`neutral` é cor de superfície: para texto neutro, use `text-base-content`. Sobre um fundo
    colorido, use o `-content` da mesma cor.
    """
  end

  defp restrictions([]), do: ""

  defp restrictions(colors) do
    link =
      if "primary" in colors, do: ~s| Também não use `<.button variant="link">`.|, else: ""

    """
    Pelo mesmo motivo, não use link nem os estilos `soft`, `outline` e `dash` de botão e selo
    em #{Enum.join(colors, ", ")}, que pintam o texto com a cor: use o estilo sólido.#{link}
    """
  end

  defp readable?(theme, color) do
    theme
    |> Theme.contrasts()
    |> Enum.any?(
      &(&1.text == color and &1.background == "base-100" and &1.opacity == 1.0 and &1.pass)
    )
  end

  defp join([], empty), do: empty
  defp join(list, _empty), do: Enum.join(list, ", ")

  defp type_row(step) do
    use =
      cond do
        step.heading? -> "Títulos"
        step.name == "base" -> "Texto"
        step.name in ~w(xs sm) -> "Legendas e texto secundário"
        true -> "Destaques"
      end

    "| `text-#{step.name}` | #{Color.number(step.size, 4)}rem | #{use} |\n"
  end

  defp component_index(extra) do
    generated =
      Enum.map_join(Catalog.groups(), "\n", fn {group, title} ->
        "### #{title}\n\n" <>
          Enum.map_join(Catalog.group(group), "", fn component ->
            "- [#{component.id}](componentes/#{component.id}.md): #{component.when}\n"
          end)
      end)

    case extra do
      [] ->
        generated

      names ->
        generated <>
          "\n### Do projeto\n\n" <>
          Enum.map_join(names, "", &"- [#{&1}](componentes/#{&1}.md)\n")
    end
  end

  def component(component) do
    functions =
      Enum.map_join(component.functions, "\n", fn function ->
        meta = Map.fetch!(component.module.__components__(), function)

        "## `<.#{function}>`\n\n`#{inspect(component.module)}.#{function}/1`\n\n" <>
          attributes(meta.attrs) <> slots(meta.slots)
      end)

    """
    #{@generated}

    # #{component.title} (`#{component.id}`)

    ## Quando usar

    #{component.when}
    #{if component[:rule], do: "\n## Regra\n\n#{component.rule}\n"}
    ## Quando não usar

    #{component.when_not}

    #{functions}
    ## Estados

    #{component.states}

    ## Teclado

    #{component.keyboard}

    ## Exemplo

    Na tela do app, passe os textos por `gettext`, com o português como id:
    `gettext("Meus pedidos")`. O exemplo os traz sem, para ficar curto.

    ```heex
    #{String.trim(component.example)}
    ```

    ## Proibido

    #{component.forbidden}
    """
  end

  defp attributes([]), do: ""

  defp attributes(attrs) do
    rows =
      Enum.map_join(attrs, "", fn attr ->
        "| `#{attr.name}` | #{type(attr.type)} | #{default(attr)} | #{cell(values(attr))} |\n"
      end)

    "| Atributo | Tipo | Padrão | Valores |\n| --- | --- | --- | --- |\n" <> rows
  end

  defp slots([]), do: ""

  defp slots(slots) do
    rows =
      Enum.map_join(slots, "", fn slot ->
        required = if slot.required, do: " (obrigatório)", else: ""
        attrs = Enum.map_join(slot.attrs, ", ", &"`#{&1.name}`")
        attrs = if attrs == "", do: "", else: ": atributos #{attrs}"

        "- `:#{slot.name}`#{required}#{attrs}\n"
      end)

    "\nSlots:\n\n" <> rows
  end

  defp type({:struct, module}), do: "`#{inspect(module)}`"
  defp type(type), do: "`#{type}`"

  defp default(%{required: true}), do: "obrigatório"

  defp default(%{opts: opts}) do
    case Keyword.fetch(opts, :default) do
      {:ok, value} -> "`#{cell(inspect(value))}`"
      :error -> ""
    end
  end

  defp values(%{opts: opts}) do
    cond do
      values = opts[:values] -> Enum.map_join(values, " ", &"`#{inspect(&1)}`")
      include = opts[:include] -> "também #{Enum.join(include, ", ")}"
      true -> ""
    end
  end

  # a `|` would end the table cell
  defp cell(text), do: String.replace(text, "|", "\\|")

  defp pattern(pattern) do
    components = Enum.map_join(pattern.components, ", ", &"[#{&1}](../componentes/#{&1}.md)")

    """
    #{@generated}

    # #{pattern.title} (`#{pattern.id}`)

    ## Quando usar

    #{pattern.when}

    ## Estrutura

    #{Enum.map_join(pattern.structure, "", &"- #{&1}\n")}
    ## Componentes

    #{components}

    ## Estados

    #{pattern.states}
    #{variants(pattern)}
    #{example(pattern, Screens.source(pattern.id), pattern.notes)}\
    """
  end

  defp variants(%{variants: []}), do: ""

  defp variants(pattern) do
    """

    ## Variações

    Leia só a que a tela precisar.

    #{Enum.map_join(pattern.variants, "", &"- [#{&1.title}](#{pattern.id}-#{&1.id}.md): #{&1.when}\n")}\
    """
  end

  defp variant(pattern, variant) do
    # opening with a session is up to each screen of the pattern
    screen = %{pattern | signed_in: variant.signed_in}

    """
    #{@generated}

    # #{pattern.title}: #{variant.title} (`#{pattern.id}-#{variant.id}`)

    ## Quando usar

    #{variant.when}

    Estrutura, componentes e estados em [#{pattern.title}](#{pattern.id}.md).

    #{example(screen, Screens.source(pattern.id, variant.id), variant.notes)}\
    """
  end

  defp example(pattern, code, notes) do
    """
    ## Ao copiar

    #{Enum.map_join(copy_notes(pattern, code) ++ notes, "", &"- #{&1}\n")}
    ## Exemplo

    Tela de referência, com dados de exemplo. Código em `#{Screens.path()}`.

    ```heex
    #{code}
    ```
    """
  end

  # what changes when the code of an example screen goes into the application, read from it
  defp copy_notes(pattern, code) do
    [
      frame_note(pattern, code),
      "Passe os textos por `gettext`, com o português como id: `gettext(\"Meus pedidos\")`.",
      data_note(code),
      summary_note(code),
      String.contains?(code, "<.status_badge") &&
        "O `kind` e o texto de cada status saem de uma função por recurso, como `order_kind/1`.",
      String.contains?(code, "<.tabs") &&
        "Cada aba tem a própria URL: leia o parâmetro em `handle_params/3`, aceite só os " <>
          "valores conhecidos e marque a aba atual com `active`.",
      event_note(code),
      upload_note(code),
      rows_note(code),
      String.contains?(code, "selected={@selected}") &&
        "`@selected` guarda os ids marcados. `select-all` marca ou desmarca só as linhas da " <>
          "página; ao trocar de página, buscar ou filtrar, esvazie a seleção, para a ação não " <>
          "pegar linhas fora da vista.",
      String.contains?(code, "<.bulk_actions") &&
        "Depois de executar a ação em massa, esvazie a seleção, feche a confirmação com " <>
          "`push_hide_modal/2` e avise com `flash`, dizendo a quantidade com `ngettext`.",
      String.contains?(code, "show_modal(") and not String.contains?(code, "<.bulk_actions") &&
        "Depois de executar a ação do modal, feche-o com `push_hide_modal/2` e avise com " <>
          "`flash`; se der erro, ele continua aberto.",
      String.contains?(code, "<.form") &&
        "`novalidate` deixa o erro por conta do servidor, embaixo do campo e em português: " <>
          "mantenha o atributo e valide tudo no changeset.",
      String.contains?(code, "/design-system") &&
        "Troque os endereços `/design-system` pelas rotas do app."
    ]
    |> Enum.filter(& &1)
  end

  defp upload_note(code) do
    String.contains?(code, "<.upload") &&
      "`@upload` é o `@uploads.receipt` de `allow_upload/3`, chamado no `mount/3` com " <>
        "`accept`, `max_file_size` e `auto_upload: true`, os limites que o `hint` diz. " <>
        "`remove-upload` chama `cancel_upload/3`, e o `save` lê o arquivo com " <>
        "`consume_uploaded_entries/3`."
  end

  defp rows_note(code) do
    String.contains?(code, "<.inputs_for") &&
      "`add-item` e `remove-item` mexem nos parâmetros guardados em `validate`. A linha nova " <>
        "vai sem as chaves dos campos (`%{}`): com a chave, mesmo vazia, o campo conta como " <>
        "usado e a linha já aparece com erros. Com Ecto, o " <>
        "`<.inputs_for>` tira do changeset as linhas e o erro de cada uma (`cast_assoc` ou " <>
        "`cast_embed`, com `on_replace: :delete`). Sem Ecto, o form de um mapa não leva erros " <>
        "às linhas: monte um por linha, com `to_form(linha, as: \"order[items][\#{i}]\", " <>
        "errors: erros)`, e percorra-os com `:for` no lugar do `<.inputs_for>`."
  end

  defp frame_note(%{public: true}, _code) do
    "Página pública: a `<.navbar>` da tela ocupa o lugar do cabeçalho do app. Em vez de " <>
      "`<Layouts.app>`, crie em `Layouts` um layout sem cabeçalho, com o `<.flash_group>`."
  end

  defp frame_note(%{width: nil}, _code), do: "Envolva a tela em `<Layouts.app flash={@flash}>`."

  # the screen sets its own width, for the preview: in the application Layouts.app does it
  defp frame_note(%{width: width} = pattern, code) do
    header = if pattern.header, do: "", else: " header={false}"
    note = "Envolva a tela em `<Layouts.app flash={@flash} width=\"#{width}\"#{header}>`"

    width_note =
      if String.contains?(code, "max-w-#{width}"),
        do: ", que já dá a largura: tire o `max-w-#{width}` da primeira `div`.",
        else: "."

    note <> width_note <> header_note(pattern)
  end

  defp header_note(%{header: true}), do: ""

  defp header_note(%{signed_in: signed_in}) do
    without = " O cabeçalho do app fica de fora, para o logo não aparecer duas vezes."

    session =
      " Com `phx.gen.auth`, entrar e confirmar também abrem com a sessão (antes de uma ação " <>
        "sensível): nelas, use `header={!!@current_scope}`, para o menu da conta dar a saída."

    if signed_in, do: without <> session, else: without
  end

  defp summary_note(code) do
    String.contains?(code, "<.error_summary") &&
      "`@submitted?` começa `false` e vira `true` quando salvar ou continuar falha: antes " <>
        "disso, o resumo apareceria enquanto a pessoa ainda digita. Em etapas, volta a " <>
        "`false` ao avançar."
  end

  defp data_note(code) do
    assigns =
      # not the @ of an e-mail address
      ~r/(?<![\w.])@[a-z_]+\??/
      |> Regex.scan(code)
      |> List.flatten()
      |> Enum.uniq()
      |> Enum.map_join(", ", &"`#{&1}`")

    form =
      if String.contains?(code, "@form"),
        do: " O `@form` vem de `to_form/2`, sobre o changeset ou, sem Ecto, os parâmetros.",
        else: ""

    case assigns do
      "" -> "Troque os textos e valores de exemplo pelos reais."
      _ -> "Troque os dados de exemplo pelos reais, inclusive #{assigns}.#{form}"
    end
  end

  defp event_note(code) do
    events =
      ~r/(?:(?:phx-click|phx-change|phx-submit|on_click)="|JS\.push\(")([a-z-]+)"/
      |> Regex.scan(code, capture: :all_but_first)
      |> List.flatten()

    # <.pagination>, <.upload> and <.table selected> send theirs without the screen naming them
    events =
      events ++
        for {part, sent} <- [
              {"<.pagination", ["page"]},
              {"<.upload", ["remove-upload"]},
              {"selected={@selected}", ["select-row", "select-all", "clear-selection"]}
            ],
            String.contains?(code, part),
            event <- sent,
            do: event

    buttons = "os botões sem ação ganham `navigate` ou `phx-click`"

    cond do
      events != [] ->
        {word, names} =
          case Enum.uniq(events) do
            [event] -> {"o evento", "`#{event}`"}
            events -> {"os eventos", Enum.map_join(events, ", ", &"`#{&1}`")}
          end

        "Trate em `handle_event/3` #{word} #{names}; #{buttons}."

      String.contains?(code, "<.button") ->
        "Na aplicação, #{buttons}."

      true ->
        nil
    end
  end

  @doc """
  The generated section of `design/DECISOES.md`: what was chosen, what was left at the default
  and the contrast alerts accepted when saving.
  """
  def decisions(model) do
    """
    ## Escolhas

    - Temas: #{Enum.map_join(model.themes, ", ", & &1.name)}
    - Tema padrão: #{Enum.find_value(model.themes, "nenhum", &(&1.default && &1.name))}
    - Tema do modo escuro: #{Model.dark_theme(model).name}
    #{Enum.map_join(model.fonts.roles, "", fn role -> "- Fonte `font-#{role.token}`: #{role.family}#{source(model, role)}\n" end)}\
    - Logo: #{if model.logo, do: "enviado (#{model.logo.ext}), gravado sem alterações", else: "nenhum: aparece o logo do Phoenix"}

    ## Padrões assumidos

    #{assumed(model)}
    ## Alertas de contraste aceitos

    #{alerts(model)}\
    """
  end

  defp source(model, role) do
    case Enum.find(model.fonts.families, &(&1.name == role.family)) do
      %{source: "upload"} -> " (arquivo no projeto)"
      %{source: "google"} -> " (Google Fonts, servida pelo projeto)"
      nil -> " (do sistema)"
    end
  end

  defp assumed(model) do
    default = TypeScale.default()

    lines =
      for {key, label} <- [
            base: "Tamanho base do texto",
            scale: "Escala tipográfica",
            line_height: "Altura de linha",
            tracking: "Espaçamento entre letras dos títulos"
          ],
          Map.fetch!(model.typography, key) == Map.fetch!(default, key),
          do: "- #{label}: #{show(Map.fetch!(default, key))}\n"

    if lines == [], do: "Nenhum: tudo foi escolhido.\n", else: Enum.join(lines)
  end

  defp show("tailwind"), do: "a do Tailwind"
  defp show(value) when is_float(value), do: Color.number(value, 3)
  defp show(value), do: value

  defp alerts(model) do
    required = Model.failures(model, true)
    advisory = Model.failures(model, false)

    accepted =
      if required == [],
        do: "Nenhum par de texto obrigatório abaixo de 4,5:1.\n",
        else: Enum.map_join(required, "", &alert/1)

    if advisory == [] do
      accepted
    else
      accepted <>
        "\nAbaixo de 4,5:1 em usos ocasionais (evite como texto):\n\n" <>
        Enum.map_join(advisory, "", &alert/1)
    end
  end

  defp alert({theme, pair}) do
    "- #{theme}: #{Theme.describe(pair, "`")}, #{Theme.format_ratio(pair.ratio)}:1\n"
  end
end
