# AGENTS.md

Minimal macOS dotfiles managed with Dotbot. See `README.md` for installation and keymaps.

## Conventions

- Keep the repository root aligned with `~/` and map managed paths in `install.conf.yaml` without forcing existing files.
- Keep `~/.zshrc.local` and `~/.gitconfig.local` unmanaged; keep shell dependency installation idempotent.
- Prefer Neovim 0.12 built-ins and straightforward configuration. Check Lua with `stylua --check .config/nvim` (Mason installs StyLua under `~/.local/share/nvim/mason/bin`).
- Keep test files out of the repo; run temporary checks in `/tmp` and clean them up.
- Keep `README.md` concise and updated when changing managed files or keymaps.
