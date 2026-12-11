# Alias audit

This is the locked v1 audit outcome from the design spec. Keep the "port" rows as shared/core candidates and move items only if they are still useful.

## Port (keep in v1 core or shared)

| Alias / group                                        | Reason                                               |
| ---------------------------------------------------- | ---------------------------------------------------- |
| `..` … `.....`, `.1`–`.3`                            | navigation (trim to 3 levels max)                    |
| `:q` / `q` / `ex` / `z`→exit                         | habit (keep 1–2, not all four)                       |
| `b`/`bi`/`bs` brew helpers                           | daily (drop obsolete `brew cask` / `bc` / `cask`)    |
| `c`, `cp -iv`, `mv -v`, `rm -vi`                     | safety/UX                                            |
| `gcl`, `gco`, `gd`, `gt`, `gpl`, `gps`, … modern git | keep; prefer omitting oh-my-zsh duplicates carefully |
| `nv`/`v` → nvim                                      | editor                                               |
| `tx*` tmux                                           | daily                                                |
| `t`/`t2`/`t3`/`tl` tree                              | daily                                                |
| `o` open, `cs` cursor, `oc` opencode                 | current tools                                        |
| `prd`/`prt` pnpm scripts                             | keep                                                 |
| `pnpm`-first helpers (`pi`, `pa`, …) if desired      | optional short aliases                               |
| `wm*` workmux                                        | if still used                                        |
| `w`/`ws` workspace cd                                | templated path per profile                           |
| `sha`, `untar`, `wget -c`, `lns`, `todo`/`fixme`     | small utilities                                      |
| global `G`/`L`                                       | keep                                                 |

## Office profile only

| Alias                   | Reason                                             |
| ----------------------- | -------------------------------------------------- |
| `cg`                    | Playwright codegen via `DOTFILES_PLAYWRIGHT_PROXY` |
| CA / proxy exports      | set via `DOTFILES_*` environment variables         |
| Playwright work helpers | office fragment; no hosts in the repo              |

## Do not port (delete)

| Alias / group                                        | Reason                                         |
| ---------------------------------------------------- | ---------------------------------------------- |
| `a`=atom                                             | dead                                           |
| `bc`/`cask`/`bci` old cask UX                        | obsolete                                       |
| `dm`/`dme`/`dom`/`dome` docker-machine               | dead                                           |
| `gbi`/`gbs` gitbook                                  | unused era                                     |
| `gn`/`gnt`/`gns` grunt                               | dead                                           |
| `h`/`hd`/`hg`/`hn`/`hs` hexo                         | dead                                           |
| `yd`=youtube-dl                                      | dead → use yt-dlp only if needed later         |
| `ai`/`auu` apt on all machines                       | linux fragment only if wanted; not on Mac zsh  |
| `rn`/`rp`/`tn`/`tp` php7.2/nginx                     | ancient VPS; don’t port unless new need        |
| `mc` mycli placeholder                               | junk                                           |
| `npm`=`pnpm`                                         | do not; use real `pnpm` only (user: no npm)    |
| `ni`/`nid`/`nis` npm install --save                  | drop; use `pnpm add` / `pnpm add -D`           |
| `vv` vimrc / old vim-centric edit aliases            | nvim era; keep `vz`→`$EDITOR` config if useful |
| `greset`/`resetgit`                                  | dangerous footgun                              |
| Duplicate `gcl1`, duplicate `ls` Mac+Linux overwrite | fix with OS-aware single definition            |
| Commented meteor/vagrant                             | already dead                                   |

## Notes

Outcome of this audit is copied from the spec at implement time; move rows between keep and drop only if the current repo actually uses them.
