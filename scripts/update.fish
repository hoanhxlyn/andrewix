#!/usr/bin/env -S fish --no-config
# -a / --all skips the fzf picker and updates every pin
if contains -- -a $argv; or contains -- --all $argv
  npins update
  or exit 1
  exit 0
end
set pins (jq -r '.pins | keys[]' npins/sources.json | sort)
or exit 1
set pick (string join \n $pins | fzf --multi --cycle --layout=reverse-list --border rounded --height 80% \
    --header 'pick inputs to update — tab multi-select' \
    --query="$argv")
or exit 0
test -n "$pick"
or exit 0
npins update $pick
