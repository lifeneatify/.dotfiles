# Profiles

Profiles are for values and package sets, not for OS detection.

## Supported profiles

- `home`
- `office`
- `tmp`
- `linux`

## Resolution order

1. `DOTFILES_PROFILE`
2. `~/.config/dotfiles/profile`
3. Default: `home` on darwin, `linux` on linux

## Rules

- On a multi-account home Mac, both accounts use the `home` profile. Account
  role is local state, not a chezmoi profile.
- `gui` is derived from OS only.
- Do not add profile booleans for `hammerspoon`, `karabiner`, or `iterm2`.
- Mac profiles change values and Brewfile extras only.
- Built-in keyboard layout is local-only: `~/.config/dotfiles/keyboard-layout`
  (`us` or `jis`, default `us`), never committed or mapped from hostnames.
- Linux stays minimal and server-oriented.
- `.chezmoidata/hosts.yaml` exists as an optional empty stub for future use; current profile resolution does not depend on it.

## Switching for testing

On a public-only checkout:

```sh
./scripts/bootstrap.sh --profile office --apply
# switch back later:
./scripts/bootstrap.sh --profile home --apply
```

Switching is mainly for testing another profile on the same machine. Existing
Brew apps from the previous profile are not removed. Open a new shell afterwards
(or `unset DOTFILES_PROFILE`) so the current shell drops the old exported value.

To edit the profile file manually instead:

```sh
unset DOTFILES_PROFILE
mkdir -p ~/.config/dotfiles
echo office > ~/.config/dotfiles/profile
chezmoi init --source ~/.dotfiles
chezmoi apply
```

When an overlay source is active (`chezmoi source-path` is not `~/.dotfiles`),
use that overlay's bootstrap or apply script instead.
