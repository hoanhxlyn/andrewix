if pgrep -x wl-screenrec > /dev/null
  echo '{"text": "󰑊", "tooltip": "Recording", "class": "recording"}'
else
  echo '{"text": "", "tooltip": "Not recording"}'
end
