#!/bin/sh
# Codex Stop hook: record session -> tmux window name, then beep.
# Codex reads stdout as JSON, so the bell beep.sh writes there is discarded.
hook_input=$(cat)
printf '%s' "$hook_input" | ~/doc/config/config/ai/record_tmux_window_ai_session.sh codex
~/doc/config/config/ai/beep.sh > /dev/null
