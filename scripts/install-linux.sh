#!/bin/bash
# Linux counterpart of `brew bundle` (called by setup.sh): installs the CLI tools the dotfiles use
# from upstream release archives into ~/.local, without root.
# Release builds target glibc (Debian/Ubuntu-like distributions); musl-based ones such as Alpine are not supported.
# Homebrew is not used on Linux: it refuses to run as root, and on container-like machines only the
# home directory may persist. Versions are pinned below; bump them by hand.
# Idempotent: each tool is extracted to ~/.local/opt/<name>-<version> once, older versions are removed,
# and its commands are linked into ~/.local/bin.
set -euo pipefail
# Let failures inside $(fetch ...) abort the script instead of leaving a broken install behind
shopt -s inherit_errexit

for cmd in curl tar unzip git zsh; do
  command -v "$cmd" >/dev/null || {
    echo "install-linux.sh: $cmd is required (e.g. apt-get install -y curl tar unzip git zsh)" >&2
    exit 1
  }
done

case "$(uname -m)" in
  x86_64)        ARCH=x86_64  GOARCH=amd64 NVARCH=x86_64 PNARCH=x64 ;;
  aarch64|arm64) ARCH=aarch64 GOARCH=arm64 NVARCH=arm64  PNARCH=arm64 ;;
  *) echo "install-linux.sh: unsupported architecture $(uname -m)" >&2; exit 1 ;;
esac

OPT="$HOME/.local/opt"
BIN="$HOME/.local/bin"
SHARE="$HOME/.local/share"
mkdir -p "$OPT" "$BIN" "$SHARE"

# Extract an archive once to $OPT/<name>-<version> (a single top-level directory is flattened)
# and remove other versions of it. Prints the extracted directory.
fetch() {
  local name=$1 version=$2 url=$3 dest="$OPT/$1-$2" tmp
  if [ ! -d "$dest" ]; then
    echo "Installing $name $version..." >&2
    # Extract next to the destination (same filesystem), not in /tmp
    tmp=$(mktemp -d "$OPT/.tmp.XXXXXX")
    # Do not leave a partial extraction behind if a download or extraction fails
    # (expanded now: $tmp is local and gone by the time the trap runs)
    # shellcheck disable=SC2064
    trap "rm -rf '$tmp'" EXIT
    curl -fsSL "$url" -o "$tmp/archive"
    mkdir "$tmp/x"
    case "$url" in
      *.zip)    unzip -q "$tmp/archive" -d "$tmp/x" ;;
      *.tar.xz) tar -xJf "$tmp/archive" -C "$tmp/x" --no-same-owner ;;
      *)        tar -xzf "$tmp/archive" -C "$tmp/x" --no-same-owner ;;
    esac
    local top=("$tmp"/x/*)
    if [ "${#top[@]}" -eq 1 ] && [ -d "${top[0]}" ]; then mv "${top[0]}" "$dest"; else mv "$tmp/x" "$dest"; fi
    rm -rf "$tmp"
    trap - EXIT
    find "$OPT" -mindepth 1 -maxdepth 1 -name "$name-[0-9]*" ! -name "$name-$version" -exec rm -rf {} +
  fi
  echo "$dest"
}

# Link the given commands (the shallowest executable of that name in the archive) into ~/.local/bin
tool() {
  local name=$1 version=$2 url=$3 dir bin path; shift 3
  dir=$(fetch "$name" "$version" "$url")
  for bin in "${@:-$name}"; do
    path=$(find "$dir" -type f -name "$bin" -perm -u+x -printf '%d %p\n' | sort -n | head -1 | cut -d' ' -f2-)
    [ -n "$path" ] || { echo "install-linux.sh: $bin not found in $name $version" >&2; exit 1; }
    ln -sfn "$path" "$BIN/$bin"
  done
}

gh_dl() { echo "https://github.com/$1/releases/download/$2/$3"; }

tool nvim     0.12.7  "$(gh_dl neovim/neovim v0.12.7 "nvim-linux-$NVARCH.tar.gz")"
tool fzf      0.75.0  "$(gh_dl junegunn/fzf v0.75.0 "fzf-0.75.0-linux_$GOARCH.tar.gz")"
tool starship 1.28.0  "$(gh_dl starship/starship v1.28.0 "starship-$ARCH-unknown-linux-musl.tar.gz")"
tool zoxide   0.11.0  "$(gh_dl ajeetdsouza/zoxide v0.11.0 "zoxide-0.11.0-$ARCH-unknown-linux-musl.tar.gz")"
tool eza      0.23.5  "$(gh_dl eza-community/eza v0.23.5 "eza_$ARCH-unknown-linux-gnu.tar.gz")"
tool yazi     26.9.1  "$(gh_dl sxyazi/yazi v26.9.1 "yazi-$ARCH-unknown-linux-gnu.zip")" yazi ya
tool lazygit  0.67.0  "$(gh_dl jesseduffield/lazygit v0.67.0 "lazygit_0.67.0_linux_$NVARCH.tar.gz")"
tool delta    0.23.0  "$(gh_dl dandavison/delta 0.23.0 "delta-0.23.0-$ARCH-unknown-linux-gnu.tar.gz")"
tool uv       0.13.13 "$(gh_dl astral-sh/uv 0.13.13 "uv-$ARCH-unknown-linux-gnu.tar.gz")" uv uvx
tool bat      0.27.0  "$(gh_dl sharkdp/bat v0.27.0 "bat-v0.27.0-$ARCH-unknown-linux-gnu.tar.gz")"
tool fd       10.5.2  "$(gh_dl sharkdp/fd v10.5.2 "fd-v10.5.2-$ARCH-unknown-linux-gnu.tar.gz")"
tool ripgrep  16.0.0  "$(gh_dl BurntSushi/ripgrep 16.0.0 "ripgrep-16.0.0-$ARCH-unknown-linux-gnu.tar.gz")" rg
tool shellcheck 0.12.0 "$(gh_dl koalaman/shellcheck v0.12.0 "shellcheck-v0.12.0.linux.$ARCH.tar.xz")"
tool ghq      1.12.0  "$(gh_dl x-motemen/ghq v1.12.0 "ghq_linux_$GOARCH.zip")"
tool gh       2.106.1 "$(gh_dl cli/cli v2.106.1 "gh_2.106.1_linux_$GOARCH.tar.gz")"
tool pnpm     12.28.0 "$(gh_dl pnpm/pnpm v12.28.0 "pnpm-linux-$PNARCH.tar.gz")"

# Source-only packages: zsh plugins and ghq-fzf (.zshrc looks for them under ~/.local/share)
dir=$(fetch zsh-autosuggestions 0.7.1 https://github.com/zsh-users/zsh-autosuggestions/archive/refs/tags/v0.7.1.tar.gz)
ln -sfn "$dir" "$SHARE/zsh-autosuggestions"
dir=$(fetch zsh-syntax-highlighting 0.8.0 https://github.com/zsh-users/zsh-syntax-highlighting/archive/refs/tags/0.8.0.tar.gz)
ln -sfn "$dir" "$SHARE/zsh-syntax-highlighting"
dir=$(fetch ghq-fzf 0.2.0 https://github.com/masaki39/ghq-fzf/archive/refs/tags/v0.2.0.tar.gz)
ln -sfn "$dir/bin/ghq-fzf" "$BIN/ghq-fzf"
ln -sfn "$dir/share/ghq-fzf" "$SHARE/ghq-fzf"

echo "✓ Linux tools installed in $BIN"
