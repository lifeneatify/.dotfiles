# AGENTS.md

Guidelines for AI agents working in this public dotfiles repository.

## Public Repository Rules

- This repository is public. Do not add personal or identifying information beyond the existing public identity (GitHub handle, personal email, timezone).
- Do not add private application choices (especially password managers), device names, hostnames, network topology, remote-access setup, account-split details, company/work specifics, or private repository references.
- Do not add private configuration, instructions, examples, comments, test fixtures, or commit messages that reveal private setup details.
- Keep private or machine-specific configuration out of this repository. Put it in the companion private repository or in local state under `~/.config/dotfiles/`.
- Never copy content from a private companion repository into this repository. If a change requires private data, keep the hook generic and place the data on the private side.
- Never commit real secrets, tokens, passwords, API keys, or private keys. `examples/` files may contain variable names and placeholders only.
- Before committing, review the staged diff for privacy leaks and run the verification checks below.

## Repository Workflow (chezmoi)

- Edit source files and templates in this repo (`dot_*`, `*.tmpl`, `scripts/`, `docs/`), not generated targets under `$HOME`.
- Apply changes with `chezmoi apply` (or `chezmoi apply <target>` for a single file).
- Keep repo-only tooling (docs, tests, CI, `AGENTS.md`) out of `$HOME` (enforced by `.chezmoiignore.tmpl` and `tests/no_repo_leak_test.sh`).
- Don't add new secrets, tokens, or private hostnames/IPs to tracked files; keep machine-specific values in `~/.config/dotfiles/`.

## Profiles & Local-Only State

- Profiles (`home`, `office`, `tmp`, `linux`) control values and package sets, not OS detection.
- `gui` is derived from OS only; do not add profile booleans for `hammerspoon`, `karabiner`, or `iterm2`.
- Built-in keyboard layout (`us` | `jis`, default `us`) is local-only via `DOTFILES_KEYBOARD_LAYOUT` or `~/.config/dotfiles/keyboard-layout`; never commit it or map it from hostnames.

## Verification

Run relevant checks before finishing changes:

```sh
shellcheck scripts/*.sh scripts/lib/*.sh tests/*.sh
for f in scripts/*.sh scripts/lib/*.sh tests/*.sh; do bash -n "$f"; done
bash tests/keyboard_layout_test.sh
bash tests/no_repo_leak_test.sh
chezmoi apply --dry-run --destination /tmp/dest
```
