---
name: "turborepo-setup"
description: Use quando o usuário quiser limpar um monorepo Turborepo recém-gerado pelo create-turbo (ou um starter parecido) para começar um projeto novo — remover as apps de exemplo (docs, web) e os packages de exemplo (ui, eslint-config, typescript-config), manter as pastas apps/ e packages/, criar a pasta config/ e registrar tudo nos workspaces. Funciona com npm, pnpm, yarn e bun. Triggers - "limpar o turborepo", "projeto turbo limpo", "remover apps e packages do create-turbo", "zerar o starter do turbo", "preparar turborepo para projeto novo", /turborepo-setup.
license: MIT
metadata:
  author: claudiosoaresdev
  version: "1.0.0"
---

# turborepo-setup

Deixa um monorepo Turborepo **vazio e pronto para um projeto novo**, com o commit feito pelo gitflow.

Resultado final:

```
apps/       .gitkeep
packages/   .gitkeep
config/     .gitkeep        ← nova, registrada nos workspaces
README.md                   ← reescrito (estrutura + scripts)
package.json                ← workspaces: apps/*, packages/*, config/*
lockfile                    ← regenerado do zero
```

Ficam como estão: `turbo.json`, `.gitignore`, `.npmrc`, `AGENTS.md`, os scripts e as devDependencies da raiz (turbo, typescript, prettier).

## Arquivos desta skill

- `scripts/clean-turborepo.sh` — faz toda a limpeza, a reinstalação e a validação.

## Passo a passo

### 1. Conferir antes de apagar

Na raiz do repo:

```bash
git status --short
ls -A apps packages
```

- Sem `turbo.json` na raiz → não é Turborepo, pare e avise.
- Working tree sujo → pergunte se o usuário quer commitar ou descartar antes. A limpeza apaga tudo dentro de `apps/` e `packages/`.
- Se `apps/` ou `packages/` tiverem algo **além** do starter (docs, web, ui, eslint-config, typescript-config), liste e confirme com o usuário antes de seguir: o script apaga tudo. Compare pelos nomes: qualquer pasta fora dessa lista, ou um starter com commits além do `Initial commit from create-turbo`, conta como conteúdo do usuário.

### 2. Rodar a limpeza

`<skill>` é a pasta desta skill (onde está este `SKILL.md`), por exemplo `~/.claude/skills/turborepo-setup`, `~/.codex/skills/turborepo-setup` ou a pasta do plugin. Use o caminho absoluto real.

```bash
bash "<skill>/scripts/clean-turborepo.sh" "$(pwd)"
```

O script detecta o gerenciador (`packageManager`, `devEngines.packageManager` ou lockfile), registra `config/*` no `package.json` (npm/yarn/bun) ou no `pnpm-workspace.yaml` (pnpm), reinstala e termina com `OK: turbo roda e não há tarefas`. Se terminar com `ATENÇÃO`, leia a saída do turbo antes de seguir.

Se o gerenciador detectado não estiver instalado na máquina, o `install` falha: avise o usuário, não troque de gerenciador por conta própria.

### 3. Commit pelo gitflow

```bash
git rev-parse -q --verify develop || git branch develop main
git checkout -b feature/clean-project develop
git add -A
git commit -m "chore: clean monorepo for new project" -m "Remove create-turbo starter apps and packages. Keep apps/ and packages/, add config/ for shared configs and register it as a workspace. Rewrite README and regenerate the lockfile." -m "<linha de attribution da sessão>"
```

- `develop` só é criada a partir de `main` se ainda não existir.
- Troque o placeholder pela linha de attribution da sessão (ex.: `Co-Authored-By: ...`); se a sessão não tiver regra, remova o último `-m`.
- Não faça push sem pedido.

### 4. Merge em develop (só com o ok do usuário)

Pergunte antes. Com o ok:

```bash
git checkout develop
git merge --no-ff feature/clean-project -m "Merge branch 'feature/clean-project' into develop"
git branch -d feature/clean-project
```

`main` não recebe a limpeza: pelo gitflow, só entra num release.

## Depois da limpeza

Avise o usuário na mensagem final: o `turbo.json` não é tocado, e o `outputs` do build do starter aponta para `.next/**`. Se a primeira app não for Next.js, troque para a pasta de saída dela (ex.: `dist/**`).

## Erros comuns

| Erro | Correção |
|------|----------|
| `rm -rf apps/.[!.]*` no zsh aborta com `no matches found` e não apaga nada | Use o script (ele usa `find`), não globs de dotfiles |
| Lockfile antigo mantido com referências a `@repo/ui` etc. | O script apaga `node_modules` e todos os lockfiles antes do install |
| `config/*` adicionado ao `package.json` num repo pnpm | No pnpm os workspaces ficam no `pnpm-workspace.yaml`; o script trata isso |
| Commit direto em `main` | Sempre `feature/clean-project` a partir de `develop` |
