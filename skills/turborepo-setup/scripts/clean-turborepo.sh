#!/usr/bin/env bash
# Limpa um monorepo gerado pelo create-turbo: remove apps e packages de exemplo,
# mantém as pastas, cria config/, registra config/* nos workspaces, reescreve o
# README, reinstala as dependências e valida o turbo.
# Uso: bash clean-turborepo.sh [raiz-do-repo] [--force]
#   Antes de apagar, confere se apps/ e packages/ só têm o starter do create-turbo
#   (docs, web, ui, eslint-config, typescript-config), se o working tree está limpo e se
#   o histórico tem só o commit inicial. Se algo não bater, lista e sai com código 3 sem
#   apagar nada. --force pula essa trava (use só com o ok do usuário).
set -euo pipefail

ROOT=""; FORCE=0
for a in "$@"; do
  case "$a" in
    --force) FORCE=1 ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) ROOT="$a" ;;
  esac
done
ROOT="${ROOT:-$(pwd)}"
cd "$ROOT"

[ -f turbo.json ] || [ -f turbo.jsonc ] || { echo "ERRO: turbo.json não encontrado em $ROOT" >&2; exit 1; }
[ -f package.json ] || { echo "ERRO: package.json não encontrado em $ROOT" >&2; exit 1; }

# --- trava: só apaga o que veio do create-turbo -----------------------------
STARTER=" docs web ui eslint-config typescript-config "
problems=()
for dir in apps packages; do
  [ -d "$dir" ] || continue
  while IFS= read -r name; do
    [ -z "$name" ] && continue
    case "$STARTER" in *" $name "*) ;; *) problems+=("$dir/$name não faz parte do starter") ;; esac
  done < <(find "$dir" -mindepth 1 -maxdepth 1 ! -name .gitkeep -print | sed "s#.*/##")
done
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  [ -n "$(git status --porcelain)" ] && problems+=("working tree com mudanças não commitadas")
  commits=$(git rev-list --count HEAD 2>/dev/null || echo 0)
  [ "$commits" -gt 1 ] && problems+=("histórico com $commits commits (o create-turbo cria 1)")
fi
if [ ${#problems[@]} -gt 0 ] && [ "$FORCE" -eq 0 ]; then
  echo "PARADO: este monorepo parece ter conteúdo além do starter. Nada foi apagado." >&2
  printf '  - %s\n' "${problems[@]}" >&2
  echo "Confirme com o usuário e rode de novo com --force para limpar mesmo assim." >&2
  exit 3
fi

# --- gerenciador de pacotes -------------------------------------------------
PM="$(node -e '
const p=require("./package.json");
const f=(p.packageManager||"").split("@")[0] || p.devEngines?.packageManager?.name || "";
process.stdout.write(f);')"
if [ -z "$PM" ]; then
  if   [ -f pnpm-lock.yaml ]; then PM=pnpm
  elif [ -f yarn.lock ]; then PM=yarn
  elif [ -f bun.lock ] || [ -f bun.lockb ]; then PM=bun
  else PM=npm; fi
fi
echo "Gerenciador: $PM"

# --- apps/ e packages/ vazias, config/ nova -------------------------------
for dir in apps packages config; do
  mkdir -p "$dir"
  find "$dir" -mindepth 1 -maxdepth 1 ! -name .gitkeep -exec rm -rf {} +
  touch "$dir/.gitkeep"
done
echo "apps/, packages/ e config/ prontas (só .gitkeep)"

# --- registrar config/* nos workspaces --------------------------------------
if [ "$PM" = pnpm ]; then
  WS=pnpm-workspace.yaml
  [ -f "$WS" ] || printf 'packages:\n  - "apps/*"\n  - "packages/*"\n' > "$WS"
  if ! grep -q 'config/\*' "$WS"; then
    node -e '
const fs=require("fs"),f=process.argv[1];let s=fs.readFileSync(f,"utf8");
const m=s.match(/^packages:\n((?:[ \t]+-.*\n?)*)/m);
if(!m){s+="\npackages:\n  - \"config/*\"\n";}
else{const ind=(m[1].match(/^([ \t]+)-/)||[,"  "])[1];
  const block=m[1].endsWith("\n")||!m[1]?m[1]:m[1]+"\n";
  s=s.replace(m[0],"packages:\n"+block+ind+"- \"config/*\"\n");}
fs.writeFileSync(f,s);' "$WS"
  fi
else
  node -e '
const fs=require("fs"),p=JSON.parse(fs.readFileSync("package.json","utf8"));
let ws=Array.isArray(p.workspaces)?p.workspaces:(p.workspaces?.packages||["apps/*","packages/*"]);
if(!ws.includes("config/*")) ws.push("config/*");
if(Array.isArray(p.workspaces)||!p.workspaces) p.workspaces=ws; else p.workspaces.packages=ws;
fs.writeFileSync("package.json",JSON.stringify(p,null,2)+"\n");'
fi
echo "config/* registrado nos workspaces"

# --- README ----------------------------------------------------------------
NAME="$(node -p 'require("./package.json").name || require("path").basename(process.cwd())')"
cat > README.md <<README
# $NAME

Monorepo [Turborepo](https://turborepo.dev) com $PM workspaces.

## Estrutura

\`\`\`
apps/       # aplicações (web, api, mobile...)
packages/   # bibliotecas compartilhadas (ui, utils...)
config/     # configurações compartilhadas (eslint, typescript, prettier...)
\`\`\`

## Scripts

\`\`\`sh
$PM run dev          # turbo run dev
$PM run build        # turbo run build
$PM run lint         # turbo run lint
$PM run check-types  # turbo run check-types
$PM run format       # prettier
\`\`\`
README
echo "README reescrito"

# --- reinstalar do zero ------------------------------------------------------
rm -rf node_modules package-lock.json pnpm-lock.yaml yarn.lock bun.lock bun.lockb
case "$PM" in
  npm)  npm install ;;
  pnpm) pnpm install ;;
  yarn) yarn install ;;
  bun)  bun install ;;
esac

# --- validar ---------------------------------------------------------------
OUT="$("$PM" exec turbo run build 2>&1 || true)"
echo "$OUT" | tail -5
if grep -q "0 total" <<<"$OUT"; then
  echo "OK: turbo roda e não há tarefas (monorepo vazio)"
else
  echo "ATENÇÃO: saída do turbo inesperada, confira acima" >&2; exit 1
fi
