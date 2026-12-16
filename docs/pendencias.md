# Pendências

Atualizado em 2026-11-22. Origem: backlog do repositório de origem (`Skill e pluggin\backlog`) conferido contra o código deste repositório.

## Validação que depende do dono
1. Abrir no Visual Studio uma solução gerada pelo padrão onion (`plugins/dotnet/skills/arquitetura-onion`) e conferir a árvore de pastas.
2. Iniciar o Docker Desktop e testar o devcontainer com autenticação e num projeto real.
3. Rodar `/lgpd-audit atualizar-fontes` num projeto de teste (usa rede; só com autorização).

## Evals que não rodaram (custo ~US$ 0,09 por execução)
4. Braço sem plugin do eval `padroes-de-pagina-criar-sem-padrao` (rodar sem `--ablation none`; o padrão é com e sem plugin, então custa ~2x).

## Validação em ambiente real
5. Sandbox `-Perfil unix` em Linux ou macOS (README: "não testado").
6. Hook e marketplace dentro do Claude Code em Linux e macOS (só o CI rodou).
7. `padroes-de-pagina` num frontend real: gerar `docs/ux-padroes.md` e auditar uma rota com `/inspecao-visual`.

## Revisão
8. `/revisar seguranca` rodou em 2026-12-01 (Opus) só no hook e no diff de Docker/EF; achados em 14 a 16. Diffs de LGPD e isolamento seguem sem registro.

## Abertas da auditoria de maturidade (2026-12-01)
10. FEITO em 2026-12-01: `settings.local.json` do `PlataformaFinanceira` passou de 68 para 14 regras (backup `.bak-20261201-205815`, ignorado pelo Git). Saíram `python -`, `gh auth *`, `gh repo *`, `dotnet ef *`, `dotnet tool *`, `sed *`, `rm *`, `cp *`, `git reset *`, `npm ci *`, `Read(//c//**)` e os one-offs; `Read` ficou em `//c/Workspace/**`; `gh run *` virou list/view/watch. Só esse projeto tinha o arquivo.
11. FEITO em 2026-12-02: tag `v1.0.5` publicada (PR #2 mesclado, `d7f1184`) e `ref` trocado nos dois arquivos. Falta, na máquina: `/plugin marketplace update kit-dev-ia`, `/plugin update`, `/reload-plugins` e `instalar-arquivos.ps1` (core-versao 3).
12. Detectar divergência do `settings.json` de projeto em relação às camadas (ler o restante do `merge-settings.ps1` antes de desenhar).
13. Métricas pelas transcrições (`cost-state` traz custo, duração e modelo por sessão; formato conferido só pelos nomes dos campos).

14. FEITO em 2026-12-01 (plugin 3.3.0 publicado na tag v1.0.5; 555 testes verdes). Era: (confirmado em teste) `ask` por prefixo não pega opção global antes do subcomando: `docker compose -f x down -v`, `docker compose -p x down -v` e `docker volume remove` executaram mesmo com a regra. Correção proposta: `docker volume remove` nas regras e padrão de confirmação no hook (como o de `git -C/-c`), com casos em `casos-hook.psd1`; exige versão nova do plugin.
15. FEITO em 2026-12-01 (plugin 3.3.0 publicado na tag v1.0.5). Era: (confirmado em teste) O hook não normaliza barra invertida: `cat .e\nv`, `cat id_\rsa` e `type C:\x\.en\v` saem com código 0 (liberam). Correção proposta: terceira variante em `$textos` (`-replace '\\(?=\w)', ''`) e casos de teste.
16. FEITO em 2026-12-02: `docker compose rm`, `docker container prune` e `docker rm -v` entraram no `ask`/hook; `dotnet-ef database drop` já era coberto pelo hook (v1.0.5). `dotnet ef migrations remove` entrou no `ask` e no hook (com `--force` reverte a migration no banco; sem ela apaga os arquivos e consulta o banco).

## Acionamento
- `blueprint-nao-trivial` acionou a skill `blueprint` 1 de 4 em 2026-12-16 (comportamento 4 de 4: para e pede aprovação). Descrição inalterada desde a última rodada boa; hipótese: com o workspace vazio, o modelo responde que não há código e não invoca a skill. Conferir na versão anterior (worktree do HEAD) antes de mexer na descrição.

## Fora do controle do pacote
9. O timeout de 15 s do hook ainda libera o comando (limitação do Claude Code; documentado no README).

## Resolvido (não reabrir)
- `obra/superpowers` (MIT, avaliado em 2026-12-16 pelos SKILL.md): usado como referência, não instalado. Entraram: uma hipótese por vez, comparar com o que funciona, rastrear até a origem e teste que falha antes da correção (`depurar`); modo `--primeiro` do `criar-testes`; prova por item e revisão por tarefa opcional (`blueprint`); verificado × não verificado (`implementer-sonnet`); regra de eval antes da edição (README §9). Descartados: instalar o plugin (gatilhos duplicados, bootstrap no SessionStart, telemetria), TDD obrigatório, skill `writing-skills` própria, worktree/finishing-branch e o ledger `progress.md`. `entrega-sem-pendencia` não mudou: o eval `entrega-relatorio-subagente` passou com e sem o plugin (2 de 2 cada) e foi apagado; testar a regra exige repositório real no eval (`scaffold_script`). Reabrir só com um caso concreto.
- `Leonardo-Lucas-DEVOPS/squad-claude` (avaliado em 2026-12-03, commit `55d4fb9`, sem arquivo de licença): nada estrutural a incorporar. A comparação rendeu a correção do `git stash` na lente `testes`, o aviso de junction em worktree e, numa segunda leitura, a revisão da migration gerada (lente `banco`) e o item sobre função escondida ou teste desativado (`entrega-sem-pendencia`). Descartados: comandos, hook e instalador dele, regra de hook para `git worktree remove`, `psql` por host e medição pelo script dele. Reabrir só com um caso concreto.
- Plano ECC → este pacote (avaliado em 2026-12-01): só entraram o `ask` para config de lint nas camadas `dotnet` e `angular` e os casos de `--no-verify` no teste do hook. O resto foi descartado (custo e risco maiores que o ganho; a linha de base de evals não mede o que mudaria). Reabrir só com um caso concreto.
- `$nomesSensiveis` duplicado em `bloquear-segredos.ps1`.
- Teste ver-blueprint com acento.
- Os 3 evals antigos (`adotar-projeto`, `qual-skill-revisar`, `lente-testes-mock`).
- Evals das skills de maior risco.
- Evals do onion (`onion-projeto-novo` e `onion-projeto-existente`): 3 de 3 execuções cada, score 1.00 (2026-11-22).
- Evals de `padroes-de-pagina-*` (4 casos): 3 de 3 execuções cada, score 1.00 (2026-11-22; 1 voto FAIL isolado do juiz no `auditar-botoes`).
- CI em Linux e macOS (Pester, PR #9).
- Commit, PR e merge dos blueprints antigos.
