# Shared login environment; also loaded by non-login interactive shells.
typeset -U path PATH
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi
path=("$HOME/.local/bin" "$HOME/.npm-global/bin" $path)
