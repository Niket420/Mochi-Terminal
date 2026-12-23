# hand zsh back to the user's own settings
ZDOTDIR="$MOCHI_ZDOTDIR"
HISTFILE="$ZDOTDIR/.zsh_history"
[[ -f "$ZDOTDIR/.zshrc" ]] && source "$ZDOTDIR/.zshrc"

# tell the app how each command ended, so the buddy can react
autoload -Uz add-zsh-hook
_mochi_preexec() { _mochi_ran=1 }
_mochi_precmd() {
  local code=$?
  [[ -n $_mochi_ran ]] && printf '\e]133;D;%s\a' $code
  unset _mochi_ran
}
add-zsh-hook preexec _mochi_preexec
add-zsh-hook precmd _mochi_precmd
