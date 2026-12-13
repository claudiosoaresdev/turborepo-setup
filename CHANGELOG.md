# Changelog

Todas as mudanças relevantes deste projeto são registradas aqui.

O formato segue o [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/) e o projeto usa [Versionamento Semântico](https://semver.org/lang/pt-BR/).

## [Unreleased]

## [1.1.0] - 2026-12-13

### Added

- Testes unitários do script e teste ponta a ponta com o `create-turbo` (npm e pnpm) no CI.
- Trava de segurança dentro do `clean-turborepo.sh`: pasta fora do starter, working tree sujo ou histórico com mais de um commit fazem o script sair com 3 sem apagar nada. `--force` para seguir com o ok do usuário.

### Changed

- Commit numa `feature/clean-project` com gitflow opcional: a skill pergunta antes de criar a `develop` num repo novo.

## [1.0.0] - 2026-12-13

### Added

- Primeira versão pública. Antes se chamava `claudiosoaresdev-turborepo-setup` (uso pessoal).
- Script `clean-turborepo.sh` que limpa, reinstala e valida o monorepo.
- Suporte a npm, pnpm, yarn e bun (workspaces no `package.json` ou no `pnpm-workspace.yaml`).
- Commit pelo gitflow numa `feature/clean-project`.
- Manifests de plugin e marketplace do Claude Code (`.claude-plugin/`).
- README com instalação no Claude Code, Codex, Antigravity e claude.ai.
- Validação automática da skill no GitHub Actions.

[Unreleased]: https://github.com/claudiosoaresdev/turborepo-setup/compare/v1.1.0...HEAD
[1.1.0]: https://github.com/claudiosoaresdev/turborepo-setup/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/claudiosoaresdev/turborepo-setup/releases/tag/v1.0.0
