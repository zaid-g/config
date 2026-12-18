#!/bin/sh
# Run from an AI pane: opens a new window in the vi pane of the same outer tmux window,
# cds it to the root of the git repo containing <path>, and names it like the AI's window.
# Usage: open_window_in_vi_pane.sh <path in git repo>
set -eu

fail() {
    echo "open_window_in_vi_pane.sh: $*" >&2
    exit 1
}

shell_quote() {
    printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"
}

[ $# -eq 1 ] || fail "usage: open_window_in_vi_pane.sh <path in git repo>"
[ -n "${TMUX_PANE:-}" ] || fail "not running inside tmux (TMUX_PANE is empty)"

path="$1"
[ -d "$path" ] || path=$(dirname "$path")
repo_root=$(git -C "$path" rev-parse --show-toplevel 2>/dev/null) || fail "not inside a git repo: $1"

window_name=$(tmux display-message -p -t "$TMUX_PANE" '#{window_name}')
client_tty=$(tmux list-clients -F '#{client_tty}' | head -n 1)
[ -n "$client_tty" ] || fail "no client attached to this tmux server"

tmux_socket_folder_path="${TMUX_TMPDIR:-/tmp}/tmux-$(id -u)"

outer_socket_path=""
outer_window_id=""
for socket_path in "$tmux_socket_folder_path"/*; do
    case "${socket_path##*/}" in n_*) continue ;; esac
    match=$(tmux -S "$socket_path" list-panes -a -F '#{pane_tty} #{window_id}' 2>/dev/null \
        | awk -v tty="$client_tty" '$1 == tty { print $2; exit }')
    if [ -n "$match" ]; then
        outer_socket_path="$socket_path"
        outer_window_id="$match"
        break
    fi
done
[ -n "$outer_window_id" ] || fail "no outer tmux pane found for client tty $client_tty"

vi_pane_tty=$(tmux -S "$outer_socket_path" list-panes -t "$outer_window_id" -F '#{pane_index} #{pane_tty}' \
    | awk '$1 == 0 { print $2 }')
[ -n "$vi_pane_tty" ] || fail "outer window $outer_window_id has no pane 0"

vi_socket_path=""
for socket_path in "$tmux_socket_folder_path"/n_*; do
    if tmux -S "$socket_path" list-clients -F '#{client_tty}' 2>/dev/null | awk -v tty="$vi_pane_tty" '$1 == tty { found = 1 } END { exit !found }'; then
        vi_socket_path="$socket_path"
        break
    fi
done
[ -n "$vi_socket_path" ] || fail "no nested tmux server runs in the vi pane ($vi_pane_tty)"

new_window_id=$(tmux -S "$vi_socket_path" new-window -P -F '#{window_id}' -c "$repo_root")
tmux -S "$vi_socket_path" send-keys -t "$new_window_id" \
    "cd $(shell_quote "$repo_root") && TMUX_RENAME_WINDOW $(shell_quote "$window_name")" Enter

echo "opened window $new_window_id in vi pane server $vi_socket_path: cd $repo_root, named $window_name"
