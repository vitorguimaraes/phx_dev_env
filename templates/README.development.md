
## Desenvolvimento

Este projeto roda no Docker: Elixir e Erlang não precisam estar instalados no host.

O guia de uso em uma página só, com os diagramas do fluxo, está em [`docs/guia.html`](docs/guia.html)
(abra o arquivo no navegador).

Depois de clonar, rode uma vez:

```bash
cp .env.example .env
git config core.hooksPath .githooks
```

O `.env.example` traz os ids de usuário de quem criou o projeto: se o seu `id -u` ou `id -g` for
outro, ajuste `HOST_UID` e `HOST_GID` no `.env` antes de subir os serviços.

Para subir os serviços e o servidor:

- `./scripts/dev.sh` abre um shell no container da aplicação; depois rode `mix setup` e `make app`
- Ou, pelo host com `make` instalado: `make up`, `make app.setup` e `make app`

Acesse [`localhost:__APP_HOST_PORT__`](http://localhost:__APP_HOST_PORT__) (`APP_HOST_PORT` no `.env`); a app só é acessível a partir da sua máquina, não da rede local.

### Verificações

- **Antes de cada commit**, `make app.precommit`: compila com warnings como erros, formata o
  código e roda o Credo, o Sobelow, o `mix deps.audit` (dependências com vulnerabilidades
  conhecidas), o `mix hex.audit` (dependências retiradas pelos autores) e os testes. Um deles,
  o `interface_rules_test.exs`, reprova uma tela (ou um protótipo dela) com botão, campo, tabela ou formulário em HTML,
  classe de componente escrita à mão, cor fora do tema, `data-confirm` ou, como texto, uma cor abaixo
  de 4,5:1 em algum tema (`text-secondary`, `link-secondary`): use o componente de
  `design/componentes/`. A lista de exceções dele só cresce com a sua aprovação
- **A cada push e pull request**, a CI (`.github/workflows/ci.yml`) roda as mesmas verificações
  e procura segredos commitados por engano (gitleaks)
- **No push para a `main` e toda segunda-feira**, a CI gera a imagem de produção e procura
  vulnerabilidades nela (Trivy)
- **Toda semana**, o Dependabot (`.github/dependabot.yml`) abre um PR de atualização das
  dependências e das actions; a CI valida cada um

As mensagens de commit seguem o formato `<gitmoji> <type>(<scope>): <description>` e são validadas
pelo `.githooks/commit-msg`. As convenções do projeto estão no `AGENTS.md`. O que cada ferramenta faz está
em "Stack e ferramentas".

## Imagem de produção

O `Dockerfile` gera uma imagem de release (criada pelo `mix phx.gen.release --docker`);
o `Dockerfile.dev` é só para desenvolvimento. Para testá-la localmente (em `localhost:8080`):

```bash
docker build -t __APP__ .
docker run --rm -p 8080:4000 -e PHX_HOST=localhost \
  -e SECRET_KEY_BASE=$(docker exec __APP_CONTAINER__ mix phx.gen.secret) \
<!-- db:start -->
  -e DATABASE_URL=ecto://user:password@host/database \
<!-- db:end -->
<!-- auth:start -->
  -e MAIL_FROM=nao-responda@seudominio.com.br \
<!-- auth:end -->
  __APP__
```

<!-- db:start -->
Rode as migrations com a mesma imagem e as mesmas variáveis: `docker run ... __APP__ /app/bin/migrate`.

<!-- db:end -->
<!-- auth:start -->
Antes de publicar, acerte o envio dos e-mails da conta (entrar, confirmar e trocar o e-mail):

- defina `MAIL_FROM` com um endereço seu; sem ela, o remetente é `contact@example.com`
- configure um adapter do Swoosh em `config/runtime.exs` (há um exemplo comentado lá): o projeto
  vem com o `Swoosh.Adapters.Local`, com o qual o envio falha em produção

<!-- auth:end -->
## Comandos do makefile

Os comandos `app.*` funcionam tanto pelo host (eles rodam via `docker compose exec`) quanto dentro
do container da aplicação.

- `make up` / `make down` (só no host): sobe / para os serviços
- `make shell` (só no host): abre um shell no container da aplicação
- `make app.setup`: baixa as dependências, cria o banco e gera os assets (`mix setup`)
- `make app`: sobe o servidor com um shell interativo (`iex -S mix phx.server`)
<!-- db:start -->
- `make app.migrate`: roda as migrations
<!-- db:end -->
- `make app.test`: roda os testes e formata o código. Aceita um arquivo:
  `make app.test test/my_test.exs`
- `make app.test.watch`: roda os testes a cada mudança nos arquivos
- `make app.precommit`: as verificações de antes do commit (veja "Verificações")
- `make app.credo`: roda o Credo no modo strict

## Docker

- `docker compose up -d` / `docker compose down`: sobe / para os serviços
- `docker exec -it __APP_CONTAINER__ sh`: abre um shell no container em execução
- `docker compose run --rm app_service sh`: roda um container novo com shell e o remove ao sair
<!-- db:start -->
- `docker compose down -v`: para os serviços e apaga o volume do banco (ele é recriado na
  próxima subida)

### Banco de dados

Para conectar um cliente (DBeaver, por exemplo), use os valores do `.env`:

- Host: `localhost`; porta: `DB_HOST_PORT` (acessível só a partir da sua máquina)
- Banco, usuário e senha: `POSTGRES_DB`, `POSTGRES_USER` e `POSTGRES_PASSWORD`
<!-- db:end -->

## Stack e ferramentas

O que o projeto usa, para que serve e quando entra em ação. As versões exatas estão no `mix.lock`.

### Base

| Item | Para que serve | Quando é usado |
|---|---|---|
| Elixir e Phoenix 1.8 | linguagem e framework web | sempre |
| Phoenix LiveView | telas interativas renderizadas no servidor, sem uma SPA em JavaScript | em todas as telas; o JS próprio vai em colocated hooks |
| Bandit | servidor HTTP do Phoenix | ao rodar `make app` e na release |
<!-- db:start -->
| Ecto, `ecto_sql` e Postgrex | schemas, changesets, queries e migrations sobre o PostgreSQL | em todo acesso a dados |
| PostgreSQL 18 | banco de dados, no serviço `db_service` | em dev e test (container) e na CI (serviço do job) |
| `bcrypt_elixir` (com `--auth`) | hash das senhas da autenticação gerada | ao cadastrar e ao fazer login |
<!-- db:end -->
| Swoosh | envio de e-mails; em dev, as mensagens aparecem em `/dev/mailbox` | nos e-mails da autenticação e nos que você criar |
| Req | cliente HTTP | ao chamar APIs externas; o Swoosh o usa em produção |
| Gettext | traduções; o locale padrão é `pt_BR`, e já saem em português os erros do Ecto, os textos do layout e dos componentes, os textos fixos das telas do `mix phx.gen.live` e do `mix phx.gen.html`, a página inicial, as páginas de erro e, com `--auth`, as telas e os e-mails da conta | em todo texto da interface |
| Jason | JSON | nas APIs, nos logs e no LiveView |
| Telemetry e LiveDashboard | métricas da app em `/dev/dashboard` | em dev, para investigar desempenho |
| `dns_cluster` | conecta os nós da release por DNS | só em produção, se houver mais de um nó |

### Interface

| Item | Para que serve | Quando é usado |
|---|---|---|
| Tailwind CSS | estilos por classes utilitárias, pelo binário standalone (sem Node) | ao gerar os assets (`mix setup`, `make app`) |
| daisyUI 5 | componentes e temas sobre o Tailwind; vem do GitHub, fixado por tag no `mix.lock` | nos componentes; os temas são escolhidos em `/design-system` (passo 1) |
| esbuild | empacota o `assets/js`, também sem Node | ao gerar os assets |
| Lucide | ícones (`<.icon name="lucide-...">`) no lugar dos Heroicons, inclusive nos geradores `mix phx.gen.*` | em toda tela com ícones |
| Poppins e Figtree | fontes iniciais dos títulos e da interface, servidas pelo próprio projeto (sem Google Fonts, o que mantém a CSP restrita); dá para trocar em `/design-system` | sempre |
| `phoenix_live_reload` | recarrega o navegador quando um arquivo muda | em dev |
| `/design-system` e `/dev/prototypes` | o gerador do design system e os protótipos das telas, compilados só em dev e test | nos passos 1 e 5 |
| componentes de `UI` | um componente de função para cada componente do daisyUI, em `lib/__APP___web/components/ui/`; botões, campos e tabelas continuam no `core_components.ex` | em toda tela |

### Qualidade e testes

| Item | Para que serve | Quando é usado |
|---|---|---|
| ExUnit, `Phoenix.LiveViewTest` e LazyHTML | testes de unidade e de LiveView; o LazyHTML lê o HTML renderizado | `make app.test`, no `precommit` e na CI |
| `mix_test_watch` | roda os testes a cada mudança | `make app.test.watch` |
| Playwright CLI (skill `playwright-cli`) | a IA testa a usabilidade, a interface e o JavaScript das telas no navegador | nos passos 5, 7 e 8; não roda na CI |
| `compile --warnings-as-errors` | transforma warnings em erros, inclusive funções que não existem ou foram descontinuadas | no `precommit` e na CI |
| `mix format` | formatação padrão do Elixir | no `precommit` e no `make app.test` |
| Credo | consistência e legibilidade do código | no `precommit` e na CI; `make app.credo` roda no modo strict |
| `.githooks/commit-msg` | valida o formato `<gitmoji> <type>(<scope>): <description>` | a cada commit |

### Segurança

| Item | Para que serve | Quando é usado |
|---|---|---|
| Sobelow | análise estática de segurança do Phoenix: XSS, SQL injection, configurações inseguras | no `precommit` e na CI; as vulnerabilidades de dependências ficam com o `deps.audit` |
| `mix deps.audit` (mix_audit) | confere o `mix.lock` contra a base de vulnerabilidades conhecidas | no `precommit` e na CI (precisa de internet) |
| `mix hex.audit` | avisa sobre pacotes retirados pelos autores | no `precommit` e na CI |
| Content-Security-Policy com nonce | só roda script inline com o nonce da requisição; bloqueia `onclick=` e `javascript:` | em toda resposta HTML (`plugs/content_security_policy.ex`) |
| gitleaks | procura segredos commitados no histórico do git; o `.gitleaks.toml` libera só o `secret_key_base` de dev e test | job `secrets` da CI, a cada push e PR |
| Trivy | procura vulnerabilidades altas e críticas, com correção publicada, na imagem de produção | job `image` da CI, no push para a `main` e toda segunda-feira |
| `apt-get upgrade` no `Dockerfile` | atualiza os pacotes do Debian da imagem de produção, que vem fixada numa data | a cada build da imagem |
| Dependabot | PRs semanais de atualização das dependências mix, das actions e da imagem do Postgres no `docker-compose.yaml`, quando há banco. Não atualiza as imagens do Elixir (veja o `AGENTS.md`), nem as do gitleaks e do Trivy, que estão fixadas no `ci.yml` | toda semana |
| Portas em `127.0.0.1` | a app e o banco só aceitam conexões desta máquina | sempre, em dev |
| `/security-review` | revisão do diff atrás do que as ferramentas não pegam: autorização, queries sem escopo, dados sensíveis em log | antes do PR, quando o diff toca `lib/`, `config/` ou as migrations (passo 9) |
| `security-audit` (Cloudflare, opcional) | auditoria do código inteiro, com subagentes: a rota sem a verificação que as vizinhas fazem, o token expirado que ainda é aceito, a dependência vulnerável que o código de fato chama (ela lê o `mix.lock`) | antes do primeiro deploy, antes de releases e depois de uma funcionalidade grande |
| LGPD Skills (opcional) | diagnóstico de privacidade do que o código de fato guarda, e os documentos (política de privacidade, registro das operações) | quando houver dados pessoais: no desenho e antes da produção |

### CI e entrega

| Item | Para que serve | Quando é usado |
|---|---|---|
| GitHub Actions: job `checks` | confere com o `scripts/check-images.sh` que o `Dockerfile`, o `Dockerfile.dev` e a CI usam a mesma imagem de Elixir; roda o equivalente ao `mix precommit` nessa imagem, com cache de `deps/` e `_build/` | a cada push e PR |
<!-- db:start -->
| Serviço `postgres:18-alpine` no job `checks` | o banco dos testes na CI | a cada push e PR |
<!-- db:end -->
| GitHub Actions: jobs `secrets` e `image` | o gitleaks; o build da release com o Trivy | `secrets` a cada push e PR; `image` na `main` e toda semana |
| `Dockerfile` (`mix phx.gen.release --docker`) | imagem de produção com a release e o `bin/server` | no deploy e no job `image` |
| `Dockerfile.dev` e `docker-compose.yaml` | imagem e serviços de desenvolvimento, com o usuário do host (os arquivos ficam no seu usuário). A imagem é a do builder de produção (`hexpm/elixir`, Debian): mesmas versões de Elixir e OTP em dev, na CI e em produção | sempre, em dev |

## Construção da aplicação

A aplicação é construída com um agente de IA (Claude Code) e as
[skills do Matt Pocock](https://github.com/mattpocock/skills), nos passos abaixo. O passo 1 é
feito uma vez, antes da primeira tela; os passos 2 a 10 se repetem a cada funcionalidade (a
partir do 4, quando a spec já vem pronta).

[![Fluxo de desenvolvimento: entradas, portão, skills de cada etapa e entrega](docs/fluxo-de-desenvolvimento.svg)](docs/fluxo-de-desenvolvimento.html)

A versão interativa, com tema claro e escuro, zoom e os cards das pastas, dos templates e das verificações, está em [`docs/fluxo-de-desenvolvimento.html`](docs/fluxo-de-desenvolvimento.html) (abra o arquivo no navegador; o GitHub mostra só o código-fonte).

Para ver o fluxo aplicado a uma funcionalidade inteira, com as skills, as bibliotecas e as verificações de cada etapa, leia o [exemplo de uso](docs/exemplo-de-uso.md): uma loja em que os clientes acompanham os próprios pedidos, do `./run.sh` ao merge.

### Ferramentas

- **Claude Code**, aberto na pasta do projeto. As skills do projeto ficam em `.claude/skills/`;
  o `/security-review` já vem com o Claude Code
- **Skills do Matt Pocock**: o plugin já vem habilitado no `.claude/settings.json` do projeto.
  Na primeira vez que você abre o Claude Code na pasta e confia nela, ele oferece instalar o
  plugin: aceite. Ele se atualiza sozinho, e quem clonar o repositório recebe as mesmas skills.
  Se você recusou ou a oferta não apareceu, instale com
  `/plugin install mattpocock-skills@claude-plugins-official`. O fluxo abaixo foi testado com o
  plugin no commit `49dd158` (`mattpocock_skills_tested` no `.phx_dev_env`): se uma skill citada
  aqui não existir mais, confira o histórico do [repositório do plugin](https://github.com/mattpocock/skills)
- **Configuração das skills do Matt** (uma vez por projeto): rode `/setup-matt-pocock-skills`
  para escolher onde ficam as specs e os tickets (issues do GitHub, com o CLI `gh` logado, ou
  arquivos locais). Ele grava a escolha em `docs/agents/` e no `CLAUDE.md`. Enquanto ele não
  roda, o `/next-step` lembra você de rodá-lo
- **Playwright CLI**, da Microsoft: a skill já vem no projeto (`.claude/skills/playwright-cli/`)
  e deixa a IA usar as telas no navegador. O programa é instalado no host, uma vez por máquina:
  `npm install -g @playwright/cli@0.1.27`. Precisa do Node 20 ou mais novo e do Google Chrome no
  host. Sem o programa, a IA avisa que não conferiu a tela no navegador
- **Web Design Guidelines** (opcional): `npx skills add vercel-labs/agent-skills --skill
  web-design-guidelines`, para revisar a acessibilidade e a usabilidade das telas. Precisa do
  Node 22.20 ou mais novo no host (o container não tem Node), por causa do `npx skills`. As
  regras são genéricas, pensadas para React e para texto em inglês: as exceções deste projeto
  estão em "UI", no `AGENTS.md`
- **Modern Web Guidance** (opcional), mantida pelas equipes do Chrome, do Edge, do Firefox e do
  MDN: `/plugin marketplace add GoogleChrome/modern-web-guidance` e
  `/plugin install modern-web-guidance@googlechrome`. Precisa do Node 22 ou mais novo no host
  (o container não tem Node), porque a skill roda `npx -y modern-web-guidance@latest` a cada
  busca: os guias vêm sempre na última versão, sem versão fixa (testada na `1.0.4`). Ela envia
  telemetria anônima (as buscas, não os prompts); para desligar, grave
  `{"telemetry": false}` em `~/.mwgrc` ou exporte `DISABLE_TELEMETRY=1`
- **Auditoria de segurança da Cloudflare** (opcional), instalada para o seu usuário, não no
  projeto. Precisa do Node 18 ou mais novo e do git no host:
  `git clone https://github.com/cloudflare/security-audit-skill.git ~/src/security-audit-skill`,
  `git -C ~/src/security-audit-skill checkout b76cf16` (o commit testado) e
  `cp -rL ~/src/security-audit-skill/skills/security-audit ~/.claude/skills/security-audit`.
  Copie em vez de criar um link: a skill não pode mudar no meio de uma auditoria. Para
  atualizar, apague `~/.claude/skills/security-audit`, faça o `git pull` e copie de novo
- **Skills para quando o projeto pedir** (opcionais, ainda não testadas com este fluxo): instale
  quando a [sugestão](#sugestão-de-skills-opcionais) aparecer
  - LGPD Skills: `/plugin marketplace add goul4rt/lgpd-skills` e
    `/plugin install lgpd-skills@lgpd-skills`
  - Graphify (precisa do `uv` ou do `pipx` no host): `uv tool install graphifyy`, com dois "y"
    (os outros `graphify*` não são oficiais), e `graphify install`, que instala a skill para o seu
    usuário e a registra no `~/.claude/CLAUDE.md`
  - Context Mode (precisa do Node 24.15 ou mais novo no host):
    `/plugin marketplace add mksglu/context-mode` e
    `/plugin install context-mode@context-mode`. Ele instala hooks que mudam como o agente lê
    arquivos grandes

A tabela lista as skills da sequência principal (os passos 1 a 10) e as de apoio, usadas quando
uma situação pede. O cenário de cada skill de apoio, e como ela volta para os passos, está em
[Skills de apoio](#skills-de-apoio).

| Skill | Origem | Para que serve | Quando é usada |
|---|---|---|---|
| `/grill-with-docs` | Matt Pocock | entrevista sobre a ideia; grava o vocabulário e as decisões | passo 2 |
| `/research` | Matt Pocock | lê fontes em segundo plano e devolve um arquivo com citações | passo 2, quando uma pergunta depende de documentação |
| `/to-questionnaire` | Matt Pocock | escreve as perguntas para quem tem a resposta | passo 2, quando ela está com outra pessoa |
| `/prototype` | Matt Pocock | protótipo descartável de uma regra ou de um modelo de estados, para experimentar antes de decidir | passo 2, quando uma regra não se decide só conversando; nunca para telas |
| `/to-spec` | Matt Pocock | escreve a spec com as user stories | passo 3 |
| `/screens` | projeto | critérios de aceite, telas em `docs/ui/screens.md` e fluxos | passo 4 |
| `/prototype-screen` | projeto | protótipo de uma tela com dados falsos, um estado por critério | passo 5 |
| `/to-tickets` | Matt Pocock | fatia a spec em tracer bullets, com os bloqueios | passo 6 |
| `/implement` e `/implement-spec` | Matt Pocock | implementam um ticket, ou a spec com subagentes | passo 7 |
| `/tdd` | Matt Pocock | um teste, o mínimo de código, o próximo teste | dentro do passo 7, ou avulso |
| `/code-review` | Matt Pocock | aponta o que foge das convenções do projeto e da spec, e os code smells (nomes obscuros, duplicação, abstração sem uso) | fim do passo 7; o `/implement` corrige o que ele aponta |
| `/test-screens` | projeto | testa as telas juntas no navegador, atrás de bugs e de inconsistências entre elas | passo 8 |
| `/security-review` | Claude Code | revisão de segurança do diff | passo 9 |
| `/pr` | Matt Pocock | escreve o corpo do PR com as evidências e o risco | passo 9 |
| `/retro` | Matt Pocock | melhorias no ambiente do agente | passo 10 |
| `/next-step` | projeto | lê o estado do projeto e diz qual skill rodar | a qualquer momento, sobretudo ao retomar |
| `/diagnosing-bugs` | Matt Pocock | laço de diagnóstico para bugs difíceis e lentidão | quando surgir um bug assim |
| `/handoff` | Matt Pocock | resume a conversa num arquivo, para uma conversa nova continuar | quando a conversa fica longa antes de o passo terminar, sobretudo nos passos 2 a 4 |
| `/improve-codebase-architecture` | Matt Pocock | procura módulos rasos e fronteiras mal colocadas e propõe refatorações num relatório HTML | entre uma funcionalidade e outra, a cada algumas delas ou quando o `/retro` aponta código difícil de testar |
| `/wayfinder` | Matt Pocock | divide uma iniciativa grande em decisões, uma por ticket, até o caminho ficar claro | antes do passo 2, quando a ideia não cabe numa spec |
| `/wizard` | Matt Pocock | gera um script que guia você nos passos manuais (painéis de serviços, secrets, deploy) | fora dos passos, ao configurar a produção ou um serviço externo |
| `/ask-matt` | Matt Pocock | indica qual skill do Matt Pocock usar | na dúvida sobre uma skill do Matt; para o passo atual, prefira o `/next-step` |
| `playwright-cli` | Microsoft (no projeto) | usa as telas no navegador: larguras, temas, teclado, fluxo principal e erros do console | passos 5 e 7, sozinha, antes de você revisar; passo 8, pelo `/test-screens` |
| `/web-design-guidelines` | Vercel (opcional) | revisa a acessibilidade e a usabilidade | antes de marcar uma tela como `reviewed` |
| `security-audit` | Cloudflare (opcional) | auditoria de segurança do código inteiro, com subagentes, e das dependências que o código chama | antes do primeiro deploy e de releases; nunca no lugar do `/security-review` do passo 9 |
| `modern-web-guidance` | Google Chrome (opcional) | guias dos recursos nativos do navegador (`<dialog>`, popover, animações e rolagem em CSS), com a compatibilidade de cada um | passos 5 e 7, sozinha, quando uma tela precisa de um comportamento de interface |
| `lgpd-audit` | goul4rt (opcional) | diagnóstico de privacidade e LGPD do projeto | quando houver dados pessoais; cada lacuna vira um ticket |
| `/graphify` | Graphify Labs (opcional) | grafo do código Elixir, para achar quem chama quem (não lê HEEx) | quando achar código já estiver lento |
| `context-mode` | mksglu (opcional) | mantém saídas grandes de ferramentas fora da conversa | quando as conversas compactam por causa delas |

O plugin instala outras skills do Matt que ficam fora do fluxo: `grilling`, `domain-modeling`,
`codebase-design` e `writing-for-agents` são chamadas pelas outras skills, sem você rodá-las;
`grill-me` é o `/grill-with-docs` sem gravar o glossário e os ADRs; `triage` organiza issues
abertas por outras pessoas; `teach` e `wait-what` não têm papel nos passos.

O `/prototype` do Matt também faz protótipos de tela, mas descartáveis e com variantes de
layout. Neste projeto, toda tela é prototipada com o `/prototype-screen` (passo 5), que guarda
um estado por critério de aceite e vira o componente da tela real; o `AGENTS.md` diz isso à IA.

O `CLAUDE.md` importa o `AGENTS.md`, lido no início de cada conversa. Ele junta as usage rules
do Phoenix (Elixir, Phoenix, Ecto, HEEx e LiveView, escritas pela equipe do Phoenix para a versão
instalada) às convenções do projeto: Docker, commits, testes, UI e segurança. Uma das convenções
manda a IA ler a documentação em `deps/` antes de usar uma API. Ela evita código de versões
antigas sem precisar de um MCP de documentação, e foi validada contra o Tidewave num teste A/B.

### Por onde começar

Há três entradas, conforme o que você já tem em mãos. A e B (ou C) podem andar em paralelo,
e se encontram antes do protótipo: nenhuma tela é prototipada nem construída antes de o design
system estar salvo e de a tela estar listada em `docs/ui/screens.md`.

- **A. Um design system**: escolha-o na página `/design-system` e clique em **Salvar**; um tema
  exportado do [gerador do daisyUI](https://daisyui.com/theme-generator/) pode ser importado
  nela (passo 1)
- **B. Uma ideia de funcionalidade**: `/grill-with-docs <a ideia>`, `/to-spec` e
  `/screens <spec>`, na mesma conversa (passos 2 a 4)
- **C. Uma spec pronta** (escrita fora deste fluxo, num arquivo ou numa issue): `/screens <spec>`
  numa conversa nova (passo 4). Sem `GLOSSARY.md`, a IA recomenda um `/grill-with-docs <spec>`
  antes, para fixar o vocabulário

```
 A. design system                 B. ideia                      C. spec pronta
 /design-system (página)          /grill-with-docs                    │
      │                           /to-spec                            │
      │ Salvar                        │                               │
      │                               └──────────► /screens ◄──────────┘
 design/DESIGN.md                                  telas `specified`
      │                                                 │
      └──────────────────────┬──────────────────────────┘
                             ▼
              /prototype-screen <tela>   (cada tela `required`, até `approved`)
                             ▼
              /to-tickets <spec>         (tracer bullets, começando pelo esqueleto)
                             ▼
              /implement <ticket>  ou  /implement-spec <spec>   (/tdd, /code-review)
                             ▼
              /test-screens <spec>       (bugs e inconsistências entre as telas)
                             ▼
              tela no navegador → `reviewed`
                             ▼
              /security-review → /pr → /retro → próxima ideia (B)
```

Em qualquer momento, `/next-step` lê o estado do projeto (o design system, as specs, o
`docs/ui/screens.md`, os tickets e o git), aponta o que estiver fora do fluxo e diz qual skill
rodar agora. Use-o ao retomar o projeto depois de uma pausa.

### Passos

| Passo | Sessão | Skill | Resultado |
|---|---|---|---|
| 1. Design system | uma vez | nenhuma: a página `/design-system` | `assets/css/theme.css`, `design/` e a seção “Interface” do `AGENTS.md` |
| 2. Domínio | uma só, nos passos 2 a 4 | `/grill-with-docs` | `GLOSSARY.md`, `docs/adr/` |
| 3. Spec | a mesma | `/to-spec` | spec com user stories |
| 4. Telas | a mesma (nova, na entrada C) | `/screens` | critérios de aceite na spec, `docs/ui/screens.md`, `docs/ui/flows/` |
| 5. Protótipo | uma por tela | `/prototype-screen` | protótipos aprovados em `/dev/prototypes` |
| 6. Tickets | nova | `/to-tickets` | tracer bullets, começando pelo esqueleto, com os seus bloqueios |
| 7. Implementação | uma por ticket | `/implement` ou `/implement-spec` | código, testes e revisão |
| 8. Teste das telas | nova, uma vez por spec | `/test-screens` | os bugs e as inconsistências, e as correções que você escolher |
| 9. Pull request | a mesma do passo 8 (ou do 7) | `/security-review` e `/pr` | o PR, e a CI verde |
| 10. Retrospectiva | a mesma do passo 9 | `/retro` | melhorias no ambiente do agente |

Os passos 2 a 4 rodam numa única conversa, sem `/clear` nem `/compact`: a entrevista, a spec e
as telas partem do mesmo raciocínio. Se essa conversa ficar longa demais antes do fim do passo
4, não a compacte: rode `/handoff` e continue numa conversa nova a partir do arquivo que ele
grava (veja [Skills de apoio](#skills-de-apoio)). A spec só está bem definida depois do passo 4, e só então
as telas são prototipadas. A partir dali, cada passo começa numa conversa nova (`/clear`),
porque tudo o que ele precisa já está salvo: a spec, o `GLOSSARY.md`, os ADRs, o
`docs/ui/screens.md` e os protótipos aprovados. Só o 9 e o 10 continuam a conversa anterior.

### 1. Design system

Uma vez, antes da primeira tela (pode ser feito enquanto os passos 2 a 4 andam). Este passo é
seu e não usa skill: o projeto começa com o tema padrão do Phoenix e as fontes Poppins (títulos)
e Figtree (texto), e você escolhe o resto na página `/design-system`. A IA não faz perguntas
sobre marca e não escolhe cores, fontes nem logo por você.

1. Suba os serviços e o servidor (`docker compose up -d` e `make app`) e abra
   [`localhost:__APP_HOST_PORT__/design-system`](http://localhost:__APP_HOST_PORT__/design-system)
2. Ajuste. Os exemplos mudam na hora, e o app continua como está. No alto ficam o tema, o
   desfazer e o **Salvar**; à esquerda, o menu das seções, uma de cada vez:
   - **Tema** (menu no alto): o projeto começa com `light` e `dark`. Crie, renomeie, duplique ou
     remova temas, parta de um tema pronto do daisyUI ou importe um. No mesmo menu: qual tema é o
     padrão, qual é o do modo escuro e o esquema de cada um
   - **Cores**: cada cor pelo que faz, em OKLCH ou hex; o "Aa" muda a cor do texto sobre ela. Cada
     uso mostra o contraste e o nível do WCAG (**AAA**, **AA**, **Só grande** ou **Não passa**) e,
     abaixo de 4,5:1, um botão sugere a correção: nenhuma cor muda sem você pedir. A cor que não
     chega a 4,5:1 como texto fica proibida para esse uso em `design/DESIGN.md`. **Sortear cores**
     troca as cores e o raio. Com um logo enviado, **Cores a partir do logo** oferece opções para
     as cores de marca (principal, secundária, destaque e neutra) e para o texto sobre os botões;
     as cores de estado não mudam
   - **Tipografia**: a fonte de cada uso (texto, títulos, código e outros que você criar), do
     sistema, do Google Fonts (baixada e servida pelo projeto) ou enviada em WOFF2 ou TTF; o tamanho
     base (o `1rem` do app, então componentes e espaços crescem junto), o destaque dos títulos e os
     espaços entre linhas e letras. Envie só fontes com licença para web. Os componentes pedem os
     pesos 600 e 700: quando a família não os tem, a página avisa
   - **Forma e espaço**: o raio de caixas, campos e seletores, a borda, o relevo e os tamanhos,
     para todos os temas de uma vez ou só para o selecionado
   - **Logo** (opcional): SVG, PNG, JPG ou WebP, gravado exatamente como foi enviado. Sem logo,
     o app mostra o logo do Phoenix
   - **Ícones** e **Componentes**: o que existe, com o código e as regras de cada um, para copiar
     para a IA

   **Ctrl+S** salva, **Ctrl+Z** desfaz e **Ctrl+Shift+Z** refaz (⌘ no macOS). O endereço guarda a
   seção, a tela de exemplo e a largura: recarregar ou abrir o link volta ao mesmo lugar, mas sem
   as mudanças não salvas
3. Confira em **Telas e estados** as telas de exemplo, em 320, 768 e 1280 px e com o claro e o
   escuro lado a lado. Acima da prévia ficam as variações de cada uma (busca sem resultado,
   etapa com erro, exclusão ampla...)
4. Clique em **Salvar**. A página valida os valores, lista os arquivos que vão mudar e, com
   contraste abaixo do mínimo, pede confirmação. Se o CSS não compilar, a versão anterior volta
5. Confira com `git status` e `git diff` e faça o commit

Não há rascunho: o que foi salvo é o que o app usa, e o que não foi salvo se perde ao sair da
página. O **Salvar** grava:

| Arquivo | O que é |
|---|---|
| `design/tokens.json` | a fonte da verdade (formato Design Tokens); a página reabre a partir dele |
| `assets/css/theme.css` | gerado: temas do daisyUI, fontes e tipografia; o `app.css` o importa |
| `priv/static/fonts/` e `priv/static/images/` | as fontes em uso e o logo |
| `design/DESIGN.md`, `design/componentes/`, `design/padroes/` | as regras e o índice, um arquivo por componente, um por padrão de tela e um por variação |
| `design/DECISOES.md` | as escolhas, os padrões assumidos e os alertas de contraste aceitos |
| `AGENTS.md` | a seção “Interface”, que manda a IA ler `design/` antes de criar uma tela e diz qual padrão seguir em cada caso |

Não edite à mão os arquivos gerados: ajuste na página e salve de novo. Para os seus textos,
`design/DECISOES.md` preserva o que estiver fora do trecho marcado, e um arquivo novo em
`design/componentes/` ou `design/padroes/` é mantido e entra no índice.

### 2. Domínio

Defina o vocabulário e as decisões da funcionalidade antes de escrever os requisitos:
`/grill-with-docs <a ideia da funcionalidade>`. A IA te entrevista em rodadas; cada pergunta
vem com uma resposta recomendada (responda "sim" para aceitá-la, ou corrija). Os termos vão
para o `GLOSSARY.md` e as decisões para `docs/adr/`.

Quando uma pergunta depende de leitura (a documentação de uma biblioteca, uma API externa),
peça um `/research <a pergunta>`: um agente lê as fontes em segundo plano e deixa um arquivo
com as citações, que volta para a entrevista. Quando a resposta está com outra pessoa (um
cliente, alguém do negócio), `/to-questionnaire` escreve as perguntas para ela.

Quando uma regra só se decide experimentando (por quais etapas um pedido passa, quem pode
mudar cada uma, o que acontece num cancelamento no meio do caminho), peça um `/prototype` da
lógica numa conversa separada. A decisão volta para a entrevista e vira um ADR (veja
[Skills de apoio](#skills-de-apoio)).

### 3. Spec

`/to-spec`, na mesma conversa. Ele não te entrevista de novo: combina com você onde ficam os
testes (as seams) e escreve o problema, a solução, as user stories numeradas ("Como
<usuário>, quero <funcionalidade>, para <benefício>") e as decisões de implementação e de
testes, e publica tudo onde você escolheu no setup.

### 4. Telas

`/screens <spec>`, ainda na mesma conversa (ou numa conversa nova, para uma spec escrita fora
deste fluxo: a entrada C). A IA:

1. Completa os critérios de aceite Given/When/Then de cada story com interface (caminho
   principal, estado vazio e erros), perguntando o que a spec não diz, e os grava na spec
2. Propõe as telas (uma por rota), mostra quais stories cada uma cobre e recomenda
   `Prototype: required` ou `none` para cada, além do `Pattern` (o padrão de `design/padroes/`
   que a tela segue); você decide
3. Depois da sua confirmação, escreve as entradas em `docs/ui/screens.md` (status `specified`)
   e, quando há duas ou mais telas, o fluxo em `docs/ui/flows/` (lugares, ações e um diagrama)

Com isso a spec está bem definida. Rode `/clear` antes do próximo passo.

### 5. Protótipo

Só para as telas com `Prototype: required`, uma conversa por tela. `/prototype-screen <tela>`
(o nome ou a rota):

1. A IA constrói a tela com dados falsos em `/dev/prototypes`, seguindo o padrão do campo
   `Pattern` (quando nenhum serve, pergunta antes de inventar), com um estado por critério de
   aceite (preenchido, vazio, erro...), e muda o status dela para `prototyped`
2. Antes de te passar os links, ela confere cada estado no navegador com o `playwright-cli`
   e corrige o que encontrar
3. Abra os links que ela te passar (a lista fica em
   [`localhost:__APP_HOST_PORT__/dev/prototypes`](http://localhost:__APP_HOST_PORT__/dev/prototypes)):
   a barra de ferramentas embaixo troca os estados e o tema, e "Celular e computador" mostra a
   tela nos dois tamanhos. Peça ajustes até ficar certo. Se um ajuste mudar uma regra (um
   estado novo, outro texto de erro, outro dado na tela), a IA atualiza os critérios na spec e
   a entrada em `docs/ui/screens.md` antes da aprovação: o protótipo nunca decide uma regra
   sozinho
4. Mude o status para `approved` em `docs/ui/screens.md`. Então a IA move o markup para um
   function component em `lib/__APP___web/components/`, que o LiveView real vai renderizar com
   os dados reais; o protótipo continua como o catálogo dos estados da tela. Ela também sugere
   como os estados viram tickets (o principal é o esqueleto), ponto de partida do passo 6

Só as telas aprovadas são implementadas, e os tickets só são criados depois que todas as telas
`required` da spec estão aprovadas.

### 6. Tickets

Numa conversa nova, `/to-tickets <spec>`. A IA relê a spec, o `docs/ui/screens.md` e os
protótipos aprovados e propõe os tickets, cada um com os tickets que o bloqueiam; você ajusta
o tamanho e os bloqueios até aprovar, e ela os publica.

Cada ticket é um **tracer bullet**: um caminho estreito, mas completo, por todas as camadas
de que precisa (migration, schema, função do context, rota e LiveView com o componente
aprovado, e os testes de LiveView dos seus critérios), que entra com o `make app.precommit`
verde e já aparece no navegador. Nada de fatiar por camada (um ticket para os schemas, outro
para os LiveViews): assim nada funciona até o último ticket, e cada um depende do trabalho
dos outros.

- O primeiro ticket da spec é o **esqueleto**: o caminho principal da tela central, com a
  menor função do context que a alimenta. Ele bloqueia os outros tickets da tela
- Os outros tickets alargam o caminho, um grupo de critérios de aceite por vez. Os estados do
  protótipo vêm desses critérios, então eles são o roteiro natural:

| Ticket | Critérios | O que dá para ver |
|---|---|---|
| 1. Esqueleto | caminho principal (`filled`) | a lista real de pedidos em `/orders` |
| 2. Estado vazio | `empty` | "Você ainda não tem pedidos" |
| 3. Criar pedido | a ação e os erros de validação (`error`) | o formulário salvando e mostrando os erros |
| 4. Autorização | `not_allowed` | outro usuário não vê os pedidos |

Cada ticket aponta para a entrada da tela em `docs/ui/screens.md`, lista os critérios que
fecha e os estados do protótipo com que a tela real é comparada
(`/dev/prototypes/<rota>?state=<estado>`). Todo critério fica em exatamente um ticket.

### 7. Implementação e revisão

Duas formas, das quais você escolhe uma:

- **Um ticket por vez** (recomendado para acompanhar cada passo): `/implement <ticket>`, com
  `/clear` entre um ticket e outro, começando pelos que não têm bloqueio. A IA constrói o
  ticket com `/tdd` (um teste numa seam combinada, o mínimo de código que o faz passar, e o
  próximo teste; o primeiro ciclo é o tracer bullet do ticket), roda os testes e faz o commit.
  Então roda o `/code-review`, que aponta o que foge das convenções do projeto e da spec e os
  code smells, corrige o que ele encontrou e faz um segundo commit com as correções
- **A spec inteira**: `/implement-spec <spec>`. Subagentes trabalham em paralelo os tickets já
  desbloqueados, numa branch de integração, e um `/code-review` e um `/security-review` revisam
  tudo no fim

Em todos os casos, cada critério de aceite ganha um teste de LiveView e o `make app.precommit`
passa antes de cada commit. Um ticket está pronto quando os testes dos seus critérios passam e
a rota real fica igual aos estados do protótipo que ele lista: a IA compara as duas no
navegador com o `playwright-cli` e diz o que conferiu, mas a palavra final é sua. A tela vai
para `implemented` quando fecha o último ticket dela. Depois do último ticket da spec, siga para
o passo 8.

Para um bug difícil, use `/diagnosing-bugs`; para um comportamento avulso, sem spec, `/tdd`.

### 8. Teste das telas

Uma vez por spec com telas, depois do commit do último ticket e antes do PR, numa conversa nova
(`/clear`) e com o app no ar: `/test-screens <spec>`. Nos passos 5 e 7, quem constrói uma tela
confere só aquela tela; aqui a IA olha o conjunto, sem a conversa de quem construiu. Ela:

1. Lê os critérios de aceite, o `docs/ui/screens.md`, os fluxos, o `design/` e o `GLOSSARY.md`
2. Executa cada critério no navegador e tenta quebrar as telas: entradas inválidas e longas,
   duplo clique em salvar, voltar e recarregar, um registro que não existe ou é de outro usuário
3. Compara as telas entre si: títulos, posição e texto das ações, estados vazios e de erro,
   confirmações, formatos de data e dinheiro e os termos do glossário
4. Entrega a lista de problemas por gravidade, com os passos para reproduzir e a captura de
   tela, e diz o que não conseguiu testar. Ela não muda o código antes de você responder

Você escolhe o que corrigir. Cada correção de comportamento ganha um teste de LiveView quando dá
para reproduzir o bug ali, porque a checagem no navegador não roda na CI; o que ficar para
depois vira ticket. No fim, a IA grava `Tested: <commit>` na entrada de cada tela testada. Então
confira as telas no navegador e marque-as como `reviewed` (se quiser, depois de
`/web-design-guidelines lib/__APP___web/live lib/__APP___web/components`: o markup das telas
prototipadas fica em `components/`).

Fora da sequência, ela também testa uma tela só, quando você desconfia dela:
`/test-screens <rota>`.

### 9. Pull request

Peça o PR (ou faça o push direto, se trabalhar sem PRs), na conversa do passo 8. Num ticket que
não fecha a spec, ou numa mudança sem tela, na conversa do passo 7. Antes, quando a mudança toca código
(`lib/`, `config/` ou as migrations), a IA roda o `/security-review`, que procura no diff o que
as ferramentas automáticas não pegam (autorização errada, query sem o escopo do usuário,
upload sem validação, dados sensíveis em log), e corrige o que ele encontrar. Então ela usa a
skill `/pr` sozinha: o corpo mostra a mudança no menor formato visual possível, as evidências
de que ela funciona e o risco do merge. A CI roda as mesmas verificações do
`make app.precommit` e procura segredos commitados (gitleaks).

### 10. Retrospectiva

`/retro`, na conversa do PR, antes do `/clear`. Como o passo 8 começa numa conversa nova, se algo
travou a implementação do último ticket, rode-o também antes desse `/clear`. A IA aponta o que travou o agente e
propõe melhorias no ambiente, não no código: verificações automáticas (Credo, hooks, CI) para os
erros mecânicos, regras no `AGENTS.md` para os de julgamento. Aplique as que fizerem sentido e
comece a próxima funcionalidade pelo passo 2.

O `/retro` melhora o ambiente; o código, ele não toca. Quando ele apontar código difícil de
mudar ou de testar, ou a cada algumas funcionalidades, rode o `/improve-codebase-architecture`
antes da próxima (veja [Skills de apoio](#skills-de-apoio)).

### Skills de apoio

Estas skills não são passos: resolvem situações que aparecem no meio do caminho e devolvem
você ao passo em que estava.

**`/next-step`: onde estou?**
- *Cenário*: você voltou ao projeto depois de uma pausa, ou não sabe em que passo está uma
  spec
- *No fluxo*: a qualquer momento. Ele lê o design system, o glossário, as specs, as telas, os
  tickets e o git, aponta o que estiver fora do fluxo e diz qual skill rodar agora. Não muda
  nenhum arquivo

**`/ask-matt`: qual skill do Matt serve?**
- *Cenário*: uma situação que os passos não cobrem e você quer saber se alguma skill do Matt
  ajuda
- *No fluxo*: na dúvida. Ele conhece só as skills do Matt, não os passos deste projeto; para
  saber o próximo passo, use o `/next-step`. Se ele sugerir o `/prototype` para uma tela, use o
  `/prototype-screen`

**`/handoff`: a conversa ficou longa**
- *Cenário*: o passo ainda não terminou e a conversa já está longa. Acontece mais nos passos
  2 a 4, que rodam numa conversa só, ou num ticket que exigiu muita investigação
- *No fluxo*: rode `/handoff <o que falta fazer>`. Ele grava um resumo no diretório temporário
  (`/tmp`), apontando para a spec, os ADRs e os commits em vez de copiá-los, e sugere as skills
  da próxima conversa. Rode `/clear`, peça para a IA ler o arquivo e continue o passo de onde
  parou. Prefira-o ao `/compact`, que resume sem você ver o que ficou

**`/prototype`: uma regra que só se decide experimentando**
- *Cenário*: no passo 2, uma regra de negócio ou um modelo de estados parece certo no papel,
  mas você não tem certeza de que ele cobre os casos reais (as etapas de um pedido, quem pode
  mudar cada uma, um cancelamento no meio do caminho)
- *No fluxo*: rode `/handoff` na conversa do passo 2 e, numa conversa nova,
  `/prototype <a pergunta>`. A IA escreve um arquivo HTML com a regra isolada e botões para cada
  ação, que mostra o estado a cada clique; dá para mandá-lo a alguém do negócio. Você
  experimenta até decidir, o protótipo fica numa branch `prototype/<nome>`, fora da `main`, e
  outro `/handoff` leva a decisão de volta à conversa do passo 2, onde ela vira um ADR e entra
  na spec. Só para lógica: telas são prototipadas com o `/prototype-screen` (passo 5)

**`/diagnosing-bugs`: um bug difícil**
- *Cenário*: um bug que você não consegue explicar nem reproduzir de primeira, ou uma
  lentidão (uma query N+1, um LiveView que trava)
- *No fluxo*: a qualquer momento, numa conversa própria. Antes de qualquer hipótese, ele monta
  um comando que reproduz o bug (um teste que falha, um `curl`), testa uma hipótese por vez e
  termina com a correção e um teste de regressão. Depois, rode o `/retro` para perguntar o que
  teria evitado o bug

**`/tdd` avulso: uma mudança pequena sem spec**
- *Cenário*: um ajuste numa regra ou um bug simples, pequeno demais para passar pelos passos
  2 a 6
- *No fluxo*: fora dos tickets. O ciclo é o mesmo do passo 7 (combinar a seam, um teste, o
  mínimo de código), e a mudança segue pelo passo 9

**`/improve-codebase-architecture`: o código ficou difícil de mudar**
- *Cenário*: mexer num context exige tocar em muitos arquivos, os testes não conseguem chegar
  ao comportamento pela interface pública, ou o `/retro` apontou isso
- *No fluxo*: entre uma funcionalidade e outra, numa conversa nova, nunca no meio de um
  ticket. Ele olha primeiro o que mais mudou no `git log`, abre um relatório HTML com as
  oportunidades (antes e depois, e a força de cada recomendação) e te entrevista sobre a que
  você escolher, gravando os termos no `GLOSSARY.md`. A refatoração decidida vira uma spec
  (`/to-spec`) e segue pelos passos 6 a 10, sem telas (e sem o 8)

**`/wayfinder`: uma ideia grande demais para uma spec**
- *Cenário*: uma iniciativa com muitas decisões em aberto, que não cabe numa conversa (um
  módulo novo inteiro, uma migração de dados, a troca de um serviço externo)
- *No fluxo*: antes do passo 2. Ele cria um mapa (uma issue, ou um arquivo no tracker local)
  com uma decisão por ticket, resolvidas uma por conversa. Quando o caminho fica claro, cada
  parte entra no fluxo como uma ideia (entrada B) ou uma spec pronta (entrada C)

**`/wizard`: passos manuais que só você pode fazer**
- *Cenário*: configurar um serviço externo (pagamento, e-mail), os secrets da produção
  (`SECRET_KEY_BASE`, `DATABASE_URL`) ou os secrets da CI no GitHub
- *No fluxo*: fora dos passos, quando uma funcionalidade depende de um serviço externo ou na
  hora de pôr a imagem de produção no ar. A IA lê o `.env`, o `docker-compose.yaml` e a CI,
  combina com você as etapas e gera um script bash que abre cada página, diz o que copiar, pede
  cada valor (os secrets sem mostrá-los) e o grava no `.env` ou com `gh secret set`. O script é
  descartado no fim, ou fica em `scripts/` se for para repetir

**`playwright-cli`: a tela usada como um usuário a usaria**
- *Cenário*: uma tela ou um protótipo foi construído ou alterado. Os testes de LiveView
  conferem o HTML e os eventos, mas não veem o layout nem executam o JavaScript dos hooks
- *No fluxo*: nos passos 5 e 7, sem você chamar, com o app no ar. A IA percorre os estados em
  320 px e no desktop, nos temas claro e escuro, navega pelo teclado, faz o fluxo principal com
  um erro de propósito e olha o console. Ela corrige o que encontrar e diz o que conferiu. No
  passo 8, o `/test-screens` a usa para testar o conjunto das telas. Você também pode pedir a
  qualquer momento ("teste a usabilidade da tela de pedidos"). Não substitui os testes nem a sua
  revisão

**`modern-web-guidance`: um comportamento que o navegador já resolve** (opcional)
- *Cenário*: uma tela precisa de um modal, um menu ou um tooltip que abre por cima do
  conteúdo, uma animação de entrada e saída ou uma rolagem com âncoras, e o caminho óbvio seria
  um hook de JS escrito à mão
- *No fluxo*: nos passos 5 e 7, sem você chamar. Antes de escrever o JS ou o CSS de um
  comportamento, a IA busca o guia do recurso nativo (`<dialog>`, o atributo `popover`,
  transições em CSS) e o aplica dentro das convenções do `AGENTS.md`: só cores do tema e nada
  de `onclick=`, que a CSP bloqueia. Quando o recurso ainda não existe em todos os navegadores,
  o guia diz qual é e traz a alternativa. Menos JS nos hooks é menos código para testar; o
  passo continua de onde estava

**`security-audit`: o app vai para produção** (opcional)
- *Cenário*: antes do primeiro deploy, antes de uma release ou depois de uma funcionalidade
  grande (autenticação, pagamentos, permissões). O `/security-review` do passo 9 lê só o diff;
  esta auditoria lê o código inteiro e acha o que só aparece comparando as partes, como a rota
  que esqueceu a verificação que as rotas vizinhas fazem
- *No fluxo*: fora dos passos, numa conversa própria e com o trabalho commitado. Peça
  "faça uma auditoria de segurança completa do código, no esforço medium". Antes de começar,
  ela mostra o plano, o número de agentes, o tempo e o custo, e pede licença para consultar a
  base de vulnerabilidades (OSV) com os nomes e as versões das dependências. Os autores mediram
  de US$ 17 a 51 e de 1 a 2,5 horas num repositório médio, e de 20 a 40 minutos num pequeno. O
  relatório fica fora do repositório (`~/security-audit-skill/<projeto>/`) e deve continuar
  privado, porque lista falhas ainda não corrigidas. Cada achado confirmado vira um ticket com
  o `/to-tickets` e segue pelos passos 7 a 10. Uma rodada acha cerca de metade do que rodadas
  repetidas acham juntas: para código crítico, rode duas vezes. No PR, continue com o
  `/security-review`

### Sugestão de skills opcionais

Nem toda skill vale a pena desde o primeiro dia. O `scripts/skill-signals.sh` confere se o
projeto chegou ao cenário de cada uma, e a IA sugere no máximo uma de cada vez, com a evidência.
Ele só mede: não instala nada, e não sugere o que já está instalado.

| Skill | O que o script mede | O que a IA confere antes de sugerir |
|---|---|---|
| `modern-web-guidance` | há telas a construir ou revisar | nada além disso |
| `web-design-guidelines` | há tela `implemented` | nada além disso |
| `security-audit` | todas as telas estão `reviewed` | se o app vai para produção ou para uma release |
| LGPD Skills | colunas como `email`, `cpf` ou `phone` nas migrations | se os dados são de pessoas reais |
| Graphify | `lib/` passa de 600 KB (cerca de 150 mil tokens) | se achar código já está lento; antes, tenta o `mix xref graph` e o `/improve-codebase-architecture` |
| Context Mode | 3 compactações de conversa em 14 dias | se a causa foi saída grande de ferramentas; se não foi, `/handoff` e tickets menores |

- **Quando aparece**: no começo de uma conversa, por um hook do `.claude/settings.json`, no
  máximo uma vez por semana, e no `/next-step`. Para ver todas as sugestões, rode
  `./scripts/skill-signals.sh` no host
- **Recusar**: diga "não" ou "agora não" à IA, ou acrescente uma linha ao
  `.claude/skill-suggestions` (commitado, vale para o time): `graphify never`, ou
  `graphify 2027-03-01` para silenciar até a data
- **Ajustar os limites**: os números são um ponto de partida, não uma regra do mercado. Eles
  ficam no começo do script
- **Hooks**: eles rodam o script também para quem clonar o repositório. Para desligar, remova a
  seção `hooks` do `.claude/settings.json`

## Trazer melhorias do template

Este projeto foi gerado pelo [phx_dev_env](https://github.com/VitorGuimaraes/phx_dev_env). O
`.phx_dev_env` registra o commit do template de onde ele saiu (`template_commit`; `-dirty` quando
o template tinha mudanças não commitadas), as opções do `run.sh` e as versões usadas.

Para ver o que mudou no template desde então, num clone dele:

```bash
git log --oneline <template_commit>..main
git diff <template_commit>..main -- templates/ run.sh .claude/skills/
```

Aplique à mão o que fizer sentido: o `templates/AGENTS.conventions.md` corresponde ao começo do
`AGENTS.md`, o `templates/skills/` ao `.claude/skills/` (a `playwright-cli`
vem do `.claude/skills/` do template), o `templates/claude-settings.json` ao
`.claude/settings.json`, o `templates/skill-signals.sh` ao `scripts/skill-signals.sh` e o
`templates/ci.yml` ao `.github/workflows/ci.yml`. Não há sincronização automática, porque o
projeto diverge do template desde o primeiro dia.

## Saiba mais

- Site oficial do Phoenix: https://www.phoenixframework.org/
- Guias: https://phoenix.hexdocs.pm/overview.html
- Documentação: https://phoenix.hexdocs.pm
- Fórum: https://elixirforum.com/c/phoenix-forum
- Deploy: https://phoenix.hexdocs.pm/deployment.html
