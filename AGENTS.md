# AGENTS.md

Cross-platform dotfiles (zsh, Git, GitHub CLI, tmux, Neovim 0.12+, macOS desktop configs) targeting macOS and WSL (Ubuntu) from one shared set of files. Consult `README.md` for user-facing keymaps, supported languages, and setup details.

## Commands

- **Run full test suite**:
  ```sh
  python3 -m unittest discover -s tests -v
  ```
- **Run a single test** (by dotted name or substring filter):
  ```sh
  python3 -m unittest tests.test_dotfiles.DotfilesTests.<test_name> -v
  python3 -m unittest discover -s tests -k <pattern> -v
  ```
- **Check formatting and linting** (`stylua` and `ruff` may be on `PATH` or under `~/.local/share/nvim/mason/bin`):
  ```sh
  stylua --check nvim tests
  ruff check tests && ruff format --check tests
  ```
- **Apply symlinks only** (skips Oh My Zsh cloning and local file seeding):
  ```sh
  ./install --only link
  ```

Tests isolate `HOME`, `ZDOTDIR`, and `XDG_*` in temporary directories and stub external commands (`git`, `brew`, `uname`, `clip.exe`, `powershell.exe`). Neovim tests invoke `nvim --headless -u NONE -i NONE -l tests/nvim_*.lua` against installed `lazy.nvim` plugins under `$XDG_DATA_HOME/nvim/lazy` and skip cleanly when a plugin is absent; the PowerShell paste check runs only where `powershell.exe` exists.

## Architecture

### Installer & Local Overrides

- `install` exports default `XDG_CONFIG_HOME` (`~/.config`) and `ZDOTDIR` (`~`), initializes the `dotbot` submodule (pinned in `.gitmodules` with `ignore = dirty`; leave `dotbot/` untouched), and runs `dotbot/bin/dotbot -c install.conf.yaml`. Because `install.conf.yaml` interpolates `$ZDOTDIR` and `$XDG_CONFIG_HOME`, invoking Dotbot directly requires setting both variables.
- `install.conf.yaml` sets `relink: true` without `force: true` so reruns replace stale symlinks while preserving existing regular files and directories. macOS-only links (`iterm2/profile.json`, `vscode/snippets/go.json`) are gated with `if: '[ "$(uname -s)" = Darwin ]'`; `vscode/settings.json` stays unlinked for manual merging because local settings hold machine paths.
- Machine-specific overrides live in `${ZDOTDIR:-$HOME}/.zshrc.local` and `~/.gitconfig.local` (gitignored, seeded once from `*.local.example` when missing, loaded last so they win). Keep credentials, identity, and host paths in those local files; edit Git identity with `git config --file ~/.gitconfig.local` rather than `--global` (which writes through the `~/.gitconfig` symlink into this repo).

### Zsh Startup Chain

- `.zshenv` sets `skip_global_compinit=1` so Ubuntu's `/etc/zsh/zshrc` does not run `compinit` ahead of Oh My Zsh.
- `.zprofile` deduplicates `PATH` (`typeset -U path PATH`), initializes Homebrew across Apple Silicon, Intel, and Linuxbrew, and prepends `~/.local/bin` and `~/.npm-global/bin` ahead of Homebrew (keeping WSL Windows `PATH` entries at the end).
- `.zshrc` sources `.zprofile` only when `[[ ! -o login ]]` so login (`-lc`, `-lic`) and non-login interactive (`-ic`) shells initialize the environment once.
- Oh My Zsh ordering in `.zshrc` is load-bearing: `fpath` appends `zsh-completions/src` before sourcing `oh-my-zsh.sh`, and `history-substring-search` loads after `zsh-syntax-highlighting`.
- `EDITOR`/`VISUAL` and `vi`/`vim` aliases point to `nvim` only when installed; `python`/`pip` aliases apply only when those commands are absent so virtual environments and version managers take precedence.

### Neovim Configuration

- **Boot order** (`nvim/init.lua`): `options` → `lazy.nvim` (`lua/plugins/*.lua`) → `autocmds` → `keymaps`. Keep `mapleader`, `maplocalleader`, and `vim.g.autoformat` in `nvim/lua/options.lua` so they exist before `lazy.nvim` registers plugin keymaps.
- **Single source of truth for language tooling**: declare all LSP servers (`M.servers`), formatters (`M.formatters`), and extra Mason packages (`M.tools`) in `nvim/lua/languages.lua`—`nvim/lua/plugins/lsp.lua` consumes them directly:
  - `mason-lspconfig` installs `M.servers` with `automatic_enable = false`; `vim.lsp.enable(names)` enables only declared servers (for example `vtsls` without `ts_ls`).
  - `nvim-lspconfig` lazy-loads on `BufReadPre`/`BufNewFile` and depends on `saghen/blink.cmp` so `blink.cmp` registers `vim.lsp.config["*"].capabilities` before servers start.
  - `LspAttach` gates buffer keymaps with `client:supports_method(...)` so Copilot never hijacks LSP navigation on non-code buffers, disables `ruff`'s hover so `pyright` owns hover, and `pyright`'s `before_init` resolves project `.venv`/`venv` on the per-client `config` parameter so interpreter paths never leak into the shared server config.
  - `conform.nvim` pairs `M.formatters` with `biome = { require_cwd = true }` and `stop_after_first = true` so JS/TS/JSON use Biome only when `biome.json` exists and Prettier otherwise; `vim.g.autoformat` toggles save formatting via `<leader>uf` in `nvim/lua/plugins/ui.lua`.
- **Cross-plugin behavior**:
  - Insert-mode `<Tab>` priority (`plugins/editor.lua` + `plugins/ai.lua`): `snippet_forward` → `sidekick.nes_jump_or_apply()` → literal `<Tab>`. `<CR>` accepts completion items; `<Tab>` never selects them.
  - `plugins/ui.lua` overrides Snacks explorer keys (`o`, `u`, `C`, `R`) for NERDTree-style navigation, while `autocmds.lua` docks location lists (including `gO` outline) as a 40-column right sidebar (`vim.w[win].sidebar` preserves manual resizes on refresh), keeps quickfix at the bottom, and maps `q` to close lists and read-only helper windows.
  - WSL clipboard fallback in `options.lua` activates only on WSL when `vim.g.clipboard == nil` and no native provider (`win32yank.exe`, Wayland `wl-copy`/`wl-paste`, X11 `xclip`/`xsel`) is available, encoding UTF-16LE for `clip.exe` and UTF-8 with CRLF normalization for `powershell.exe`.

## Conventions

- **Minimal, cross-platform design**: maintain one config for macOS and WSL with guarded platform checks rather than OS-specific forks, and prefer Neovim 0.12 built-ins (`vim.lsp.config`/`vim.lsp.enable`, `nvim.undotree`, `vim.hl.on_yank`, native `an`/`in`/`gc`) over extra plugins.
- **Keymap placement**: put core editor mappings in `nvim/lua/keymaps.lua`, plugin mappings inside their specs under `nvim/lua/plugins/`, and leader group labels in the `which-key.nvim` spec in `nvim/lua/plugins/ui.lua`.
- **Test coupling**: `tests/nvim_*.lua` load modules directly via `dofile` (`nvim/lua/{options,autocmds}.lua` and `nvim/lua/plugins/{ui,editor,lsp}.lua`) and match plugin specs by repo slug (`"saghen/blink.cmp"`, `"folke/snacks.nvim"`, `"neovim/nvim-lspconfig"`, `"stevearc/conform.nvim"`). Update the corresponding test script when moving or renaming those files or specs.
- **Formatting and line endings**: `.gitattributes` enforces LF everywhere (required for WSL). Follow `.editorconfig` (2-space default, 4-space Python, tab-indented Lua and `.gitconfig*`) and `.stylua.toml` (`collapse_simple_statement = "FunctionOnly"`).
- **Documentation sync**: update `README.md` whenever changing install links, keymaps, or supported languages.
