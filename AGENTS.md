# AGENTS.md

This repository is a complete development environment for macOS (Apple Silicon), and its CLI part also
runs on Linux (x86_64/aarch64, e.g. a container VM). When an agent is given this URL
(`https://github.com/masaki39/dotfiles`), it reproduces the environment as follows.

On Linux there is no Homebrew: `scripts/install-linux.sh` (called by `setup.sh`) installs pinned release
builds of the CLI tools into `~/.local` without root, and the macOS-only parts (casks, Hammerspoon,
Karabiner, jinrai, `defaults`) are skipped.

## Reproduction steps

1. **Check prerequisites**
   - Linux: a glibc-based distribution (Debian/Ubuntu-like; not Alpine) with `curl tar unzip git zsh` installed;
     skip the Homebrew bullets below. `setup.sh` makes zsh the login shell when it runs as root or with passwordless sudo.
   - macOS: `uname -sm` must print `Darwin arm64` (Homebrew is assumed to live in `/opt/homebrew`).
   - If `brew` is missing, installing Homebrew needs the sudo password. If `sudo -n true` fails,
     the agent cannot install it, so ask the user to run this in their own terminal
     (it also installs the Command Line Tools):
     ```sh
     /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
     ```
2. **Fetch** (git comes with the Command Line Tools; follow the ghq layout)
   ```sh
   git clone https://github.com/masaki39/dotfiles ~/ghq/github.com/masaki39/dotfiles
   ```
3. **Set up** (idempotent; if it fails midway, fix the cause and run it again)
   ```sh
   bash ~/ghq/github.com/masaki39/dotfiles/setup.sh
   ```
   - Existing real files are moved to `<name>.bak.<timestamp>` before being replaced by links.
   - Some casks (Karabiner, Google Japanese Input, Microsoft Office, etc.) ask for sudo through a pkg
     installer. If one fails, ask the user to run `brew install --cask <name>` for it, then re-run.
4. **Verify** (it changes no config or links)
   ```sh
   bash ~/ghq/github.com/masaki39/dotfiles/scripts/verify.sh
   ```
   It passes if it exits 0. Each check prints `ok` or `FAIL`.

## Manual steps for the user

An agent cannot finish these. When done, hand the user this list.

- [ ] SSH key: `ssh-keygen -t ed25519` → `gh auth login -p ssh` (browser auth); nothing else is needed.
      `.gitconfig` fetches over HTTPS and rewrites only pushes to `https://github.com/` to SSH (`pushInsteadOf`),
      so pushing fails until the SSH key is registered. HTTPS fetches of private repos go through the gh
      credential helper committed in `.gitconfig`, which works once `gh auth login` is done.
- [ ] On Linux, only the SSH key, secrets and machine-specific items apply (kenv needs the macOS keychain,
      so pass keys per command another way). Open a new zsh (or `exec zsh -l`) to load the config; if `setup.sh`
      could not change the login shell, run `chsh -s "$(command -v zsh)"`.
- [ ] Accessibility permission: Hammerspoon, Karabiner-Elements, Homerow, Ghostty
- [ ] Karabiner-Elements: approve the driver extension (System Settings → General → Login Items & Extensions →
      Driver Extensions) and grant Input Monitoring to `karabiner_grabber` and `karabiner_observer`
- [ ] Add Google Japanese Input as an input source
- [ ] Secrets: run `kenv init` (choose a keychain password), then register the keys used by the wrappers in `zsh/functions.zsh` with `kenv set <KEY>` (the user types the values; agents never guess or generate them)
- [ ] Machine-specific settings: `cp zsh/local.zsh.example zsh/local.zsh` and fill it in (only if needed)

## Machine-specific values

- Never hard-code the repository location. Shell code uses `$DOTFILES` (`.zshenv` derives it from its own
  link target); scripts derive it from their own location.
- Secrets live in a dedicated macOS keychain managed by `kenv`. Never write them to files or commit them,
  and never export them globally; pass them per command (`kenv run`, or a wrapper in `zsh/functions.zsh`).
- Non-secret machine-specific values go in `zsh/local.zsh` (gitignored). This is a public repository, so never commit real paths.

## When changing things

- When adding a new config directory, add it to both the `link` calls in `setup.sh` and the link checks in `scripts/verify.sh`
  (inside the macOS-only blocks if it is a macOS-only app).
- When adding a CLI tool to the `Brewfile` that the shell config relies on, also add it to `scripts/install-linux.sh`.
  Guard macOS-only shell code with `[[ $OSTYPE == darwin* ]]` or a command check.
- Nothing runs on a schedule. Monthly maintenance is the manual `brewup` function (`zsh/functions.zsh`):
  it refreshes the `Brewfile`, lists outdated packages and cleans caches; commit the `Brewfile` diff by hand.
  On Linux, bump the pinned versions in `scripts/install-linux.sh` and re-run it.
- CI only runs shellcheck; `setup.sh` and `scripts/verify.sh` are checked on a real machine.
- Claude Code writes back to `claude/settings.json` at runtime, so the working tree may be dirty.
- Write comments, docs, and messages in English.
