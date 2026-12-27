set -l sink_lines (wpctl status | awk '
  /Sinks:/ { in_sinks=1; next }
  in_sinks && /Sources:/ { in_sinks=0 }
  in_sinks && /[0-9]+\..*\[vol:/ {
    is_def = ($0 ~ /\*/) ? 1 : 0
    match($0, /[0-9]+/, m); id = m[0]
    desc = $0; sub(/.*[0-9]+\. /, "", desc); sub(/[[:space:]]+\[vol:.*/, "", desc)
    gsub(/^[[:space:]]+|[[:space:]]+$/, "", desc)
    print id "\t" desc "\t" is_def
  }
')
if test (count $sink_lines) -eq 0
  notify-send "Audio" "No sinks found"
  exit 1
end
# fuzzel --index is 0-based; fish lists are 1-based
set -l selection (
  begin
    for line in $sink_lines
      set -l f (string split -m 2 \t -- $line)
      if test "$f[3]" = 1
        printf '%s\0icon\x1f%s\n' "$f[2]" object-select
      else
        echo "$f[2]"
      end
    end
  end | fuzzel --dmenu --prompt='Audio: ' --index
)
if test -n "$selection"
  set -l line $sink_lines[(math "$selection" + 1)]
  set -l id (string split -f1 \t -- $line)
  set -l desc (string split -f2 \t -- $line)
  wpctl set-default "$id"
  notify-send "Audio" "Switched to $desc"
end
