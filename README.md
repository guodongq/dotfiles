# Dotfiles

Shared zsh, Git, tmux, Neovim and desktop-app configuration for macOS (Apple
Silicon / Intel) and WSL (Ubuntu). Machine-specific settings stay out of Git.

## Install

Prerequisites: Git, Python 3 and zsh (`xcode-select --install` on macOS;
`sudo apt update && sudo apt install git python3 zsh build-essential curl unzip`
on WSL/Ubuntu).

```sh
git clone https://github.com/guodongq/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
./install
```

`./install` runs [Dotbot](https://github.com/anishathalye/dotbot) (`install.conf.yaml`)
idempotently:

- links zsh, Git, `gh`, tmux and Neovim configs (plus iTerm2 profile and VS Code
  Go snippets on macOS) and removes dead links;
- clones Oh My Zsh and its three plugins when missing;
- seeds `${ZDOTDIR:-$HOME}/.zshrc.local` and `~/.gitconfig.local` from `*.example`
  when missing.

Existing regular files are never overwritten (move them aside and rerun). Use
`./install --only link` to refresh symlinks only, and `chsh -s "$(command -v zsh)"`
to make zsh your login shell. Respects absolute `$XDG_CONFIG_HOME` and
`$ZDOTDIR` when exported before zsh starts.

## Local settings & platform notes

- **Shell (`~/.zshrc.local`):** host-specific PATH entries, environment
  variables, aliases, or editor overrides (loaded after Oh My Zsh).
- **Git (`~/.gitconfig.local`):** set name, email and HTTPS credential helper
  with `git config --file ~/.gitconfig.local` (`--global` would edit this repo
  through the `~/.gitconfig` symlink).
- **macOS & WSL:** `.zprofile` finds Homebrew on Apple Silicon, Intel or Linux
  and prepends `~/.local/bin` and `~/.npm-global/bin` (keeping WSL Windows PATH
  at the end). `.zshenv` skips Ubuntu's early `compinit`, and `.zshrc` aliases
  `python`/`pip` to Python 3 only when missing. On WSL, keep the repo in the
  Linux filesystem (`~/.dotfiles`, not `/mnt/c`); clipboard uses win32yank,
  Wayland (`wl-clipboard`) or X11 when available, falling back to `clip.exe` /
  `powershell.exe` (UTF-16LE + LF).

## Layout

```text
.
├── install / install.conf.yaml  Dotbot bootstrap and link rules
├── .zshenv / .zprofile / .zshrc zsh startup chain
├── .gitconfig / .gitignore_global Git preferences and global ignores
├── *.local.example              templates for untracked local settings
├── gh/                          GitHub CLI (`gh co` -> `pr checkout`)
├── iterm2/                      iTerm2 dynamic profile (macOS)
├── vscode/                      VS Code settings and Go snippets
├── tmux/                        tmux configuration
├── nvim/                        Neovim 0.12+ configuration
├── tests/                       behavior tests
└── dotbot/                      installer submodule
```

## Tools & desktop apps

Install the shared CLI toolchain via [Homebrew](https://brew.sh/):

```sh
brew install neovim tmux ripgrep fd tree-sitter-cli buf git-lfs gh node go
```

Install `cmake` for CMake projects and a [Nerd Font](https://www.nerdfonts.com)
(in Windows on WSL). Mason installs LSP servers and formatters, not language
runtimes or a C compiler.

- **iTerm2 (macOS):** select the `Dotfiles` dynamic profile (Hack Nerd Font 16
  pt) and restart iTerm2 after editing `iterm2/profile.json`.
- **VS Code:** merge `vscode/settings.json` into User Settings by hand (not
  linked so local paths stay local). Go snippets (`pln`, `plf`) are linked on
  macOS and can be imported manually on WSL.

## tmux

Minimal, plugin-free `~/.config/tmux/tmux.conf` (tmux 3.2+) with Dracula theme,
true color, undercurls, focus events, extended keys, mouse, 1-based indexing,
OSC 52 + local clipboard, and Vi copy mode.

| Key | Action |
| --- | --- |
| `<C-b>` | Prefix (default; avoids shell `<C-a>` and macOS `<C-Space>`) |
| `prefix` + `\|` / `-` / `c` | Split right / split down / new window (keeps current path) |
| `prefix` + `h/j/k/l` | Focus pane |
| `prefix` + `H/J/K/L` | Resize pane (repeatable) |
| `prefix` + `z` / `d` / `r` | Zoom pane / detach (`tmux attach` resumes) / reload config |
| `prefix` + `[` | Vi copy mode (`v` select, `C-v` block, `y` copy) |

## Neovim

Requires Neovim 0.12+ (Ubuntu's `apt` package is too old). Plugins, Mason tools
and Treesitter parsers install automatically on first use.

```text
nvim/
├── init.lua               load order and lazy.nvim bootstrap
└── lua/
    ├── options.lua        options, diagnostics and WSL clipboard
    ├── keymaps.lua        core editor, window, buffer and quit keymaps
    ├── autocmds.lua       auto-reload, winbar, native Undotree, gO outline
    └── plugins/
        ├── ui.lua         Dracula, Snacks, persistence.nvim, which-key
        ├── editor.lua     Treesitter, mini.nvim, grug-far, blink.cmp
        ├── lsp.lua        LSP servers, formatters, Mason and conform.nvim
        └── ai.lua         Copilot suggestions and CLI (sidekick.nvim)
```

- Start Neovim in the project root (`cd project && nvim`); sessions save per
  directory (`<leader>fp` switches projects, `<leader>fs` restores).
- Formatting runs on save (`<leader>uf` toggles) and via `<leader>cf`; buffers
  auto-reload when external tools edit files on disk.
- Run `:LspCopilotSignIn` once for Copilot (`:Sidekick cli select` for other AI
  CLIs). Use `:Mason`, `:checkhealth vim.lsp`, and `:ConformInfo` to diagnose
  tooling.
- Add languages in `nvim/lua/plugins/lsp.lua` (`servers`, `formatters`,
  `tools`; uncomment `jdtls` for Java once a JDK is installed).

### Languages

| Language | LSP | Formatting |
| --- | --- | --- |
| Go | `gopls` (staticcheck, inlay hints) | `goimports` + `gofumpt` |
| C/C++ | `clangd` (`--background-index`, `--clang-tidy`) | `clang-format` |
| Python | `pyright` (`.venv`/`venv` discovery) + `ruff` | Ruff import sort + format |
| JS/TS/JSX/TSX | `vtsls` (workspace TS, inlay hints) + `eslint` | `biome` (with `biome.json`) or `prettier` |
| Markdown / JSON / YAML | `marksman` | `prettier` / `biome` |

Python falls back to an active virtualenv/conda env when `.venv` is absent
(`:LspPyrightSetPythonPath /path/to/python` overrides per workspace). Install
JS/TS project dependencies before using ESLint or local formatters.

### Keymaps

| Key | Action |
| --- | --- |
| `<Space>` | Leader; pause to see groups (`which-key`) |
| `<leader><space>` / `<leader>/` / `<leader>,` | Find files / grep / switch buffer |
| `<leader>e` / `<leader>bd` / `<leader>q` | File explorer / close buffer / quit Neovim |
| `<leader>fp` / `<leader>fr` / `<leader>fw` | Switch project / recent files / grep word |
| `<leader>f/` / `<leader>fs` / `<leader>fh` | Search buffer / restore session / search help |
| `<leader>sr` | Multi-file search & replace (`grug-far`) |
| `gsa` / `gsd` / `gsr` | Add / delete / replace surrounding (`mini.surround`) |
| `[b` / `]b` / `<C-h/j/k/l>` | Prev/next buffer / focus window |
| `jk` / `<C-/>` / `<Esc><Esc>` | Leave insert / toggle terminal / leave terminal |
| `<leader>ac` / `<leader>ap` | Copilot CLI / AI prompt with context |
| `gd` / `grr` / `gri` / `grt` / `K` | Definition / references / impl / type def / hover |
| `<leader>ci` / `<leader>co` | Incoming / outgoing call hierarchy |
| `<leader>ca` / `<leader>cr` / `<leader>cR` / `<leader>cf` | Code action / rename symbol / rename file / format |
| `<leader>cs` / `<leader>cS` / `<leader>cd` | Document symbols / workspace symbols / diagnostics |
| `gO` / `<leader>ch` / `]]` / `[[` | Outline sidebar / C++ header / next & prev reference |
| `<leader>gg` / `<leader>gS` / `<leader>gd` | Lazygit / Git status / inline diff overlay |
| `<leader>gl` / `<leader>gb` / `[h` / `]h` | File history / blame line / prev & next hunk |
| `<leader>uf` / `<leader>uh` / `<leader>ud` / `<leader>uw` | Toggle autoformat / inlay hints / diagnostics / wrap |
| `<leader>uu` / `<leader>un` / `q` | Undo tree / notification history / close lists & helpers |

- **Completion (`blink.cmp`):** `<CR>` accepts, `<C-n>`/`<C-p>` navigate;
  `<Tab>` jumps snippet fields -> applies Sidekick NES -> literal `<Tab>`.
- **Explorer (NERDTree-style):** `o`/`l`/`<CR>` open, `h` collapse, `u` up, `C`
  re-root, `R` refresh, `?` help.

## Tests

```sh
python3 -m unittest discover -s tests -v
```

Uses isolated temporary home directories and stubbed external commands (never
touches your real clipboard). Neovim tests skip if plugins are not installed;
the PowerShell test runs only when `powershell.exe` exists.
