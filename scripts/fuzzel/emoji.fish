set -l emoji_file "$HOME/.cache/emoji_list.txt"
if not test -s "$emoji_file"
  notify-send "Fuzzel" "Downloading emoji list..."
  mkdir -p (dirname "$emoji_file")
  curl -sf https://raw.githubusercontent.com/muan/emojilib/main/dist/emoji-en-US.json \
    | jq -r 'to_entries | .[] | "\(.key) \(.value[0])"' > "$emoji_file"
end
set -l selection (fuzzel --dmenu --prompt='Emoji: ' < "$emoji_file")
if test -n "$selection"
  set -l emoji (echo "$selection" | awk '{print $1}')
  echo -n "$emoji" | wl-copy
  notify-send "Emoji" "Copied $emoji to clipboard"
end
