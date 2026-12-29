![Elixir](https://img.shields.io/badge/elixir-%234B275F.svg?style=for-the-badge&logo=elixir&logoColor=white)
![Phoenix](https://img.shields.io/badge/Phoenix%20Framework-FD4F00?style=for-the-badge&logo=phoenixframework&logoColor=fff)
![Postgres](https://img.shields.io/badge/PostgreSQL-316192?style=for-the-badge&logo=postgresql&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-2CA5E0?style=for-the-badge&logo=docker&logoColor=white)
![Tailwind CSS](https://img.shields.io/badge/Tailwind_CSS-38B2AC?style=for-the-badge&logo=tailwind-css&logoColor=white)
![daisyUI](https://img.shields.io/badge/daisyUI-5A0EF8?style=for-the-badge&logo=daisyui&logoColor=white)

# Phoenix Development Environment

Configure o seu ambiente sem instalar Elixir e Phoenix localmente.
Assim, você não precisa baixar, instalar e configurar dependências, nem criar e construir uma imagem Docker à mão para começar um projeto novo.

## Tecnologias

O template usa:

- **Docker e Docker Compose:** criam o projeto e rodam tudo em containers, sem Elixir no host
- **Shell script:** o `run.sh` gera o projeto, o `docker.sh` instala o Docker no Ubuntu e o `e2e.sh` testa o template de ponta a ponta
- **CLI `gh`** (opcional): cria o repositório no GitHub (passo 5)
- **[Archify](https://github.com/tt-a1i/archify):** gerou os diagramas do fluxo de desenvolvimento e do exemplo de uso (passo 6)

O projeto gerado usa Elixir, Phoenix e LiveView, PostgreSQL (opcional, com Ecto), Tailwind CSS e daisyUI, e GitHub Actions. A lista completa de bibliotecas e ferramentas de segurança, com para que serve cada uma e quando é usada, está em "Stack e ferramentas" no [`templates/README.development.md`](templates/README.development.md); as skills estão em "Construção da aplicação", no mesmo arquivo.

O guia em uma página só, com os diagramas, está em [`docs/guia.html`](docs/guia.html) (abra o arquivo no navegador).

## Primeiros passos

O template funciona em Linux e no WSL2 (Windows). O macOS não é suportado: o `run.sh` usa o GNU sed e o `ss`.

Para criar o projeto:

- Tenha o `git`
- Instale o [`docker`](https://docs.docker.com/engine/install/) e o [`docker compose`](https://docs.docker.com/compose/install/)
- Opcionalmente, instale o `make`, para rodar os comandos do makefile do projeto pelo host (`sudo apt install make` no Ubuntu)

> No Ubuntu, o `run.sh` instala o Docker automaticamente se ele não estiver instalado (veja o [`docker.sh`](https://github.com/VitorGuimaraes/phx_dev_env/blob/main/docker.sh)).  
> Em outras distribuições Linux e no WSL2, instale o Docker manualmente antes de rodá-lo.

Opcionalmente, o CLI [`gh`](https://cli.github.com/), para criar o repositório no GitHub (passo 5). Para construir a aplicação (passo 6), o [Claude Code](https://claude.com/claude-code). As demais ferramentas para construir a aplicação estão no README do projeto.

## Como usar

### 1. Clone o repositório

No terminal, use o `git` para clonar o repositório.
> git clone <https://github.com/VitorGuimaraes/phx_dev_env.git>  
> cd phx_dev_env

### 2. Configure as variáveis do projeto no `.env`

No `.env` ficam as variáveis do Postgres e algumas variáveis usadas no [`docker-compose.yaml`](https://github.com/VitorGuimaraes/phx_dev_env/blob/main/docker-compose.yaml).
Os valores padrão funcionam como estão: o `run.sh` define sozinho os nomes, as portas e os ids de usuário.
O usuário e a senha do Postgres aceitam só letras, números, `_`, `.` e `-`.

### 3. Rode o script

> ./run.sh

Ele pergunta o nome do projeto e se você quer usar Ecto, UUID (`--binary-id`) e autenticação (`mix phx.gen.auth`).
As respostas também podem ser passadas como opções (`./run.sh --help`), por exemplo:

> ./run.sh --name my_app --ecto --uuid --auth

O padrão é com Ecto e UUID e sem autenticação (`--no-ecto`, `--no-uuid` e `--auth` mudam isso). A autenticação exige Ecto.

Depois, ele:

- cria o projeto Phoenix pelo container, com os arquivos no seu usuário;
- configura o `config/dev.exs` e o `config/test.exs` para usar o banco do `.env` (sem Ecto, o serviço e as variáveis do banco são removidos);
- opcionalmente, gera a autenticação com páginas em LiveView (`mix phx.gen.auth Accounts User users --live`), com o menu da conta e os e-mails da conta em português e as telas de entrar, criar conta, confirmar a conta e configurações em português e no padrão das telas modelo;
- renomeia a pasta atual com o nome do projeto;
- move o `dev.sh` para `scripts/`;
- cria o `.env.example` e adiciona o `.env` ao `.gitignore`;
- adiciona as convenções do projeto ao `AGENTS.md` (Docker, commits, testes, UI e idioma) e cria o `CLAUDE.md`, que o importa;
- adiciona um hook `commit-msg` que valida mensagens no formato `<gitmoji> <type>(<scope>): <description>`;
- define `pt_BR` como locale padrão e deixa em português, pelo Gettext, os erros de validação do Ecto, os textos do layout e dos componentes, os textos fixos das telas do `mix phx.gen.live` e do `mix phx.gen.html` (os nomes dados ao gerador ficam como foram escritos) e as páginas de erro (em desenvolvimento, o Phoenix segue mostrando a tela de depuração);
- com Ecto, traz o tipo `Money` para valores em reais: o campo aceita "12,50" e a tela mostra "R$ 12,50";
- troca a página inicial do `phx.new` por uma simples em português, com o nome do projeto;
- troca os Heroicons pelos ícones do [`Lucide`](https://lucide.dev/icons), inclusive nos geradores `mix phx.gen.*` (veja `templates/icons/`);
- adiciona [`credo`](https://github.com/rrrene/credo), [`sobelow`](https://github.com/nccgroup/sobelow), [`mix_audit`](https://github.com/mirego/mix_audit) e [`mix_test_watch`](https://github.com/lpil/mix-test.watch) como dependências de dev/test, com o Credo, o Sobelow, o `mix deps.audit` e o `mix hex.audit` no `mix precommit`;
- faz o `mix precommit` reprovar uma tela com botão, campo, tabela ou formulário em HTML, classe de componente escrita à mão, cor fora do tema ou `data-confirm`, também nos protótipos (`templates/interface_rules_test.exs`), e o `mix phx.gen.live` e o `mix phx.gen.html` confirmarem a exclusão em um modal, no lugar do `data-confirm` do navegador;
- faz as listas do `mix phx.gen.live` e do `mix phx.gen.html` mostrarem um estado vazio enquanto não há registros;
- define uma Content-Security-Policy com um nonce por requisição (`templates/csp/`), para que scripts inline só rodem com o nonce;
- adiciona uma CI no GitHub Actions (`.github/workflows/ci.yml`) com as verificações do `mix precommit`, a busca de segredos commitados ([gitleaks](https://github.com/gitleaks/gitleaks)) e de vulnerabilidades na imagem de produção ([Trivy](https://trivy.dev)), e o Dependabot (`.github/dependabot.yml`); os detalhes estão em "Verificações" no README do projeto;
- gera uma imagem de release para produção (`Dockerfile`, `mix phx.gen.release --docker`); a imagem de desenvolvimento (`Dockerfile.dev`) e a CI usam a mesma imagem do builder de produção (`hexpm/elixir`, Debian), com as mesmas versões de Elixir e OTP;
- dá aos containers, à imagem e à rede o nome do projeto e escolhe portas livres no host, para que vários projetos rodem ao mesmo tempo (as portas ficam registradas em `~/.config/phx_dev_env/projects`, então um projeto parado mantém as suas portas);
- instala as fontes Poppins (títulos) e Figtree (interface e textos), servidas pelo próprio projeto (veja `templates/fonts/`);
- adiciona o `docs/ui/screens.md` (inventário de telas) e grava o `assets/css/theme.css`, importado pelo `app.css`, com as fontes e os temas `light` e `dark` (os do Phoenix com a luminosidade ajustada para 4,5:1 de contraste, em `templates/themes.css`), no lugar dos temas do `app.css`;
- prepara os protótipos de telas em `/dev/prototypes` (LiveViews com dados falsos em `dev/`, compiladas só em dev e test, fora da release; veja `templates/prototypes/`);
- prepara o gerador do design system em `/design-system` (LiveView em `dev/`; veja `templates/design_system/`), com uma seção por assunto no menu lateral: vários temas, cores em OKLCH ou hex com o nível do WCAG, raio, tamanhos, borda e efeitos, fontes (sistema, Google Fonts, WOFF2 ou TTF), tipografia, logo (com opções de cores tiradas dele, incluindo o texto sobre os botões), ícones, cada componente com o código para a IA e as telas de exemplo (lista, detalhe, formulário, modal, etapas, sucesso e outras, com as variações de cada uma), com prévia em iframe em 320, 768 e 1280 px. O **Salvar** grava o `theme.css`, o `design/tokens.json` e os arquivos que a IA lê (`design/` e a seção “Interface” do `AGENTS.md`, com o mapa de qual tela de exemplo seguir em cada caso);
- cria um componente de função para cada componente do daisyUI (`templates/components/`), os mesmos que a prévia usa;
- adiciona as skills `/screens`, `/prototype-screen`, `/test-screens` e `/next-step` para o Claude Code (`.claude/skills/`), que transformam as user stories de uma spec em telas e as telas em protótipos, testam as telas prontas e dizem qual é o próximo passo;
- inclui a skill `playwright-cli` (Microsoft), com a qual a IA testa a usabilidade e a interface das telas no navegador; o programa é instalado no host (`npm install -g @playwright/cli@0.1.27`);
- habilita as [skills do Matt Pocock](https://github.com/mattpocock/skills) no `.claude/settings.json` do projeto: na primeira vez que o Claude Code é aberto na pasta, ele oferece instalar o plugin, e quem clonar o repositório recebe as mesmas skills;
- adiciona o `scripts/skill-signals.sh`, que sugere skills opcionais quando o projeto chega ao cenário de cada uma (dados pessoais, código grande, conversas compactadas, telas prontas), por um hook de início de sessão do Claude Code e pelo `/next-step`;
- grava em `.phx_dev_env` de qual commit do template o projeto saiu, com as versões usadas;
- substitui o `README.md` do projeto por um em português, com as instruções de desenvolvimento e os passos de construção da aplicação;
- mantém no projeto a pasta `docs/`, com o guia de uso (`docs/guia.html`), os diagramas e o exemplo de uso;
- inicia um novo repositório git.

Se o Docker for instalado pelo script, saia da sessão e entre de novo (para aplicar o grupo `docker`) e rode o `./run.sh` outra vez.  
Veja o [`run.sh`](https://github.com/VitorGuimaraes/phx_dev_env/blob/main/run.sh) para mais detalhes.  

Se o script falhar no meio, restaure a pasta e rode-o de novo (os containers, a rede e os volumes dele já são removidos na saída). Isto descarta as mudanças no `.env` e apaga os arquivos não versionados (o segundo comando só os lista):

```bash
git checkout -- .
git clean -ndx
git clean -fdx
```

### 4. Comece a desenvolver

Vá para a pasta do projeto e siga o `README.md` dele: "Desenvolvimento" mostra como subir os serviços e o servidor, e as seções seguintes trazem os comandos do makefile e do Docker e a conexão com o banco.
> cd ../<project_name>  
> make up  
> make app.setup  
> make app

Sem o `make` no host, rode `./scripts/dev.sh` e, dentro do container, `mix setup` e `make app`.

Acesse `http://localhost:<APP_HOST_PORT>` (mostrado no fim do `run.sh` e definido no `.env`, padrão `4000`) e confira a página do Phoenix.

Com `--auth`, crie a sua conta em `/users/register`; o e-mail com o link de acesso aparece em `/dev/mailbox`.

Quem clonar um projeto já criado roda `cp .env.example .env` e `git config core.hooksPath .githooks`, e ajusta `HOST_UID` e `HOST_GID` no `.env` se o `id -u` ou o `id -g` for diferente do de quem criou o projeto.

### 5. Publique no GitHub

O `run.sh` inicia o repositório git sem commits. Faça o primeiro commit e o push, para que a CI rode a cada push:

> git add .  
> git commit -m "🔧 chore: create the project"

Com o CLI `gh` (logado com `gh auth login`):
> gh repo create <project_name> --private --source . --push

Ou crie um repositório vazio no GitHub (sem README, licença ou `.gitignore`) e faça o push para ele:
> git remote add origin git@github.com:<user>/<project_name>.git  
> git push -u origin HEAD

A primeira execução da CI leva alguns minutos (as seguintes usam o cache); acompanhe na aba Actions do repositório.

Para receber na hora os PRs de correção de segurança do Dependabot (sem esperar a atualização semanal), ative "Dependabot alerts" e "Dependabot security updates" em Settings → Advanced Security do repositório.

### 6. Construa a aplicação

A aplicação é construída com o [Claude Code](https://claude.com/claude-code), aberto na pasta do projeto, e as [skills do Matt Pocock](https://github.com/mattpocock/skills): do design system e da spec aos protótipos, tickets, implementação guiada por testes, teste das telas e PR. O passo a passo, as ferramentas e por onde começar estão em "Construção da aplicação" no `README.md` do projeto (gerado a partir do [`templates/README.development.md`](templates/README.development.md)).

Depois do último ticket de uma spec vem o teste das telas (passo 8): numa conversa nova, o `/test-screens` executa os critérios de aceite no navegador, tenta quebrar as telas e as compara entre si, atrás de bugs e de inconsistências. Ele relata antes de mexer no código, e as correções que você escolher entram no PR.

Além dos passos, há skills de apoio para as situações que aparecem no meio do caminho. Cada uma tem o seu cenário e a forma como volta ao fluxo explicados em "Skills de apoio", no mesmo arquivo:

| Skill | Cenário | Como entra no fluxo |
|---|---|---|
| `/next-step` | você voltou ao projeto e não sabe em que passo está | lê o estado do projeto e diz qual skill rodar agora |
| `/ask-matt` | uma situação que os passos não cobrem, e você quer saber se alguma skill do Matt ajuda | indica a skill do Matt; para o próximo passo, use o `/next-step`, e para telas, o `/prototype-screen` em vez do `/prototype` |
| `/handoff` | a conversa ficou longa antes de o passo terminar (sobretudo nos passos 2 a 4, que rodam numa conversa só) | grava um resumo para uma conversa nova continuar o mesmo passo |
| `/prototype` | uma regra de negócio só se decide experimentando | protótipo descartável da lógica, numa conversa à parte; a decisão volta ao passo 2 como ADR. Telas, só com o `/prototype-screen` |
| `/diagnosing-bugs` | um bug difícil ou uma lentidão | reproduz, testa hipóteses e termina com um teste de regressão; depois, `/retro` |
| `/tdd` avulso | uma mudança pequena demais para uma spec (um ajuste numa regra, um bug simples) | fora dos tickets, com o mesmo ciclo do passo 7; a mudança segue pelo passo 9 |
| `/improve-codebase-architecture` | o código ficou difícil de mudar ou de testar | entre uma funcionalidade e outra; a refatoração escolhida vira uma spec e segue pelos passos 6 a 10 |
| `/wayfinder` | uma ideia grande demais para uma spec | antes do passo 2; divide a ideia em decisões até cada parte virar uma spec |
| `/wizard` | passos manuais que só você pode fazer (secrets da produção, serviços externos) | fora dos passos; gera um script que guia você e grava os valores no `.env` ou nos secrets do GitHub |
| `security-audit` (opcional, da Cloudflare) | o app vai para produção, ou acabou de ganhar uma funcionalidade grande | fora dos passos: audita o código inteiro com subagentes; cada achado confirmado vira um ticket e segue pelos passos 7 a 10 |
| `playwright-cli` | uma tela ou um protótipo foi construído ou alterado | nos passos 5 e 7, sozinha: a IA usa a tela no navegador antes de você revisar; no passo 8, pelo `/test-screens` |
| `modern-web-guidance` (opcional) | uma tela precisa de um modal, um popover ou uma animação | nos passos 5 e 7, sozinha: a IA usa o recurso nativo do navegador em vez de um hook de JS escrito à mão |
| LGPD Skills, Graphify e Context Mode (opcionais) | o app guarda dados pessoais, o código ficou grande ou as conversas compactam | o projeto sugere quando o cenário chega; veja "Sugestão de skills opcionais", no mesmo arquivo |

[![Fluxo de desenvolvimento: entradas, portão, skills de cada etapa e entrega](docs/fluxo-de-desenvolvimento.svg)](docs/fluxo-de-desenvolvimento.html)

A versão interativa, com tema claro e escuro, zoom e os cards das pastas, dos templates e das verificações, está em [`docs/fluxo-de-desenvolvimento.html`](docs/fluxo-de-desenvolvimento.html) (abra o arquivo no navegador; o GitHub mostra só o código-fonte).

Para ver o fluxo aplicado a uma funcionalidade inteira, com as skills, as bibliotecas e as verificações de cada etapa, leia o [exemplo de uso](docs/exemplo-de-uso.md): uma loja em que os clientes acompanham os próprios pedidos, do `./run.sh` ao merge.

O diagrama foi gerado com a skill [Archify](https://github.com/tt-a1i/archify); a fonte é o [`templates/docs/fluxo-de-desenvolvimento.archify.json`](templates/docs/fluxo-de-desenvolvimento.archify.json). O diagrama do exemplo de uso tem a fonte em [`templates/docs/exemplo-de-uso.archify.json`](templates/docs/exemplo-de-uso.archify.json). Para atualizar qualquer um dos dois, edite o JSON e peça ao Claude Code para rodar o `/archify`: ele gera o HTML com o `finalize` e exporta dele o SVG do README (`export-svg.mjs`, tema `auto`, que acompanha o tema claro ou escuro do GitHub). Os diagramas atuais foram gerados com o Archify 3.4.0.

### 7. Teste o template

O `e2e.sh` testa o `run.sh` de ponta a ponta: cria um projeto a partir de uma cópia temporária desta pasta (incluindo as mudanças não commitadas), confere os arquivos gerados, roda o `mix setup`, o `mix precommit` e o servidor nos containers reais, e remove tudo no fim. Com o `playwright-cli` na máquina, confere também no navegador para onde vai o foco quando uma atualização tira ou troca o que o tinha (`templates/e2e/`); sem ele, avisa que pulou.

> ./e2e.sh                 # com Ecto  
> ./e2e.sh --auth --release   # com autenticação, gerando também a imagem de produção  
> ./e2e.sh --no-ecto  
> ./e2e.sh --keep          # mantém o projeto para inspecioná-lo

O workflow `Template` (`.github/workflows/template.yml`) roda o shellcheck nos scripts e o `e2e.sh` nos três modos a cada push e PR, e toda semana, porque as imagens e as dependências mudam sem nenhum commit aqui. O job do `e2e.sh` instala o `playwright-cli`, para o teste de foco no navegador não ser pulado. Ele também pode ser rodado à mão, em Actions → Template → Run workflow.
Se o repositório passar 60 dias sem commits, o GitHub desativa o agendamento: reative-o na aba Actions.

### 8. Mantenha o template

Versões fixadas e onde ficam:

| Item | Versão atual | Onde | Atualizado por |
|---|---|---|---|
| `phx_new` | 1.8.16 | `Dockerfile.dev` (`PHX_VERSION`) | à mão |
| Imagem que gera o projeto | `elixir:1.19-alpine` | `Dockerfile.dev` | tag móvel, de propósito: cada projeto novo pega o patch mais recente, e o workflow `Template` acusa quando isso quebra |
| Imagem de dev e CI dos projetos | a do builder de produção (`hexpm/elixir`) | `templates/Dockerfile.dev`, `templates/ci.yml` | o `run.sh`, a partir do `Dockerfile` gerado pelo `phx.gen.release` |
| Lucide | 1.66.0 | `run.sh` (`lucide_version`) | à mão |
| Credo, Sobelow, mix_audit, mix_test_watch | `~> 1.7`, `~> 0.14`, `~> 2.1`, `~> 1.4` | `run.sh` | à mão; o Dependabot atualiza nos projetos |
| Postgres | `18-alpine` | `docker-compose.yaml`, `templates/ci.yml` | à mão; o Dependabot atualiza o do compose nos projetos |
| gitleaks | v8.30.1 | `templates/ci.yml` | à mão |
| Trivy | 0.76.1 | `templates/ci.yml` | à mão; versões antigas deixam de baixar o banco de vulnerabilidades |
| Actions do CI gerado | `checkout@v7`, `cache@v6`, `setup-buildx-action@v4`, `build-push-action@v7` | `templates/ci.yml` | à mão; o Dependabot atualiza nos projetos |
| shellcheck e actionlint | v0.12.0, 1.7.12 | `.github/workflows/template.yml`, `e2e.sh` | à mão |
| Playwright CLI e a skill | 0.1.27 | `.claude/skills/playwright-cli/`, `README.md`, `templates/README.development.md`, `.github/workflows/template.yml` | à mão: instale a versão nova, rode `playwright-cli install --skills` na raiz do template e mantenha o `LICENSE` na pasta |
| Skills do Matt Pocock | commit `49dd158` | `run.sh` (`mattpocock_skills_tested`), `templates/README.development.md` | à mão, depois de testar o fluxo |
| Auditoria de segurança da Cloudflare (opcional) | commit `b76cf16` | `templates/README.development.md` (instalação) | à mão, depois de testar |
| Modern Web Guidance (opcional) | testada na `1.0.4` | `templates/README.development.md` | sem versão fixa: a skill roda o `npx modern-web-guidance@latest` a cada busca |
| LGPD Skills, Graphify e Context Mode (opcionais) | ainda não testadas com o fluxo | `templates/README.development.md` (instalação) | à mão, depois de testar |
| Limites das sugestões de skills | `lib/` com 600 KB, 3 compactações em 14 dias | `templates/skill-signals.sh` | à mão |

Para atualizar o Phoenix:

1. Mude o `PHX_VERSION` no `Dockerfile.dev`.
2. Rode `./e2e.sh --keep` e leia o aviso "Heroicons without a Lucide equivalent"; complete o `templates/icons/icons.map`.
3. Rode o `e2e.sh` nos três modos. Se um passo do `run.sh` parar com "Could not …", ajuste o patch ao código novo do Phoenix.
4. Compare o `AGENTS.md` gerado pela versão antiga com o da nova (as usage rules do Phoenix mudam) e confira se as convenções ainda fazem sentido.
5. Abra o `/design-system` do projeto mantido pelo `--keep`: ele mostra os componentes do `core_components.ex` novo. Se o daisyUI tiver ganhado ou renomeado variáveis de tema, ou mudado o arquivo dos temas prontos (a lista some da página, e o `e2e.sh` acusa), atualize o `templates/design_system/theme.ex`. Se ganhar um componente, acrescente-o em `templates/components/` e no catálogo (`templates/design_system/catalog.ex`).
6. Registre a versão nova no commit.

A cada trimestre, atualize o gitleaks, o Trivy e as actions do `templates/ci.yml`, confira se o commit das skills do Matt Pocock mudou no marketplace (`~/.claude/plugins/marketplaces/claude-plugins-official/.claude-plugin/marketplace.json`) e se a [auditoria da Cloudflare](https://github.com/cloudflare/security-audit-skill/commits) tem commits novos depois do `b76cf16`, e rode o workflow `Template`.

Cada projeto gerado guarda em `.phx_dev_env` o commit do template de onde saiu; o README dele explica como trazer melhorias feitas aqui depois.

## Licença

[MIT](LICENSE). O `run.sh` não copia esta licença para os projetos gerados.
