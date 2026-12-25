# Exemplo de uso: do `run.sh` ao merge

Este documento acompanha uma funcionalidade inteira pelo fluxo de desenvolvimento, para mostrar
como as skills, as bibliotecas e as verificações do projeto se encaixam. É um exemplo
narrativo: os trechos são ilustrativos, e o que a IA escreve de fato varia de projeto para
projeto. O passo a passo de referência está em "Construção da aplicação" no `README.md`, e o
que cada ferramenta faz está em "Stack e ferramentas".

[![Sequência do exemplo: você, a IA, as skills e as verificações](exemplo-de-uso.svg)](exemplo-de-uso.html)

A versão interativa do diagrama está em [`exemplo-de-uso.html`](exemplo-de-uso.html) (abra o
arquivo no navegador).

## O cenário

Uma loja pequena quer que os **clientes acompanhem os próprios pedidos**: ver a lista, abrir um
pedido e saber em que etapa ele está. O projeto se chama `loja` e usa Ecto, UUID e autenticação.

| Etapa | Skills | O que entra em ação |
|---|---|---|
| 0. Criar e publicar | `/setup-matt-pocock-skills` | `run.sh`, `gh`, a primeira CI, o Dependabot, o plugin das skills do Matt Pocock |
| 1. Design system | — | a página `/design-system`, daisyUI, Tailwind, Figtree e Lato |
| 2 a 4. Domínio, spec e telas | `/grill-with-docs`, `/research`, `/to-spec`, `/screens` | `GLOSSARY.md`, ADR, spec, `docs/ui/screens.md`, `docs/ui/flows/` |
| 5. Protótipo | `/prototype-screen` | `/dev/prototypes`, Lucide, Gettext, `mix precommit`, `playwright-cli` |
| 6. Tickets | `/to-tickets` | tracer bullets |
| 7. Implementação | `/implement`, `/tdd`, `/code-review` | Ecto, scopes, streams, LiveViewTest, a regra do `deps/`, o `precommit` inteiro, o hook `commit-msg`, `playwright-cli` |
| 8. Teste das telas | `/test-screens` | `playwright-cli`, os critérios de aceite, o `design/` e o `GLOSSARY.md` |
| 9. PR | `/security-review`, `/pr` | a CI (`checks`, `secrets`, `image` com o Trivy) |
| 10. Retrospectiva | `/retro` | `AGENTS.md` |
| 11. Depois | `/next-step`, `/diagnosing-bugs` | Dependabot |

## 0. Criar e publicar

**Você:**

```bash
git clone https://github.com/VitorGuimaraes/phx_dev_env.git
cd phx_dev_env
./run.sh --name loja --ecto --uuid --auth
cd ../loja
git add . && git commit -m "🔧 chore: create the project"
gh repo create loja --private --source . --push
```

**O `run.sh`** cria o projeto Phoenix pelo container, gera a autenticação em LiveView
(`mix phx.gen.auth`), escolhe portas livres (por exemplo, a app em `localhost:4000` e o banco
em `localhost:6032`, as duas só nesta máquina), troca os Heroicons pelo Lucide, instala as
fontes, define a Content-Security-Policy com nonce, adiciona o Credo, o Sobelow e as auditorias
ao `mix precommit`, grava o `interface_rules_test.exs`, que reprova ali as telas fora do design
system, e escreve o `AGENTS.md`, o `CLAUDE.md` e as skills do projeto. As telas e os e-mails da
conta, que o `phx.gen.auth` escreve em inglês, saem em português, e a página inicial do
`phx.new` dá lugar a uma simples, também em português, com o nome do projeto. As páginas de erro
também saem em português; em desenvolvimento, o Phoenix segue mostrando a tela de depuração dele.

**No push**, a CI roda três jobs: `checks` (as mesmas verificações do `precommit`, com o
PostgreSQL como serviço), `secrets` (o gitleaks no histórico) e `image` (o build da release e o
Trivy, que procura vulnerabilidades na imagem). A partir da semana seguinte, o Dependabot abre
os PRs de atualização.

Então suba os serviços e o servidor: `make up`, `make app.setup` e `make app`.

**Você** abre o Claude Code na pasta `loja` e confia nela. Como o `run.sh` habilitou o plugin
das skills do Matt Pocock no `.claude/settings.json`, o Claude Code oferece instalá-lo; você
aceita e roda, uma vez:

```
/setup-matt-pocock-skills
```

**A IA** pergunta onde ficam as specs e os tickets. Você escolhe as issues do GitHub, já que o
repositório foi criado com o `gh`, e ela grava a escolha em `docs/agents/` e no `CLAUDE.md`.

## 1. Design system

Feito uma vez, enquanto as etapas 2 a 4 andam. É um passo seu, sem skill: a IA não escolhe
cores, fontes nem logo.

**Você** roda `make app` e abre `localhost:4000/design-system`. Parte de um tema pronto do
daisyUI, troca a cor `primary` pela da loja (aceitando a sugestão da página quando o contraste
fica abaixo de 4,5:1), escolhe uma fonte do Google Fonts para os títulos, envia o logo e confere
os componentes e as telas de exemplo em 320 px e nos dois temas. Então clica em **Salvar**, vê a
lista dos arquivos que vão mudar e confirma.

**A página** grava o `assets/css/theme.css`, o `design/tokens.json`, a fonte e o logo, o
`design/DESIGN.md` com um arquivo por componente, por padrão de tela e por variação de tela, o
`design/DECISOES.md` e a seção “Interface” do `AGENTS.md`. Essa seção traz o mapa “Qual tela
seguir”, do que a tela precisa mostrar até o modelo (por exemplo, “Vários registros” →
`design/padroes/lista.md`).

**Você** confere com `git diff` e faz o commit. A partir daí, toda tela que a IA cria usa só
esses componentes, cores e fontes.

## 2 a 4. Domínio, spec e telas

As três etapas rodam numa única conversa, sem `/clear`.

**Domínio.** Você roda:

```
/grill-with-docs os clientes acompanham os próprios pedidos
```

A IA entrevista em rodadas, sempre com uma resposta recomendada:

> **Pergunta 3.** Quais são as etapas de um pedido? Recomendo: `recebido`, `em separação`,
> `enviado` e `entregue`, sem voltar de etapa. Um pedido cancelado é uma etapa ou outra coisa?

As respostas viram termos no `GLOSSARY.md` (Pedido, Item do pedido, Etapa) e decisões em
`docs/adr/`, como "0001: a etapa do pedido é um `Ecto.Enum`, e só avança". Quando uma resposta
depende de documentação (por exemplo, "o `Ecto.Enum` guarda o valor como string ou como
inteiro?"), você pede um `/research`, e um agente lê a documentação em segundo plano e devolve
um arquivo com as citações.

**Spec.** `/to-spec` escreve o problema, a solução e as user stories numeradas, sem entrevistar
de novo, e publica a spec como a issue `#1`:

> 1. Como cliente, quero ver a lista dos meus pedidos, para saber o que já comprei.
> 2. Como cliente, quero abrir um pedido, para ver os itens e a etapa em que ele está.
> 3. Como cliente, não quero ver os pedidos de outra pessoa.

**Telas.** `/screens <spec>` completa os critérios de aceite de cada story, perguntando o que
a spec não diz:

> - Dado que não tenho pedidos, quando abro `/orders`, então vejo "Você ainda não tem pedidos".
> - Dado um pedido de outro cliente, quando abro o endereço dele, então vejo "Pedido não
>   encontrado".

Com os critérios confirmados por você, ela pergunta se pode registrá-los em um comentário na
issue `#1`. Em seguida, propõe duas telas e, para cada uma, o `Pattern` (o modelo de
`design/padroes/` que ela segue) e se precisa de protótipo. Depois da sua confirmação, grava as
entradas em `docs/ui/screens.md` e o fluxo em `docs/ui/flows/pedidos.md`:

```markdown
## Pedidos

- Route: `/orders` — LiveView: `LojaWeb.OrderLive.Index`
- Specs: #1 (stories 1, 3)
- States: com pedidos, vazio, outro cliente
- Pattern: lista
- Prototype: required
- Status: specified
```

A tela `/orders/:id` fica com `Pattern: detalhe` e `Prototype: none`, porque os componentes
existentes bastam. Com isso a spec está definida, e você roda `/clear`.

## 5. Protótipo

Numa conversa nova:

```
/prototype-screen pedidos
```

**A IA** cria `LojaWeb.Prototypes.OrderLive.Index` em `dev/loja_web/prototypes/`, seguindo o
modelo do `Pattern` da tela (`design/padroes/lista.md`), com os estados `filled`, `empty` e
`not_found` e dados falsos em português (nomes longos, listas compridas, etapas variadas). Ela
usa só o design system: os componentes de `design/componentes/`, os ícones do Lucide
(`lucide-package` para o pedido, `lucide-truck` para `enviado`) e `gettext` em todo texto. Roda
o `mix precommit`, no qual o teste dos protótipos renderiza todos os estados e o
`interface_rules_test.exs` reprova botão, campo, tabela ou formulário escrito em HTML, classe de
componente, cor fora do tema e `data-confirm`. Depois marca a tela como `prototyped` e faz o
commit. Antes de passar os links, ela usa os três estados no navegador com o `playwright-cli`
(320 e 1280 px, temas, teclado, console) e corrige o que encontrar.

**Você** abre `localhost:4000/dev/prototypes/orders`, troca os estados e o tema na barra de
ferramentas e vê a tela no celular e no desktop. Você pede "mostre a data prevista de entrega
nos pedidos enviados". Isso é um dado novo, então a IA atualiza antes os critérios da spec e a
entrada em `docs/ui/screens.md`: o protótipo nunca decide uma regra sozinho.

Quando estiver certo, **você** muda o status para `approved`. A IA move o markup para
`order_list/1` em `lib/loja_web/components/order_components.ex`, que o LiveView real vai usar,
e sugere os tickets: o estado `filled` é o esqueleto, e cada outro estado vira um ticket
bloqueado por ele.

## 6. Tickets

Numa conversa nova, `/to-tickets #1`. A IA propõe os tracer bullets, você
ajusta e ela os publica:

| Ticket | Critérios | Bloqueado por |
|---|---|---|
| 1. Esqueleto: lista de pedidos | caminho principal (`filled`) | — |
| 2. Estado vazio | `empty` | 1 |
| 3. Detalhe do pedido | stories 2 e a data prevista | 1 |
| 4. Pedido de outro cliente | `not_found` | 3 |

Cada ticket atravessa todas as camadas de que precisa e já aparece no navegador. Nenhum ticket
é "criar os schemas".

## 7. Implementação

Uma conversa por ticket, começando pelo que não tem bloqueio:

```
/implement 1
```

**A IA** trabalha com `/tdd`: primeiro um teste de LiveView que falha (`Phoenix.LiveViewTest`
com o LazyHTML), depois o mínimo de código para ele passar.

```elixir
test "lista os pedidos do cliente", %{conn: conn, user: user} do
  order_fixture(user, number: "1042")
  {:ok, view, _html} = live(conn, ~p"/orders")
  assert has_element?(view, "#orders", "1042")
end
```

Para fazê-lo passar, ela escreve a migration, o schema `Loja.Orders.Order` com
`field :stage, Ecto.Enum`, a função `Orders.list_orders(scope)`, que recebe o scope do usuário
gerado pelo `phx.gen.auth`, e o LiveView com um stream, renderizando o `order_list/1` aprovado.
Antes de usar o `Ecto.Enum` e o `stream/4`, ela lê a documentação em `deps/`, na versão do
`mix.lock`, como manda o `AGENTS.md`.

Antes do commit, roda o `mix precommit`: compila com warnings como erros, formata, roda o Credo,
o Sobelow, o `mix deps.audit`, o `mix hex.audit` e os testes, entre eles o
`interface_rules_test.exs`, que cobra das telas em `lib/` as mesmas regras dos protótipos. Então
faz o commit, que o hook `commit-msg` valida, roda o `/code-review` (o que foge das convenções e
da spec, e os code smells) e commita as correções que ele apontar:

```
✨ feat(orders): list the customer's orders
```

**A IA** compara `/orders` com o estado `filled` do protótipo no navegador, entrando com uma
conta de teste, e diz o que conferiu. Os tickets 2 a 4 seguem igual, com `/clear` entre eles.
Quando o último ticket da tela fecha, ela vai para `implemented`.

## 8. Teste das telas

Depois do commit do último ticket, numa conversa nova:

```
/test-screens #1
```

**A IA** lê os critérios de aceite, o `design/` e o `GLOSSARY.md`, cria duas contas de teste
(os links de acesso chegam em `/dev/mailbox`), executa cada critério em `/orders` e
`/orders/:id`, tenta quebrar as duas telas (recarregar, voltar, o endereço do pedido de outra
conta) e as compara. Então entrega a lista, sem mudar o código:

> 1. **alta** — `/orders`, 320 px: o número do pedido e a etapa se sobrepõem. Esperado: nada
>    cortado nem sobreposto a partir de 320 px (`design/DESIGN.md`)
> 2. **baixa** — a data prevista aparece como `20/12/2026` na lista e como `2026-12-20` no
>    detalhe
> 3. **baixa** — o detalhe volta para a lista por um botão "Retornar"; o resto do app usa
>    "Voltar"
>
> Critérios: 6 de 6 passaram. Não testado: o e-mail de aviso, que ainda não tem tela.

**Você** pede a correção das três. A IA corrige no componente, e não tela por tela, acrescenta um
teste de LiveView para a data e o texto do botão (a sobreposição só se vê no navegador, e ela
confere de novo lá), faz o commit e grava `Tested: <commit>` nas duas telas. Você as confere no
navegador e as marca como `reviewed`.

## 9. Pull request

**Você** pede o PR, na mesma conversa. Como o diff toca `lib/` e as migrations, a IA roda antes o
`/security-review`, que encontra o que as ferramentas automáticas não pegam:

> Um `handle_event` de `OrderLive.Show` busca o pedido com `Orders.get_order!/1`, pelo id que
> vem do navegador e sem o scope do usuário. A tela só envia o id do próprio pedido, mas um
> evento forjado lê o de outro cliente.

O teste das telas não vê isso, porque pela tela só aparecem os próprios pedidos. O Sobelow
também não, porque a query é válida: o erro é de autorização. A IA troca a
função por `get_order!(scope, id)`, acrescenta um teste para o caso e roda o `precommit` de
novo. Então usa o `/pr` para escrever o corpo do PR, com a mudança, as evidências e o risco do
merge.

Na CI, o PR passa pelo `checks` e pelo `secrets`. Depois do merge na `main`, o job `image`
gera a imagem de produção e o Trivy confirma que ela não tem vulnerabilidades altas ou críticas
com correção publicada.

## 10. Retrospectiva

Na conversa do PR, antes do `/clear`, `/retro`. A IA aponta o que travou o trabalho e
propõe uma melhoria no ambiente, não no código, por exemplo:

> O `get_order!` sem scope só apareceu no `/security-review`. Proponho uma regra no `AGENTS.md`:
> "toda função de contexto que lê dados de um usuário recebe o `scope` como primeiro argumento".

Você aplica as que fizerem sentido, e a próxima funcionalidade começa na etapa 2.

## 11. Depois

- Ao voltar ao projeto depois de uma pausa, `/next-step` lê o design system, as specs, o
  `docs/ui/screens.md`, os tickets e o git, e diz qual skill rodar agora
- Na segunda-feira, o Dependabot abre um PR atualizando o `phoenix_live_view`. A CI o valida, e
  você faz o merge se ela passar
- Um bug difícil, como "a lista some depois de um tempo na página", vai para
  `/diagnosing-bugs`, que monta um laço de diagnóstico antes de mudar o código
