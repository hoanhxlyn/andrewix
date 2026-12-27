set -l base "$XDG_RUNTIME_DIR"
if test -z "$base"
  set base /tmp
end
set -l state_file "$base/dnd-state"
if test -f "$state_file"; and test (cat "$state_file" | string collect) = "1"
  echo '{"text": "󰂛", "tooltip": "DND: On"}'
else
  echo '{"text": "󰂟", "tooltip": "DND: Off"}'
end
