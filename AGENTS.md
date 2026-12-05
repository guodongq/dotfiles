# AGENTS.md

Minimal macOS dotfiles (zsh, Git, tmux, Neovim 0.12+) managed with chezmoi (`.chezmoiroot` points to `home/`). See `README.md` for common commands, naming rules, and keymaps.

## Commands

- `chezmoi diff` / `chezmoi apply` — preview and apply dotfiles
- `stylua --check home/dot_config/nvim` — check Lua formatting (`~/.local/share/nvim/mason/bin/stylua` if not on `PATH`)

## Conventions

- **Simplicity**: prefer Neovim 0.12 built-ins and straightforward config over extra plugins or abstractions.
- **chezmoi**: keep managed files under `home/` using only simple prefixes (`dot_`, `run_once_`), keep `~/.zshrc.local` and `~/.gitconfig.local` unmanaged, and keep `run_once_install-omz.sh` idempotent.
- **Formatting**: follow `.stylua.toml` for Lua.
- **Testing**: keep the repo free of test files; run temporary checks in `/tmp` and clean them up afterward.
- **Docs**: keep `README.md` concise and updated when changing managed files or keymaps.
