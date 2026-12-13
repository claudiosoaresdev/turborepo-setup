import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, writeFileSync, appendFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";

const CLEAN = new URL("../skills/turborepo-setup/scripts/clean-turborepo.sh", import.meta.url).pathname;

// Monorepo no formato do create-turbo, com um commit só.
function starter(extra = {}) {
  const dir = mkdtempSync(join(tmpdir(), "turbo-"));
  const files = {
    "package.json": JSON.stringify({ name: "acme", private: true, packageManager: "npm@11.0.0", workspaces: ["apps/*", "packages/*"], devDependencies: { turbo: "^2" } }, null, 2),
    "turbo.json": JSON.stringify({ tasks: { build: { outputs: [".next/**"] } } }),
    "apps/web/package.json": '{"name":"web"}',
    "apps/docs/package.json": '{"name":"docs"}',
    "packages/ui/package.json": '{"name":"@repo/ui"}',
    "packages/eslint-config/package.json": '{"name":"@repo/eslint-config"}',
    "packages/typescript-config/package.json": '{"name":"@repo/typescript-config"}',
    ...extra,
  };
  for (const [name, content] of Object.entries(files)) {
    mkdirSync(join(dir, name, ".."), { recursive: true });
    writeFileSync(join(dir, name), content);
  }
  const git = (...a) => spawnSync("git", ["-C", dir, "-c", "user.name=t", "-c", "user.email=t@t", ...a], { encoding: "utf8" });
  git("init", "-q", "-b", "main");
  git("add", "-A");
  git("commit", "-q", "-m", "Initial commit from create-turbo");
  return { dir, git };
}

const clean = (dir, ...args) => spawnSync("bash", [CLEAN, dir, ...args], { encoding: "utf8" });

test("para (exit 3) sem apagar quando há app que não é do starter", () => {
  const { dir, git } = starter({ "apps/minha-api/package.json": '{"name":"api"}' });
  git("add", "-A");
  git("commit", "-q", "--amend", "--no-edit");
  const r = clean(dir);
  assert.equal(r.status, 3, r.stderr);
  assert.match(r.stderr, /apps\/minha-api não faz parte do starter/);
  assert.ok(existsSync(join(dir, "apps/web/package.json")), "não pode ter apagado nada");
});

test("para quando o working tree está sujo", () => {
  const { dir } = starter();
  appendFileSync(join(dir, "turbo.json"), "\n");
  const r = clean(dir);
  assert.equal(r.status, 3);
  assert.match(r.stderr, /mudanças não commitadas/);
  assert.ok(existsSync(join(dir, "packages/ui/package.json")));
});

test("para quando o histórico tem mais de um commit", () => {
  const { dir, git } = starter();
  git("commit", "-q", "--allow-empty", "-m", "feat: trabalho do usuário");
  const r = clean(dir);
  assert.equal(r.status, 3);
  assert.match(r.stderr, /histórico com 2 commits/);
});

test("para quando não é um Turborepo", () => {
  const dir = mkdtempSync(join(tmpdir(), "not-turbo-"));
  writeFileSync(join(dir, "package.json"), "{}");
  const r = clean(dir);
  assert.equal(r.status, 1);
  assert.match(r.stderr, /turbo\.json não encontrado/);
});

test("starter limpo passa da trava (chega ao install)", () => {
  const { dir } = starter();
  // PATH sem npm real: o script tem de passar da trava e só então falhar no install.
  const fakeBin = mkdtempSync(join(tmpdir(), "bin-"));
  writeFileSync(join(fakeBin, "npm"), "#!/bin/sh\necho npm-falso \"$@\"; exit 42\n", { mode: 0o755 });
  const r = spawnSync("bash", [CLEAN, dir], { encoding: "utf8", env: { ...process.env, PATH: `${fakeBin}:${process.env.PATH}` } });
  assert.doesNotMatch(r.stderr, /PARADO/);
  assert.match(r.stdout, /config\/\* registrado nos workspaces/);
  assert.match(r.stdout, /npm-falso install/);
  assert.ok(existsSync(join(dir, "config/.gitkeep")));
  assert.ok(!existsSync(join(dir, "apps/web")), "apps de exemplo removidas");
});

test("--force limpa mesmo com conteúdo extra", () => {
  const { dir } = starter({ "apps/minha-api/package.json": "{}" });
  const fakeBin = mkdtempSync(join(tmpdir(), "bin-"));
  writeFileSync(join(fakeBin, "npm"), "#!/bin/sh\nexit 0\n", { mode: 0o755 });
  const r = spawnSync("bash", [CLEAN, dir, "--force"], { encoding: "utf8", env: { ...process.env, PATH: `${fakeBin}:${process.env.PATH}` } });
  assert.doesNotMatch(r.stderr, /PARADO/);
  assert.ok(!existsSync(join(dir, "apps/minha-api")));
});

test("pnpm: registra config/* no pnpm-workspace.yaml", () => {
  const { dir } = starter({
    "package.json": JSON.stringify({ name: "acme", packageManager: "pnpm@10.0.0" }),
    "pnpm-workspace.yaml": 'packages:\n  - "apps/*"\n  - "packages/*"\n',
  });
  const fakeBin = mkdtempSync(join(tmpdir(), "bin-"));
  writeFileSync(join(fakeBin, "pnpm"), "#!/bin/sh\nexit 0\n", { mode: 0o755 });
  spawnSync("bash", [CLEAN, dir], { encoding: "utf8", env: { ...process.env, PATH: `${fakeBin}:${process.env.PATH}` } });
  const ws = spawnSync("cat", [join(dir, "pnpm-workspace.yaml")], { encoding: "utf8" }).stdout;
  assert.match(ws, /- "config\/\*"/);
});
