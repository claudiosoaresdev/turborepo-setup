#!/usr/bin/env bash
# Ponta a ponta com o create-turbo de verdade (precisa de rede).
# Uso: bash tests/e2e.sh [pasta-de-trabalho]
set -euo pipefail

here=$(cd "$(dirname "$0")/.." && pwd)
CLEAN="$here/skills/turborepo-setup/scripts/clean-turborepo.sh"
work="${1:-$(mktemp -d)}"
mkdir -p "$work" && cd "$work"

for pm in npm pnpm; do
  command -v "$pm" >/dev/null || { echo "pulando $pm (não instalado)"; continue; }
  echo "::group::$pm"
  rm -rf "app-$pm"
  npx --yes create-turbo@latest "app-$pm" -m "$pm" >/dev/null
  cd "app-$pm"
  [ -d .git ] || { git init -q -b main && git add -A && git -c user.name=ci -c user.email=ci@example.com commit -qm "Initial commit from create-turbo"; }

  # trava: app do usuário faz o script parar sem apagar nada
  mkdir -p apps/minha-api && echo '{"name":"api"}' > apps/minha-api/package.json
  set +e; bash "$CLEAN" . 2>/dev/null; code=$?; set -e
  [ "$code" -eq 3 ] || { echo "esperava exit 3 com app extra, veio $code" >&2; exit 1; }
  [ -d apps/web ] || { echo "a trava apagou apps/web" >&2; exit 1; }
  rm -rf apps/minha-api

  bash "$CLEAN" .
  [ "$(find apps packages config -mindepth 1 ! -name .gitkeep | wc -l | tr -d ' ')" -eq 0 ] || { echo "sobrou algo além de .gitkeep" >&2; find apps packages config; exit 1; }
  if [ "$pm" = pnpm ]; then grep -q 'config/\*' pnpm-workspace.yaml; else node -e 'process.exit(require("./package.json").workspaces.includes("config/*")?0:1)'; fi
  cd ..
  echo "::endgroup::"
done
echo "e2e ok"
