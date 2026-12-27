set -l cache "$HOME/.cache/cliphist-previews"
mkdir -p "$cache"

set -l selection (
  begin
    printf '%s\0icon\x1f%s\n' "Clear History" edit-clear
    cliphist list | head -n 20 | while read -l line
      # read the remainder unsplit, like `IFS=$'\t' read -r id display`
      set -l parts (string split -m 1 \t -- $line)
      set -l id $parts[1]
      set -l display $parts[2]
      if string match -rq '^\[\[ binary data' -- "$display"
        set -l img "$cache/$id.png"
        if not test -f "$img"
          printf '%s\t%s' "$id" "$display" | cliphist decode > "$img" 2>/dev/null
        end
        printf '%s\t%s\0icon\x1f%s\n' "$id" "$display" "$img"
      else
        printf '%s\t%s\n' "$id" "$display"
      end
    end
  end | fuzzel --dmenu --prompt='Clipboard: '
)

if test -n "$selection"
  if test "$selection" = "Clear History"
    cliphist wipe
    for f in "$cache"/*.png
      rm -f $f
    end
    rm -f "$HOME/.cache/cliphist/db"
    notify-send "Clipboard history cleared! (history + cache purged)"
  else
    printf '%s' "$selection" | cliphist decode | wl-copy
    notify-send "Copied to clipboard!"
  end
end
