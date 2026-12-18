# Universal config for Linux, OS X, WSL, Android (Termux)

These rules apply to everyone who changes this repo, people and AI agents alike.
`CLAUDE.md` and `AGENTS.md` are symlinks to this file.

## Applying and testing
- `bash apply_config.sh` installs the config on a machine (`AC`/`FAAC` run it). It has no shebang and no `set -e` on purpose: sections fail independently and the script carries on.
- `make test` runs every `tests/zsh/test_*.zsh`.

## Design
- The repo describes only the current design. Never add backward-compatibility code (fallbacks for old file formats, missing columns, old names). When a format or name changes, migrate existing data once with a throwaway command run on each machine, and keep that command out of the repo.
- Prefer the simplest change that works. Don't add logic for failures that can't happen on these machines.
- `zsh/zshrc` stays one big file, so it is easy to grep where things are used and to see that no names conflict.
- Shell code goes in `zsh/zshrc`: commands you type and everything tmux keys run (`run-shell 'zsh -c "source ~/.zshrc && FUNCTION"'`). Only code run by programs that don't load `~/.zshrc` is a separate script: AI Stop hooks (`ai/`) and scripts AI agents call (`tmux/open_window_in_vi_pane.sh`).
- Code changes carry no explanatory comments about why a line moved or what was fixed.

## zsh (`zsh/zshrc`)
- All variables declared inside functions must be `local`. `WARN_CREATE_GLOBAL` is set, so a missing `local` makes noise for the user.
- All function and alias names are uppercase, to avoid clashing with system and installed tools.
  - Shorthand names (e.g. `CDCC`) are typed by the user, so they are very short.
  - Long names are for internal use (called by other functions) and for functions run from tmux shortcuts.
- Each section `#  %% -------- [<section-name>] ----------:` contains, in this order:
  1. long-form function definitions
  2. shorthand function definitions
  3. exports and settings
  4. aliases
- Variable and internal function/alias names are verbose and precise, named for exactly what they hold: `file_count` not `n`, `downloads_file_path` not `source`, `prefix_to_add_to_file_name` not `prefix`.
- Indent with 4 spaces, never 2.
- Search functions (`FD`, `FIND`, `RG`, `GREP`, ...) use `git/gitignore` as their only exclusion list.

## tmux (`tmux/tmux.conf`)
- The prefix is `C-g`. After it, Ctrl is still held, so for each letter fill the forms in this order of ease: `C-x`, then `x`, then `X`, then `M-x`. Don't bind a harder form while an easier one is free, and list each family in that order.
- The personal map is `prefix C-m` (bound as `Enter`). Letters inside it and its sub-tables are Ctrl keys too; digits stay plain.
- Key tables are named descriptively (`my_map`, `my_map_kiro`, `my_map_sentences`, ...).
- Layout of each project window (made by `TOBP`): pane 0 = vi pane (top-left), pane 1 = terminal (bottom-left), pane 2 = AI (right). Each pane runs its own nested tmux server. Pane startup keys live in `brain/tmux_panes_setup/pane_{ai,vi,terminal}.txt`; defaults in `tmux/tmux_panes_setup/`.

## Neovim (`vi/nvim`)
- All LazyVim config (plugin specs, settings, autocmds) lives in the single file `vi/nvim/lazyvim/init.lua`. Don't add `lua/config/` or `lua/plugins/` files. `~/.config/lazyvim/init.lua` only `dofile()`s it; machine-specific settings and keymaps go below that line. Plugins can't be overridden per machine; a plugin that should differ by machine uses `cond` in the repo file.
- Keymaps shared by plain nvim and LazyVim live in `vi/nvim/core.lua`.
- Personal mappings use `m` as prefix (e.g. `mbl`, `mgd`), never `<leader>`/Space, which is LazyVim's prefix and full of its own mappings.
