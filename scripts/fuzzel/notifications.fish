set -l hist (makoctl history -j 2>/dev/null | string collect)

if test -z "$hist"; or test "$hist" = "[]"
  notify-send "Notification History" "No history"
  exit 0
end

set -l count (echo "$hist" | jq 'length')
if test "$count" -eq 0
  notify-send "Notification History" "No hist"
  exit 0
end

set -l selection (
  begin
    printf '%s\0icon\x1f%s\n' "Restore Most Recent" preferences-desktop-notification
    echo "$hist" | jq -r '.[:5] | .[] | "\(.app_name // "Unknown") | \(.summary)"' | while read -l line
      printf '%s\0icon\x1f%s\n' "$line" preferences-desktop-notification
    end
  end | fuzzel --dmenu --prompt='History: '
)

if test "$selection" = "Restore Most Recent"
  makoctl restore
else if test -n "$selection"
  set -l parts (string split -m 1 ' | ' -- "$selection")
  set -l app_name $parts[1]
  set -l summary $parts[2]

  set -l body (echo "$hist" | jq -r --arg app "$app_name" --arg sum "$summary" '.[] | select(.app_name == $app and .summary == $sum) | .body // "No body" | tostring' | head -1)
  set -l urgency (echo "$hist" | jq -r --arg app "$app_name" --arg sum "$summary" '.[] | select(.app_name == $app and .summary == $sum) | .urgency // "normal" | tostring' | head -1)

  if test "$body" != "null"; and test -n "$body"
    notify-send -u "$urgency" "$app_name: $summary" "$body"
  else
    notify-send "$app_name: $summary"
  end
end
