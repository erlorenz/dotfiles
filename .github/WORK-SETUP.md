# Work machine setup (Windows + WSL)

Everything lives in the WSL filesystem. Total setup is
~10 minutes, most of it downloads.

## 1. Windows side (once)

```powershell
# In PowerShell:
wsl --install -d Ubuntu        # if WSL isn't set up yet
wsl -l                         # note the distro name for step 3
```

## 2. WSL side

```sh
sudo apt update && sudo apt install -y git curl zsh build-essential unzip \
  libssl-dev libyaml-dev zlib1g-dev libicu-dev
curl https://mise.run | sh && export PATH="$HOME/.local/bin:$PATH"

# repo is public: clone over HTTPS, no keys needed
mise bootstrap --from https://github.com/erlorenz/dotfiles.git \
  --from-dir ~/github/erlorenz/dotfiles --config-dir .config/mise
chsh -s "$(command -v zsh)"

# then authenticate for pushing (gh comes from mise):
gh auth login
```

WSL-only shell bits (`explorer`, `pbcopy`/`pbpaste`, `BROWSER=wslview`) switch
on automatically via `$WSL_DISTRO_NAME` in `.zshrc`. `wslview` comes from
`sudo apt install -y wslu`.

Removed, restore if something breaks: the old WSL setup exported
`CHROME_PATH=/usr/bin/google-chrome` in `.zshenv`. Nobody remembered what
needed it (headless-browser tools such as Lighthouse or Puppeteer read it).
If one of those can't find Chrome, put the export back in `.zshenv` (not
`local.zsh`, which non-interactive shells never read).

## 3. Terminal

Use Herdr.app on Windows: Settings → Machines → **This computer** → pick the
WSL distro, then restart the app. Every pane opens in WSL, and the keys match
the Mac (same Windows/Linux shortcut set).

## 4. Verify

- new pane is a zsh prompt in WSL with the starship prompt
- `nvim` → tokyonight, `<Space>f` picks files, Ctrl+Space completes in code
- `dotsync` pushes; at home `dotpull` picks it up

## 1Password SSH agent in WSL (set up when first needed)

Skip 1Password's official suggestion (aliasing `ssh` → `ssh.exe`): tools
that don't shell out to an `ssh` binary — kamal (Ruby net-ssh), some rsync/
scp wrappers — never see the Windows agent and silently fail. The bridge
below gives WSL a real `$SSH_AUTH_SOCK`, so *everything* works: one-time
setup, invisible afterwards, keys stay in 1Password with Windows Hello.

1. **Windows**: 1Password → Settings → Developer → enable **SSH agent**.
2. **Windows**: install npiperelay and make sure it's on the Windows PATH
   (`winget install albertony.npiperelay` or scoop/choco).
3. **WSL**: `sudo apt install -y socat` (systemd is on by default in
   current Ubuntu WSL; if not, add `[boot] systemd=true` to /etc/wsl.conf).
4. **WSL**: create `~/.config/systemd/user/1password-agent.service`:

   ```ini
   [Unit]
   Description=Bridge Windows 1Password SSH agent into WSL

   [Service]
   ExecStartPre=/bin/rm -f %t/1password-agent.sock
   ExecStart=/usr/bin/socat UNIX-LISTEN:%t/1password-agent.sock,fork \
     EXEC:"npiperelay.exe -ei -s //./pipe/openssh-ssh-agent",nofork
   Restart=always

   [Install]
   WantedBy=default.target
   ```

   Then: `systemctl --user enable --now 1password-agent`
5. **WSL**: `.zshenv` detects `$XDG_RUNTIME_DIR/1password-agent.sock`
   automatically (for both interactive and non-interactive shells) once the
   service is running — just open a new shell.

Verify with `ssh-add -l` (should list your 1Password keys and trigger a
Windows Hello prompt). If this ever feels like too much, the pragmatic
fallback is a plain Linux keypair generated in WSL — less elegant, zero
moving parts.

## GitHub auth

`gh auth login` **per machine** — tokens live in the OS keyring on mac and
in `~/.config/gh/hosts.yml` (mode 600) on WSL. Never tracked in dotfiles
(public repo). Git pushes already route through gh via the credential
helper in `~/.config/git/config`.

## SSH dev box (future)

Same as WSL steps minus everything Windows: apt prereqs → mise → bootstrap.
Terminal stays local (Herdr on the machine in front of you); the box just
needs the shell/editor/tools, which is exactly what bootstrap installs.
