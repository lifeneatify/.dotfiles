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

- `gui` is derived from OS only.
- Do not add profile booleans for `hammerspoon`, `karabiner`, or `iterm2`.
- Mac profiles change values and Brewfile extras only.
- Built-in keyboard layout is local-only: `~/.config/dotfiles/keyboard-layout`
  (`us` or `jis`, default `us`), never committed or mapped from hostnames.
- Linux stays minimal and server-oriented.
- `.chezmoidata/hosts.yaml` exists as an optional empty stub for future use; current profile resolution does not depend on it.

## Daily switch

```sh
mkdir -p ~/.config/dotfiles
echo office > ~/.config/dotfiles/profile
chezmoi apply
```

## One-off override

```sh
DOTFILES_PROFILE=tmp chezmoi apply
```
