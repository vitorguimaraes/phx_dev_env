# Uso de contexto

- Buscar antes de ler (`grep -n`) e ler só o intervalo necessário. Ler um arquivo inteiro apenas para editar boa parte dele.
- `docs/*.html` e outros HTML exportados passam de 200 KB e têm linhas enormes: não ler inteiros, nem rodar busca que imprima a linha toda (usar `grep -o` ou extrair o trecho com um script).
- Capturas de tela: só das telas pedidas, com até 1000 px de largura. Tema escuro apenas quando o pedido for sobre ele.
- Filtrar a saída dos comandos para trazer só o que será usado.
- Subagente apenas para as tarefas da `description` de `.claude/agents/haiku.md`, usando o `haiku`, e só quando a leitura for grande: ele poupa a janela, mas gasta tokens do plano. Nenhum outro subagente recebe `model: haiku`.
- Antes de mudar algo com base no `haiku`, conferir os trechos que ele apontar; um "não encontrei" dele se confirma com `grep`.

# Onde mudar as telas dos projetos gerados

- Regras de uso: `templates/design_system/documents.ex` (`@which_one` e `interface/0`) e `catalog.ex`
- Telas modelo e mapa "Qual tela seguir": `patterns.ex` (o mapa sai do campo `map`) e `screens.ex`
- A seção "Interface" de `templates/AGENTS.conventions.md` repete `interface/0`; o `e2e.sh` falha se divergirem
- Checagem no `mix precommit` do projeto gerado: `templates/interface_rules_test.exs`
