#!/bin/sh
set -eu

omz="$HOME/.oh-my-zsh"
[ -d "$omz" ] || git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$omz"

plugins="${ZSH_CUSTOM:-$omz/custom}/plugins"
mkdir -p "$plugins"
for p in zsh-completions zsh-autosuggestions zsh-syntax-highlighting; do
  [ -d "$plugins/$p" ] || git clone --depth=1 "https://github.com/zsh-users/$p.git" "$plugins/$p"
done
