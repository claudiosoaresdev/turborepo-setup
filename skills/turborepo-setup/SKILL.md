---
name: "turborepo-setup"
description: Use quando o usuário quiser limpar um monorepo Turborepo recém-gerado pelo create-turbo (ou um starter parecido) para começar um projeto novo — remover as apps de exemplo (docs, web) e os packages de exemplo (ui, eslint-config, typescript-config), manter as pastas apps/ e packages/, criar a pasta config/ e registrar tudo nos workspaces. Funciona com npm, pnpm, yarn e bun. Triggers - "limpar o turborepo", "projeto turbo limpo", "remover apps e packages do create-turbo", "zerar o starter do turbo", "preparar turborepo para projeto novo", /turborepo-setup.
license: MIT
metadata:
  author: claudiosoaresdev
  version: "1.1.0"
---

# turborepo-setup

Deixa um monorepo Turborepo **vazio e pronto para um projeto novo**, num commit numa branch `feature/clean-project`.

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

### 1. Rodar a limpeza

`<skill>` é a pasta desta skill (onde está este `SKILL.md`), por exemplo `~/.claude/skills/turborepo-setup`, `~/.codex/skills/turborepo-setup` ou a pasta do plugin. Use o caminho absoluto real.

```bash
bash "<skill>/scripts/clean-turborepo.sh" "$(pwd)"
```

**A trava de segurança está no script.** Antes de apagar qualquer coisa, ele confere:

- se há `turbo.json` e `package.json` (senão, sai com código 1);
- se `apps/` e `packages/` só têm o starter (`docs`, `web`, `ui`, `eslint-config`, `typescript-config`);
- se o working tree está limpo;
- se o histórico tem só o commit inicial do `create-turbo`.

Se algo não bater, ele lista o motivo e **sai com código 3 sem apagar nada**. Mostre a lista ao usuário. Só rode de novo com `--force` se ele confirmar que pode apagar tudo dentro de `apps/` e `packages/`.

Passando da trava, o script detecta o gerenciador (`packageManager`, `devEngines.packageManager` ou lockfile), registra `config/*` no `package.json` (npm, yarn, bun) ou no `pnpm-workspace.yaml` (pnpm), reinstala e termina com `OK: turbo roda e não há tarefas`. Se terminar com `ATENÇÃO`, leia a saída do turbo antes de seguir.

Se o gerenciador detectado não estiver instalado, o `install` falha: avise o usuário, não troque de gerenciador por conta própria.

### 2. Commit numa branch

Descubra o fluxo do repo:

| Situação | O que fazer |
| --- | --- |
| Repo usa gitflow (`develop` existe ou `git config gitflow.initialized`) | `git checkout -b feature/clean-project develop` |
| Repo recém-criado só com `main` | Pergunte se quer adotar gitflow. Se sim, `git branch develop main` e siga como acima. Se não, `git checkout -b feature/clean-project` a partir da `main` |

```bash
git add -A
git commit -m "chore: clean monorepo for new project" -m "Remove create-turbo starter apps and packages. Keep apps/ and packages/, add config/ for shared configs and register it as a workspace. Rewrite README and regenerate the lockfile." -m "<linha de attribution da sessão>"
```

- Troque o placeholder pela linha de attribution da sessão (ex.: `Co-Authored-By: ...`); sem regra na sessão, remova o último `-m`.
- Nunca commite direto na `main`. Não faça push sem pedido.

### 3. Merge (só com o ok do usuário)

Gitflow:

```bash
git checkout develop
git merge --no-ff feature/clean-project -m "Merge branch 'feature/clean-project' into develop"
git branch -d feature/clean-project
```

A `main` não recebe a limpeza: pelo gitflow, só entra num release. Sem gitflow, ofereça abrir um PR para a `main` ou fazer o merge lá, como o usuário preferir.

## Depois da limpeza

Avise o usuário na mensagem final: o `turbo.json` não é tocado, e o `outputs` do build do starter aponta para `.next/**`. Se a primeira app não for Next.js, troque para a pasta de saída dela (ex.: `dist/**`).

## Erros comuns

| Erro | Correção |
|------|----------|
| `rm -rf apps/.[!.]*` no zsh aborta com `no matches found` e não apaga nada | Use o script (ele usa `find`), não globs de dotfiles |
| Lockfile antigo mantido com referências a `@repo/ui` etc. | O script apaga `node_modules` e todos os lockfiles antes do install |
| `config/*` adicionado ao `package.json` num repo pnpm | No pnpm os workspaces ficam no `pnpm-workspace.yaml`; o script trata isso |
| Commit direto em `main` | Sempre numa `feature/clean-project` |
| Rodar com `--force` por conta própria | `--force` só depois do usuário ver a lista do código 3 e confirmar |
