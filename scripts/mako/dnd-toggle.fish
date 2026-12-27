set -l state_file "$XDG_RUNTIME_DIR/dnd-state"
if test -f "$state_file"; and test (cat "$state_file" | string collect) = "1"
  echo 0 > "$state_file"
  makoctl mode -s default
  notify-send -u critical "DND" "Notifications enabled" -i stock_bell
else
  echo 1 > "$state_file"
  makoctl mode -s do-not-disturb
  notify-send -u critical "DND" "Do Not Disturb enabled" -i notification-disabled
end
# waybar's dnd module runs once per signal, not on an interval
pkill --signal RTMIN+10 waybar; or true
