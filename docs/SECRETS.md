# Secrets

Secrets are never committed to git.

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

## Office Git identity (local)

On the office profile, personal `user.name` / `user.email` stay in `~/.gitconfig`.
Company identity is **not** in git. Put it in:

```sh
~/.config/dotfiles/gitconfig.work   # mode 600; see examples/gitconfig.work.example
```

Chezmoi wires it only for repos under `~/Workspace/git/company/` via `includeIf`.

## Notes

- Load secrets through the repo's helper scripts.
- Do not place secrets in chezmoi templates or checked-in config.
