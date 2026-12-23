# devcontainer (uses the project's own config)
function dvc() {
	if [[ ! -f ".devcontainer/devcontainer.json" && ! -f ".devcontainer.json" ]]; then
		echo "No devcontainer config found in $PWD." >&2
		return 1
	fi
	# On macOS Docker runs inside Colima; on Linux the native daemon is used
	if (( $+commands[colima] )) && ! colima status >/dev/null 2>&1; then
		echo "Colima is not running. Starting..."
		colima start
	fi
	devcontainer up --workspace-folder . && \
	devcontainer exec --workspace-folder . sh -c 'exec "${SHELL:-sh}"'
}

# dev layout (Ghostty AppleScript, macOS only)
[[ $OSTYPE == darwin* ]] && function dv() {
  osascript << 'EOF'
tell application "Ghostty"
  set mainTerm to focused terminal of selected tab of front window
  set subTerm to split mainTerm direction right
  input text "claude\n" to mainTerm
  input text "y\n" to subTerm
  tell subTerm to focus
end tell
EOF
}

# yazi
function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
	rm -f -- "$tmp"
}

# kenv wrappers: give a command its keys from the kenv keychain (https://github.com/masaki39/kenv)
# kenv needs the macOS keychain, so on Linux the commands run unwrapped
if (( $+commands[kenv] )); then
  czg() { kenv run CZ_OPENAI_API_KEY -- czg "$@" }
fi

# Monthly maintenance, run by hand: refresh the Brewfile, show outdated packages, clean caches.
# Review and commit the Brewfile diff yourself; upgrades stay manual (`brew upgrade`).
# uv tools are left out of the dump (setup.sh's brew bundle would install them with the latest Python).
# macOS only: on Linux, bump the pinned versions in scripts/install-linux.sh instead.
(( $+commands[brew] )) && function brewup() {
	if ! git -C "$DOTFILES" diff --quiet -- Brewfile || ! git -C "$DOTFILES" diff --cached --quiet -- Brewfile; then
		echo "brewup: Brewfile has uncommitted changes; commit or stash them first" >&2
		return 1
	fi
	local failed=()
	# A failing tap fetch does not stop the dump, so update failures are only reported
	brew update || failed+=("brew update")
	if brew bundle dump --force --no-uv --file="$DOTFILES/Brewfile"; then
		# Show the changed entries themselves: a dropped line may be a lookup failure, not a removal
		git -C "$DOTFILES" --no-pager diff -U0 -- Brewfile | grep -E '^[-+](tap|brew|cask|uv|mas|vscode) '
	else
		failed+=("brew bundle dump")
	fi
	brew outdated
	brew cleanup --prune=all || failed+=("brew cleanup")
	npm cache clean --force || failed+=("npm cache clean")
	uv cache clean || failed+=("uv cache clean")
	pnpm store prune || failed+=("pnpm store prune")
	if (( $#failed )); then
		echo "brewup: failed: ${(j:, :)failed}" >&2
		return 1
	fi
}

# Render a Markdown file in the browser (also bound to `om` in yazi)
(( $+commands[pandoc] )) && mdview() { "$DOTFILES/yazi/mdview.sh" "$@"; }
