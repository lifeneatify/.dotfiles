# Secrets

Secrets are never committed to git and are not exported into interactive shells.

## Local file

Use this file for machine-local secrets:

```sh
~/.config/dotfiles/secrets.env
```

Keep the file mode at `600`.

## Example variables

- `JIRA_API_TOKEN`
- `CONFLUENCE_API_TOKEN`
- `RAKUTEN_AI_API_KEY`

The repository keeps the variable names in `examples/secrets.env.example` so future Bitwarden wiring can reuse the same interface.

## On-demand use

The file is not sourced by `.zshrc`, so agents and other child processes do not
inherit every token. Inject one variable into one command instead:

```sh
secret-run JIRA_API_TOKEN -- <command> [args...]
```

`secret-run` is installed from `dot_local/bin/executable_secret-run`. It reads
only the named variable from `~/.config/dotfiles/secrets.env` and passes it via
`env` to that single child process.

## Office Git identity (local)

On the office profile, personal `user.name` / `user.email` stay in `~/.gitconfig`.
Company identity is **not** in git. Put it in:

```sh
~/.config/dotfiles/gitconfig.work   # mode 600; see examples/gitconfig.work.example
```

Chezmoi wires it only for repos under `~/Workspace/git/company/` via `includeIf`.

## Notes

- Load secrets through the on-demand helper scripts.
- Do not place secrets in chezmoi templates or checked-in config.
- Do not mount the secrets file or pass `secrets.env` into agent sandboxes.
