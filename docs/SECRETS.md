# Secrets

Secrets are never committed to git and are not exported into interactive shells.

## Local file

Use this file for machine-local secrets:

```sh
~/.config/dotfiles/secrets.env
```

Keep the file mode at `600` (`400` is also accepted by `secret-run`,
`scripts/doctor.sh`, and bootstrap). Modes with group, other, or owner-execute
permissions are rejected, and bootstrap hardens them to `600`.

## Example variables

- `SERVICE_API_TOKEN`
- `SERVICE_API_KEY`

The repository keeps the variable names in `examples/secrets.env.example` so a future password manager integration can reuse the same interface.

## On-demand use

The file is not sourced by `.zshrc`, so agents and other child processes do not
inherit every token. Inject one variable into one command instead:

```sh
secret-run SERVICE_API_TOKEN -- <command> [args...]
```

`secret-run` is installed from `dot_local/bin/executable_secret-run`. It reads
only the named variable from `~/.config/dotfiles/secrets.env`, rejects files
with group, other, or owner-execute permissions, and passes it via `env` to that
single child process.

## No-secrets accounts

A machine-management account must not hold real secrets. Mark it as secretless
with:

```sh
./scripts/bootstrap.sh --no-secrets
```

This creates `~/.config/dotfiles/secrets-disabled` and skips creating
`~/.config/dotfiles/secrets.env`. While the marker exists, bootstrap will not
create the placeholder file on later runs. It never deletes an existing
`secrets.env`; bootstrap and `scripts/doctor.sh` warn if the marker and a
secrets file both exist.

## Office Git identity (local)

On the office profile, personal `user.name` / `user.email` stay in `~/.gitconfig`.
Company identity is **not** in git. Put it in:

```sh
~/.config/dotfiles/gitconfig.work   # mode 600; see examples/gitconfig.work.example
```

On the office profile, Chezmoi wires it only for repos under
`~/workspace/git/work/` via `includeIf`.

## Notes

- Load secrets through the on-demand helper scripts.
- Do not place secrets in chezmoi templates or checked-in config.
- Do not mount the secrets file or pass `secrets.env` into agent sandboxes.
