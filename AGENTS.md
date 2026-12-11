# macOS dotfiles

## Dotbot and shell

- Mirror `~/` in the repo. Map links in `install.conf.yaml` without replacing existing files or symlinks.
- Leave `~/.zshrc.local` and `~/.gitconfig.local` unmanaged.
- Keep shell dependency installs idempotent.

## Neovim

- Prefer Neovim 0.12 built-ins and simple Lua.
- For Lua edits, run `stylua --check .config/nvim` from the repo root (Mason binary: `~/.local/share/nvim/mason/bin/stylua`).

## Maintenance

- Keep test files in `/tmp` and remove them afterward.
- [README.md](README.md): keep installation and keymap notes concise; update for managed-file or keymap changes.
