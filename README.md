# Turborepo Setup

[![Release](https://img.shields.io/github/v/release/claudiosoaresdev/turborepo-setup)](https://github.com/claudiosoaresdev/turborepo-setup/releases)
[![Validate](https://github.com/claudiosoaresdev/turborepo-setup/actions/workflows/validate.yml/badge.svg)](https://github.com/claudiosoaresdev/turborepo-setup/actions/workflows/validate.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Skill para agentes de IA que deixa um monorepo recém-gerado pelo `create-turbo` **vazio e pronto para um projeto novo**: remove as apps e os pacotes de exemplo, cria a pasta `config/` para configs compartilhadas, registra os workspaces e regenera o lockfile.

## Para que serve

O `npx create-turbo@latest` gera um monorepo com exemplos (`apps/docs`, `apps/web`, `packages/ui`, `packages/eslint-config`, `packages/typescript-config`). Para começar um projeto de verdade, você precisa apagar tudo isso sem quebrar o monorepo. A skill faz essa limpeza de forma segura e repetível.

Resultado:

```
apps/       .gitkeep
packages/   .gitkeep
config/     .gitkeep        ← nova, registrada nos workspaces
README.md                   ← reescrito (estrutura e scripts)
package.json                ← workspaces: apps/*, packages/*, config/*
lockfile                    ← regenerado do zero
```

Ficam como estão: `turbo.json`, `.gitignore`, `.npmrc`, `AGENTS.md`, os scripts e as devDependencies da raiz (`turbo`, `typescript`, `prettier`).

## O que instala

Nada novo. A skill só **remove** os exemplos e **reinstala** as dependências que já estavam na raiz, com o gerenciador do projeto.

## Como funciona

1. **Confere antes de apagar, dentro do script:** sem `turbo.json`, para. Pasta que não é do starter em `apps/` ou `packages/`, working tree sujo ou histórico com mais de um commit: o script lista o motivo e sai **sem apagar nada**. Só segue com `--force`, depois do seu ok.
2. **Limpa** com `clean-turborepo.sh`: detecta o gerenciador (`packageManager`, `devEngines` ou lockfile), apaga os exemplos, registra `config/*` (no `package.json` ou no `pnpm-workspace.yaml`), apaga `node_modules` e lockfiles, reinstala e confirma que o `turbo` roda.
3. **Commit numa `feature/clean-project`:** a partir da `develop` se o repo usa gitflow; num repo novo, a skill pergunta se você quer adotar gitflow antes de criar a `develop`.
4. **Merge** (na `develop` ou via PR), só com o seu ok. Nunca commita direto na `main`.

## Quando usar

- "Limpa o turborepo."
- "Remove as apps e os packages do create-turbo."
- "Prepara o turborepo para um projeto novo."

Ou chame direto: `/turborepo-setup`.

## Requisitos

- Monorepo criado com `create-turbo` (ou um starter parecido).
- `bash`, `git` e Node.js.
- O gerenciador do projeto instalado: npm, pnpm, yarn ou bun.

## Instalação

A skill fica em [`skills/turborepo-setup/`](skills/turborepo-setup). Escolha o jeito que combina com o seu agente.

### Claude Code: como plugin (recomendado)

Dentro do Claude Code:

```text
/plugin marketplace add claudiosoaresdev/turborepo-setup
/plugin install turborepo-setup@turborepo-setup
```

Para atualizar depois: `/plugin marketplace update turborepo-setup`.

### Qualquer agente: com o CLI `skills`

O [CLI `skills`](https://github.com/vercel-labs/skills) copia a skill para a pasta certa de cada agente:

```bash
npx skills add claudiosoaresdev/turborepo-setup                    # pergunta em quais agentes instalar
npx skills add claudiosoaresdev/turborepo-setup -g -a claude-code  # global, só no Claude Code
npx skills add claudiosoaresdev/turborepo-setup -g -a codex        # global, só no Codex
npx skills add claudiosoaresdev/turborepo-setup -g -a antigravity  # global, só no Antigravity
```

### Manual (clone e copie a pasta)

```bash
git clone https://github.com/claudiosoaresdev/turborepo-setup.git
```

Depois copie (ou crie um link simbólico de) `skills/turborepo-setup` para a pasta de skills do agente:

| Agente | Global (todos os projetos) | Só no projeto |
| --- | --- | --- |
| Claude Code | `~/.claude/skills/turborepo-setup/` | `.claude/skills/turborepo-setup/` |
| Codex | `~/.codex/skills/turborepo-setup/` | `.agents/skills/turborepo-setup/` |
| Antigravity | `~/.gemini/config/skills/turborepo-setup/` | `.agents/skills/turborepo-setup/` |

Exemplo para o Claude Code, com link simbólico (um `git pull` no clone atualiza a skill):

```bash
ln -s "$(pwd)/turborepo-setup/skills/turborepo-setup" ~/.claude/skills/turborepo-setup
```

As pastas do Codex e do Antigravity mudaram entre versões. Se a skill não aparecer, confira a documentação do [Codex](https://developers.openai.com/codex/skills) e do [Antigravity](https://antigravity.google/docs/skills).

### claude.ai (web e app)

Compacte a pasta `skills/turborepo-setup` em `.zip` e envie em **Configurações → Capabilities → Skills**. Scripts que rodam no seu terminal só funcionam em agentes com acesso ao seu computador (Claude Code, Codex, Antigravity).

Depois de instalar, abra uma sessão nova para o agente carregar a skill.

## Estrutura

```
skills/turborepo-setup/
├── SKILL.md                     # passo a passo
└── scripts/clean-turborepo.sh   # limpeza, reinstalação e validação
```

## Testes

- **Unitários** (`tests/clean-turborepo.test.mjs`): a trava (app extra, working tree sujo, histórico com mais commits, pasta sem `turbo.json`), o `--force` e o registro de `config/*` no npm e no pnpm.
- **Ponta a ponta** (`tests/e2e.sh`): `create-turbo` de verdade com npm e pnpm, prova que a trava para com um app do usuário e que a limpeza deixa só `.gitkeep` com o `turbo` rodando. Roda no CI a cada push.

## Depois da limpeza

O `outputs` do build no `turbo.json` continua apontando para `.next/**`, como no starter. Se a primeira app não for Next.js, troque para a pasta de saída dela (ex.: `dist/**`).

## Skills relacionadas

- [`turborepo-quality-setup`](https://github.com/claudiosoaresdev/turborepo-quality-setup): próximo passo, cria os pacotes de qualidade em `config/`.

## Contribuindo

Veja [CONTRIBUTING.md](CONTRIBUTING.md). Mudanças ficam registradas no [CHANGELOG.md](CHANGELOG.md).

## Licença

[MIT](LICENSE) © Claudio Soares
