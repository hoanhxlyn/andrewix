# xpad exposes no battery, and the pad's radio sleep never reaches the
# kernel (the USB device and input node stay), so the bar keys off real
# input with a grace window: it clears after 60s of silence.
set -l state "$XDG_RUNTIME_DIR/waybar-gamepad"
set -l active "$state.last"
set -l pad ''
set -l ev ''
for js in /sys/class/input/js*
  if not test -r "$js/device/name"
    continue
  end
  set -l name (cat "$js/device/name")
  switch "$name"
    case '*[Xx]box*' '*[Xx]-[Bb]ox*'
      set pad $name
      for e in $js/device/event*
        set ev /dev/input/(basename $e)
        break
      end
      break
  end
end
# notify only on real plug/unplug (radio sleep is invisible here)
set -l prev (cat "$state" 2>/dev/null; or true)
if not test -e "$state"
  printf '%s' "$pad" > "$state"
else if test "$pad" != "$prev"
  if test -n "$pad"
    notify-send "Controller" "$pad connected"
  else
    notify-send "Controller" "$prev disconnected"
  end
  printf '%s' "$pad" > "$state"
end
set -l now (date +%s)
if test -n "$ev"; and test (timeout 2 cat "$ev" 2>/dev/null | wc -c) -gt 0
  printf '%s' "$now" > "$active"
end
set -l last (cat "$active" 2>/dev/null; or true)
# NOTE: arg 1 "noctalia" moves the icon into the stdout plugin's glyph field
# (tabler name), else the plugin prepends its own default glyph to ours
set -l glyph ''
set -l icon '󰊗'
if test "$argv[1]" = noctalia
  set glyph device-gamepad-2
  set icon ''
end
if test -n "$pad"; and test -n "$last"; and test (math "$now" - "$last") -le 60
  printf '{"glyph":"%s","text":"%s","tooltip":"%s","tips":[["Controller","%s"]]}\n' "$glyph" "$icon" "$pad" "$pad"
else
  # visible:false hides the widget in noctalia's stdout plugin; waybar ignores it
  printf '{"text":"","visible":false}\n'
end
