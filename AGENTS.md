# AGENTS.md

Guidelines for AI agents working in this dotfiles repository.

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
