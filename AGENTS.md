# AGENTS.md

Personal dotfiles for macOS, Windows + WSL, and Linux (Omarchy), managed by
mise. Read `.github/README.md` for the full picture.

## ⚠️ This is a PUBLIC repository

Everything committed here is visible to the world and stays in git history
forever, even after deletion. **Before every commit, check the staged diff for
secrets and sensitive information.** If anything is in doubt, stop and ask.

Never commit:

- Tokens, API keys, passwords, session cookies, OAuth/refresh tokens
  (e.g. `~/.config/gh/hosts.yml`, `.env` files, `*.pem`, `*_token`)
- Private keys of any kind: SSH (`~/.ssh/`), age/sops (`~/.config/sops/age/keys.txt`),
  GPG, TLS
- 1Password state or identifiers: `~/.config/op/`, account IDs, device IDs,
  vault names, item names (`~/.config/1Password/ssh/agent.toml` stays local
  unless the owner says otherwise)
- Personal data: email addresses, phone numbers, home/work addresses,
  employer or client names, internal hostnames, IPs, URLs of private services
- Machine-specific state: shell history, caches, sockets, logs, `*.local.*`
  files, `~/.config/zsh/local.zsh`

Before committing, run at least:

```sh
git diff --cached | grep -inE 'token|secret|passw|api[_-]?key|bearer|private key|BEGIN .*KEY|ghp_|gho_|sk-|@[a-z0-9-]+\.[a-z]{2,}'
```

and read every hit. Secrets that a config needs belong in 1Password or sops
(encrypted), referenced at runtime, never inline. Machine-only settings go in
`~/.config/zsh/local.zsh` (sourced if present, never tracked).

Git identity (name, email) lives in `~/.gitconfig` on each machine, never in
`.config/git/config`. Commits to this repo use the GitHub no-reply address
(set in this clone's `.git/config`), so no real email lands in history.

If a secret is ever committed: do not just delete it in a new commit. Tell the
owner immediately: the secret must be rotated, and history rewritten.

## How the repo works

- Lives at `~/github/erlorenz/dotfiles` (`dotfiles.root` in the mise config).
- `.config/mise/config.toml` is the global mise config (`~/.config/mise` is a
  symlink to it). It holds `[tools]`, `[dotfiles]` (what gets linked where),
  and the `bootstrap` task.
- Files sit at their home-relative path (`.config/nvim/...` → `~/.config/nvim`).
  Live files are symlinks into this repo, so editing them edits the repo.
- Add a file: `mise dot add <path>` (or copy it in and add a `[dotfiles]`
  entry), then `mise dot apply` and `mise dot status`.
- Per-OS: `variants = [{ os = "macos" | "linux" | "unix" }]` on an entry, or a
  runtime `$OSTYPE` / `$WSL_DISTRO_NAME` check in shell files.
- Project-specific tools never go in the global mise config; they're pinned
  in each project's `mise.toml`.
