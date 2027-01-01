# dotfiles

Personal, multi-machine dotfiles managed with **[chezmoi](https://www.chezmoi.io/)**.

One repo covers **macOS** (home / office / tmp) and **Linux VPS** (CLI-focused).  
OS decides _what_ to install (GUI vs server); a **profile** decides _values_ (git identity, paths, work aliases) and which extra Brew packages to pull.

| Layer                                             | Controls                                                                             |
| ------------------------------------------------- | ------------------------------------------------------------------------------------ |
| **OS**                                            | GUI apps (Hammerspoon, Karabiner, iTerm2), Brew vs apt, macos defaults               |
| **Profile** (`home` / `office` / `tmp` / `linux`) | git name/email, workspace paths, optional office shell fragment, Brewfile extras |

Secrets never live in git. Shell stack: **zsh + antidote + starship + zoxide + fzf + mise** (Node 26, Python 3.12) + **pnpm**.

---

## Quick start (new machine)

1. Install [chezmoi](https://www.chezmoi.io/install/) (and Homebrew on Mac).
2. **Clone anywhere** (the example uses the personal layout; do **not** apply yet):

```sh
git clone git@github.com:<user>/dotfiles.git ~/.dotfiles
```

3. **Point chezmoi at the checkout.** The config template emits `sourceDir`, so
   one init is enough:

```sh
chezmoi init --source ~/.dotfiles
# verify
chezmoi source-path
```

4. **Pick a profile** (`home` | `office` | `tmp` | `linux`; default on macOS is
   `home`). You can pass it to bootstrap, or set it before the first apply:

```sh
cd ~/.dotfiles
./scripts/bootstrap.sh --profile home --apply
# or pre-set manually:
mkdir -p ~/.config/dotfiles
echo home > ~/.config/dotfiles/profile
```

5. Bootstrap + apply (if not already done above):

```sh
cd ~/.dotfiles
./scripts/bootstrap.sh --apply   # init config, show diff, then apply
./scripts/doctor.sh
```

Bootstrap will:

- Ask for the profile on first run, or accept `--profile home|office|tmp|linux`,
  and store it in `~/.config/dotfiles/profile`
- Run `chezmoi init` to render the config template for the selected profile when
  `chezmoi source-path` points at this checkout; refuses to replace a different
  `sourceDir` unless `DOTFILES_ALLOW_SOURCE_OVERRIDE=1`
- The checkout **is** `~/.dotfiles` (not a symlink into `~/workspace`)
- Ask for the built-in keyboard layout on macOS (default `us`) and store it in
  `~/.config/dotfiles/keyboard-layout`
- Ensure secrets example / antidote (`--no-secrets` skips the secrets file and
  sets `~/.config/dotfiles/secrets-disabled` for machine-management accounts)
- On Linux: install apt packages from `packages/linux.txt`
- On apply (darwin): run Brewfile install via chezmoi `run_onchange` (**fail-soft**), including the shared casks

Agent skills and the magpie CLI are not part of this setup. They live in a separate repo, cloned to `~/.config/oh-my-agents` (override with `DOTFILES_AI_REPO` / `DOTFILES_AI_DIR`). This is opt-in: run `./scripts/bootstrap.sh --with-agent-config` to clone it, or fast-forward to the latest commit when it is already checked out. This dotfiles repo does not pin that commit. Follow `~/.config/oh-my-agents/README.md` to install magpie, add the skills, turn on RTK, and register the CodeGraph MCP server.

---

## Daily use

### Edit & commit

Always work in the **source** directory (not `$HOME`):

```sh
cd "$(chezmoi source-path)"
# or, after bootstrap:
cd ~/.dotfiles

# edit files, then:
chezmoi apply
git status
git add -p && git commit && git push
```

`~/.zshrc` under `$HOME` is a **generated target**. Change the template / source file, then `chezmoi apply`.

### Switch profile for testing

On a public-only checkout:

```sh
./scripts/bootstrap.sh --profile office --apply
# switch back later:
./scripts/bootstrap.sh --profile home --apply
```

Profile switching is mainly for testing another profile on the same machine.
It updates configs; it does **not** uninstall Brew apps from another profile.
Open a new shell afterwards (or `unset DOTFILES_PROFILE`) so the current shell
drops the old exported value.

To edit the profile file manually instead:

```sh
unset DOTFILES_PROFILE
echo office > ~/.config/dotfiles/profile
chezmoi init --source ~/.dotfiles
chezmoi apply
```

If an overlay source is active (`chezmoi source-path` is not `~/.dotfiles`),
use that overlay's bootstrap or apply script instead; the public bootstrap
intentionally refuses to replace a different `sourceDir`.

### Switch built-in keyboard layout (macOS)

The first bootstrap run asks for the built-in keyboard layout and stores it in
`~/.config/dotfiles/keyboard-layout` (local only, never committed). To change it
later:

```sh
./scripts/bootstrap.sh --keyboard-layout jis --apply
# or directly:
echo jis > ~/.config/dotfiles/keyboard-layout
chezmoi apply
```

`us` swaps `caps_lock` and `left_control` on the built-in keyboard (A-left =
tap Esc / hold Ctrl, bottom-left = Caps Lock). `jis` keeps the physical keys
unswapped and applies the common JIS mappings (`backslash`, `international1`,
`international3`, `japanese_eisuu`, `japanese_kana`, `right_command`).
External keyboards are configured per device in `private_karabiner.json.tmpl`.

### Secrets

```sh
cp "$(chezmoi source-path)/examples/secrets.env.example" ~/.config/dotfiles/secrets.env
chmod 600 ~/.config/dotfiles/secrets.env
# edit tokens; inject one per command with:
secret-run SERVICE_API_TOKEN -- <command>
```

Secrets are not exported at shell start, so agents and child processes do not inherit them. See [docs/SECRETS.md](docs/SECRETS.md). A password manager can replace the helper later without changing variable names.

### Health check

```sh
cd "$(chezmoi source-path)"
./scripts/doctor.sh
```

### macOS defaults (optional, explicit)

```sh
./scripts/macos-defaults.sh
```

Not run on every `chezmoi apply` — run when you want a reset of trackpad/Dock/Finder/etc.

---

## What you get

### Cross-platform

- **zsh** with antidote plugins (`zsh-completions`, `zsh-autosuggestions`, `zsh-syntax-highlighting`)
- **starship** prompt, **zoxide**, **fzf**
- **mise** tool versions (`node` 26, `python` 3.12) + **pnpm**-first JS workflow
- **git** (templated identity), **tmux**, **Neovim** (LazyVim config)

### macOS only (`gui`)

- iTerm2 (v2.0; Ghostty after migration), Karabiner-Elements, Hammerspoon
- Hammerspoon **private** launcher/hotkeys vary by profile (`home` vs `office` vs `tmp`)
- Surfingkeys config at `~/.surfingkeys.js` (load it from the extension options)
- Split Brewfiles (see below)

### Linux VPS

- Minimal apt list (`packages/linux.txt`)
- No GUI packages; profile defaults to `linux`

---

## Packages (Brew)

| File              | Role                                                |
| ----------------- | --------------------------------------------------- |
| `Brewfile`        | Shared CLI + shared GUI casks                       |
| `Brewfile.home`   | Personal-only apps (may be restricted on managed devices) |
| `Brewfile.office` | Public-safe extras; org-specific packages stay in private |
| `Brewfile.tmp`    | Optional scratch extras                             |

Installed by `run_onchange_after_brewfile.sh.tmpl` when Brewfile(s) change. Failures are **fail-soft** (warn, don’t abort the whole apply). The script sets `HOMEBREW_NO_AUTO_UPDATE=1` and skips installation when the Homebrew prefix is not writable (for example a standard user whose Homebrew is owned by an administrator).

---

## Repository layout (source)

```text
.chezmoi.yaml.tmpl          # profile + gui computation
.chezmoidata/profiles/      # home | office | tmp | linux values
Brewfile*                   # package sets
LICENSE                     # MIT + No Capture License (repo-only, not deployed)
dot_*                       # chezmoi-managed home files
dot_config/                 # ~/.config/... (nvim, mise, iTerm2, …)
dot_local/bin/executable_secret-run  # on-demand secret injection helper (renders to ~/.local/bin/secret-run)
dot_hammerspoon/            # ~/.hammerspoon (darwin)
scripts/
  bootstrap.sh
  doctor.sh
  macos-defaults.sh
  install-chezmoi.sh
  install-starship.sh
  lib/download.sh
  lib/keyboard.sh
  lib/os.sh
  lib/profile.sh
examples/secrets.env.example
packages/linux.txt
docs/                       # PROFILES, SECRETS, ALIASES
```

More detail: [docs/PROFILES.md](docs/PROFILES.md) · [docs/SECRETS.md](docs/SECRETS.md) · [docs/ALIASES.md](docs/ALIASES.md)

---

## Cutover from the legacy tree

1. Keep the old tree as `~/.dotfiles-legacy` (read-only during cutover).
2. Clone the new repo at `~/.dotfiles`; do **not** apply yet.
3. `echo <profile> > ~/.config/dotfiles/profile` once `~/.config` is a real directory.
4. `./scripts/bootstrap.sh --apply` then `./scripts/doctor.sh`.
5. Confirm `~/.dotfiles` is the checkout and `chezmoi source-path` prints that directory.
6. Only after shell / editor / git / GUI look good, retire the legacy tree.

---

## Design notes

- **Explicit `sourceDir`** (written by the config template, consumed via `chezmoi init`) keeps the working checkout at `~/.dotfiles`.
- **Hostname is optional**; prefer the local profile file.
- Non-goals: Alpine/RPM package paths, committing secrets, full parity with every legacy alias/app.

---

## License / privacy

Licensed under **MIT + No Capture License (`MITNC-1.1`)** — see [LICENSE](LICENSE).
Do not commit secrets or machine-local state; keep private values in
`~/.config/dotfiles/`. Review profile-gated files for office proxy URLs and
work aliases before publishing.
