# dotfiles

One development environment for every machine: macOS at home, Windows + WSL
at work, Omarchy (Arch) maybe next. Everything is driven by **mise** — tools and
dotfiles from one file:
[`.config/mise/config.toml`](../.config/mise/config.toml).

**Stack**: Herdr.app · zsh + starship ·
Neovim 0.12 (native `vim.pack` + LSP, blink.cmp, mini.nvim, snacks.nvim) ·
mise for every tool.

## How it works

- This repo is cloned to `~/github/erlorenz/dotfiles` (set as `dotfiles.root`). `~/.config/mise` is a symlink into it,
  so mise's own config is versioned too.
- `[dotfiles]` in that config lists what gets linked where. Live files are
  **symlinks into the repo**: editing `~/.config/nvim/...` edits the repo.
  Nothing to copy back, nothing to drift.
- Per-OS differences: `variants = [{ os = "macos" | "linux" | "unix" }]` on an
  entry, or a runtime `if [[ $OSTYPE == darwin* ]]` in shell files.

## Daily workflow

```sh
dots st            # git status in the repo
dotsync            # commit everything + push
dotpull            # on the other machine: pull + mise dot apply
mise dot status    # are all links in place?
```

A yellow one-liner appears in new shells (max once/hour) if anything is
uncommitted or unpushed — that's the reminder to `dotsync`.

## New machine

**macOS**

```sh
xcode-select --install
# install Homebrew: https://brew.sh  (Homebrew is the Mac's apt; it comes first)
brew install mise
mise bootstrap --from https://github.com/erlorenz/dotfiles.git \
  --from-dir ~/github/erlorenz/dotfiles --config-dir .config/mise
gh auth login
```

**WSL / Ubuntu**

```sh
sudo apt update && sudo apt install -y git curl zsh build-essential unzip \
  libssl-dev libyaml-dev zlib1g-dev libicu-dev
curl https://mise.run | sh && export PATH="$HOME/.local/bin:$PATH"
mise bootstrap --from https://github.com/erlorenz/dotfiles.git \
  --from-dir ~/github/erlorenz/dotfiles --config-dir .config/mise
gh auth login
```

**Omarchy / Arch**

```sh
sudo pacman -S --needed git zsh base-devel unzip libyaml openssl mise
# Omarchy ships its own nvim/starship/lazygit configs — move them aside if `mise dot apply` reports conflicts
mise bootstrap --from https://github.com/erlorenz/dotfiles.git \
  --from-dir ~/github/erlorenz/dotfiles --config-dir .config/mise
gh auth login
```

Bootstrap links dotfiles, installs every mise tool, then runs the `bootstrap` task (repo git identity + `hk`/`gitleaks` hook, zsh plugins, first neovim boot with
plugin versions from `nvim-pack-lock.json`). Safe to re-run any time. Then
`chsh -s "$(command -v zsh)"` once.

Git identity is per machine and never in this repo:

```sh
git config --file ~/.gitconfig user.name  "Your Name"
git config --file ~/.gitconfig user.email "you@example.com"
```

Work machine: see [WORK-SETUP.md](WORK-SETUP.md).

## Where things go (the rules)

| Thing | Where | Why |
|---|---|---|
| Runtimes, CLI tools, LSP servers | `[tools]` in global mise config | identical everywhere; LSPs on PATH serve nvim *and* agents |
| GUI apps, system libs, services | brew / winget / apt / pacman, by hand | mise can't, or OS integration matters |
| Tools a project depends on (linters, codegen, deploy CLIs, hk) | that repo's `mise.toml` | pinned per repo, same in CI |
| Machine-only shell config | `~/.config/zsh/local.zsh` | sourced if present, never tracked |
| Native installers (`curl \| sh`) | only when nothing else ships it | they drift and self-update |

## Neovim

Native first: `vim.pack`, `vim.lsp.enable`, treesitter highlighting, `gc`
commenting, `:Undotree`, `:DiffTool`, `:restart`, and the ui2 message UI are
all built in. Plugins fill real gaps only: blink.cmp (completion),
mini.nvim (pairs, surround, ai, diff, files, clue, statusline, icons),
snacks.nvim (picker, lazygit, indent, bigfile, input). LSP servers
come from mise, not Mason.

## Herdr.app keys

`~/.config/herdr-app/keys.json` (macOS only) is Herdr's Mac defaults with
the Windows/Linux shortcuts merged in, so the same `ctrl-shift-*` / `alt-*`
muscle memory works on every machine. Other OSes use Herdr's own defaults.
