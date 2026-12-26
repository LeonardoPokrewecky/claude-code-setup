---
name: env-guide
description: Guia do ambiente deste pacote: plugins, skills, agentes e camadas. Use ao iniciar ou adotar projeto, ao delegar a agente, ou em "qual skill usar".
---

# Guia do ambiente

Inventário completo (gerado dos próprios arquivos, não editar à mão): [componentes.md](componentes.md).
Clone local do pacote: linha "Clone do `claude-code-setup`" de `~/.claude/maquina.md` (de onde vêm `project-templates/`, `profiles/` e `scripts/`).

## Onde cada coisa vive
| Peça | Onde | Como chega |
|---|---|---|
| CLAUDE.md global, `indice-skills.md` (skills manuais), agente `Explore` (Haiku) | `core/` | `scripts/instalar-arquivos.ps1` (plugin não sobrescreve o `Explore` embutido) |
| Permissões, modelo, advisor, marketplace | `core/settings.merge.json` | `scripts/merge-settings.ps1` (plugin não carrega permissões nem sandbox) |
| Sandbox (macOS, Linux, WSL2) | `profiles/unix/` | `merge-settings.ps1 -Perfil unix`. Windows nativo: sem sandbox (doc oficial) → WSL2 ou camada `devcontainer` |
| Skills, agentes, hook de segredos | plugin `base@kit-dev-ia` | `/plugin install base@kit-dev-ia` (ligado em todo projeto) |
| `arquitetura-onion` | plugin `dotnet@kit-dev-ia` | desligado por padrão; a camada `dotnet` liga no projeto |
| `arquitetura-angular` | plugin `angular@kit-dev-ia` | desligado por padrão; a camada `angular` liga no projeto |
| Regras por caminho (`.claude/rules/`), settings de projeto | `project-templates/<camada>/` | skill `project-bootstrap` ou `merge-settings.ps1 -Layers` |

## Quando usar
- Projeto sem `CLAUDE.md` → `project-bootstrap`. Camadas: sempre `_base` + as da stack (ver componentes.md); opcionais (`supabase`, `marketing`, `playwright`, `serena`, `devcontainer`) só a pedido.
- Alteração arriscada, de qualquer tamanho (critério no `CLAUDE.md` global) → skill `blueprint` (automática ou `/blueprint`): documento no navegador, implementação só após aprovação explícita, avaliação de brechas no fim. Algo grande: junto com o Plan mode.
- Revisar → `/revisar` (escolhe as lentes pelo risco do diff), `/revisar <lente>` ou `/revisar pr <número|branch>` (pull request: CI, conflito, veredito); `/code-review` e `/security-review` embutidos para o diff completo.
- Dados em massa → `/alterar-dados`; deploy → `/deploy-checklist`; LGPD do app → `/lgpd-audit`.
- **Qual skill por tema** (manuais, só rodam por `/comando`, exceto as automáticas: `blueprint`, `desenvolvimento-de-interfaces`, `depurar`, `autenticacao-e-sessao`, `gestao-de-segredos`, `integracoes`, `modelagem-dados`, `resposta-a-incidente`, `entrega-sem-pendencia`, `project-bootstrap` e `env-guide`; lista curta para o usuário: `/comandos`; lista completa em componentes.md):

| Tema | Skills | Como escolher |
|---|---|---|
| Requisitos e produto | `/historias-de-usuario`, `/priorizacao`, `/metricas-de-produto`, `/comunicacao-de-status`, `/blueprint` | Histórias = o quê e para quem (produto); `/blueprint` = como construir (técnico); `/priorizacao` ordena histórias, dívidas ou riscos |
| Arquitetura e decisão | `/adr`, `/divida`, `/plano-migracao`, `/integracoes`, `/escolha-de-banco-e-capacidade` | `/adr` registra a decisão; banco e carga antes de modelar |
| Dados | `/escolha-de-banco-e-capacidade` → `/modelagem-dados` → `/plano-migracao` (versões) ou `/alterar-dados` (dados em massa) | Tipo de banco e carga → esquema e índices → mudança segura |
| Segurança | `/autenticacao-e-sessao`, `/gestao-de-segredos`, `/endurecimento-de-infraestrutura`, `/lgpd-audit`, `/revisar seguranca` | Código = revisar; servidor = endurecimento; credencial = segredos; login = autenticação |
| Incidente | `/resposta-a-incidente` (durante) → `/postmortem` (depois) | Conter e preservar evidência primeiro; causa raiz depois |
| Testes e qualidade | `/criar-testes` (unidade), `/teste-de-api`, `/automacao-e2e`, `/regressao-e-smoke`, `/laudo-de-evidencia`, `/medir-antes-depois` | Do mais barato (unidade) ao mais caro (E2E); laudo consolida o que foi validado |
| Interface | `desenvolvimento-de-interfaces` (coordena; modos criar, auditar, corrigir), `/referencias-visuais`, `/sistema-de-design`, `/padroes-de-pagina`, `/componentes-e-estados`, `/layout-responsivo`, `/inspecao-visual`, `/automacao-e2e`, `/revisar a11y`, `/revisar interface` | A coordenadora escolhe as especialidades; tokens antes de componentes; nada pronto sem inspeção no navegador (Playwright) |
| Entrega | `/entrega-sem-pendencia`, `/preparar-pr`, `/deploy-checklist`, `/session-handoff` | Fechar (sem pendência) → PR → publicar → passar o bastão |
| Código | `/explicar`, `/limpar-codigo` | Entender antes de limpar |
| Bug e desempenho | `depurar` (automática ao pedirem investigar bug ou teste falhando), `/revisar performance <caminho>` → `/medir-antes-depois` | Causa raiz antes de corrigir; otimizar um módulo = lente performance e depois medir |
- Delegar: leitura ampla → `Explore`; pesquisa web → `researcher-haiku`; rodar testes → `test-validator-haiku`; só `.md` → `documentation-haiku`; implementação paralela → `implementer-sonnet`; uma lente de revisão → `revisor` (passar `model: sonnet`; `opus` para segurança, LGPD, banco ou arquitetura; nunca Haiku).
- Agentes embutidos `Plan` e `general-purpose` herdam o modelo da sessão.

## Detecção de camadas (projeto-bootstrap)
| Camada | Quando |
|---|---|
| `_base` | todo projeto |
| `dotnet` | `*.sln` / `*.csproj` |
| `angular` | `angular.json` |
| `node-ts` | `package.json` sem `angular.json` |
| `python` | `pyproject.toml` / `requirements.txt` |
| `infra` | só `docker-compose*.yml` / `*.tf` |
| `supabase` | o projeto usa Supabase |
| `marketing` | landing page, copy, SEO |
| `playwright` | a pedido; recomendada em projeto de frontend (habilita a `/inspecao-visual`) |
| `serena`, `devcontainer` | só a pedido |

## Plugins oficiais e de terceiros

Lista, versões fixadas e como conferir: [`referencias.md`](referencias.md#plugins-oficiais-e-de-terceiros).

## Proteções (resumo; detalhes e limitações no README do pacote)
- Permissões por classe de operação em `core/settings.merge.json`: build/teste liberados; Git que publica/descarta, instalação, rede, destrutivas e interpretadores com código inline pedem confirmação; leitura de segredos negada.
- Hook `bloquear-segredos` (plugin `base`): bloqueia comando de shell que cita arquivo de segredo e pede confirmação para o que mexe na configuração do Claude Code, esconde o comando (base64), usa `git -C`/`-c` ou apaga dados com Docker/EF (`down`, `volume rm/prune`, `system prune`, `database drop/update`); entende o escape com barra invertida (`.e\nv`). É camada contra acidente, não fronteira. Leitura legítima: o usuário roda com `! <comando>`.
- Autoproteção: `deny` de edição em `~/.claude/settings*.json`, `~/.claude/hooks/` e `~/.claude/plugins/`; `ask` em CLAUDE.md, skills e agentes do usuário.

## Isolamento por ambiente

Perfil por máquina (sandbox, devcontainer, WSL2): [`referencias.md`](referencias.md#isolamento-por-ambiente).

## Documentos gerados pelas skills
Pasta de documentação = `Documentação:` do CLAUDE.md do projeto; sem indicação, o padrão é `<pasta-pai-do-repo>/docs/<nome-do-repo>/` (**fora do repositório**; a skill pergunta se prefere `(versionada)` em `docs/planejamento/`): `backlog/*.md` (`/blueprint`), `RELATORIO-LGPD.md` (`/lgpd-audit`), `referencias/lgpd-fontes-oficiais.md` (`/lgpd-audit`, válido por 30 dias; `/lgpd-audit atualizar-fontes` atualiza), `HANDOFF.md` (`/session-handoff`). Exceção: `DIVIDA.md` (`/divida`) fica versionado na raiz do projeto.

## Configuração por máquina
Pastas, clone do pacote e tabela de projetos atuais ficam em `~/.claude/maquina.md` (modelo `core/maquina.example.md`). Nada pessoal ou de cliente entra no pacote.
