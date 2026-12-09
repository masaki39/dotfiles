alias ze="$EDITOR $HOME/.zshrc"
alias zs='exec zsh'
alias dot='cd "$DOTFILES"'
alias ls='eza --icons --group-directories-first'
alias lt='eza --icons --group-directories-first --git-ignore -DTL 3'
alias gr='cd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)"'
alias gl="lazygit"
alias dstop='docker stop $(docker ps -q)'
alias drm='docker rm $(docker ps -aq)'
alias p='nvim "/tmp/prompt_$(date +%Y%m%d%H%M%S).md" -c startinsert -c "autocmd VimLeave * silent! %y +"'
alias ghi='gh search issues --owner @me --state open'
alias ghp='gh search prs --owner @me --state open'
alias cl='claude'
alias n='nvim'

# macOS only
if [[ $OSTYPE == darwin* ]]; then
  alias kb='(cd "$DOTFILES/karabiner" && pnpm build)'
  alias nosleep="sudo pmset -a disablesleep 1"
  alias oksleep="sudo pmset -a disablesleep 0"
  alias oo='open -a Obsidian'
fi

# expand alias on enter (must be after plugins)
expand-alias-and-accept-line() {
  local words=(${(z)BUFFER})
  if [[ -n ${aliases[$words[1]]} ]]; then
    # Keep the leading space (so HIST_IGNORE_SPACE applies)
    local lead=${BUFFER%%[^[:space:]]*}
    local rest=${BUFFER#$lead}
    BUFFER="${lead}${aliases[$words[1]]}${rest#${words[1]}}"
    CURSOR=$#BUFFER
  fi
  zle .accept-line
}
zle -N accept-line expand-alias-and-accept-line
