# Mice have no BlueZ-like source: the G703 shows up as a kernel hidpp battery, the
# ATTACK SHARK has to be asked over its dongle. Hidden (empty text) when absent.
set -l icon '󰍽 '
# NOTE: arg 2 "noctalia" moves the icon into the stdout plugin's glyph field
# (tabler name), else the plugin prepends its own default glyph to ours
set -l glyph ''
if test "$argv[2]" = noctalia
  set glyph mouse
  set icon ''
end
set -l p ''
set -l s ''
set -l name ''
set -l dir ''
switch "$argv[1]"
  case logitech
    for d in /sys/class/power_supply/hidpp_battery_*
      if test -e "$d/capacity"
        set dir $d
        break
      end
    end
    # visible:false hides the widget in noctalia's stdout plugin; waybar ignores it
    if test -z "$dir"
      printf '{"text":"","visible":false}\n'
      exit 0
    end
    set p (cat "$dir/capacity" 2>/dev/null; or true)
    set s (cat "$dir/status" 2>/dev/null; or true)
    set name 'Logitech G703'
  case '*'
    # shark-battery exits non-zero when the mouse is asleep: that is "absent", not an error
    set p (timeout 8 shark-battery 2>/dev/null; or true)
    if test -z "$p"
      printf '{"text":"","visible":false}\n'
      exit 0
    end
    set name 'ATTACK SHARK X11SE'
end
set -l suffix ''
if test -n "$s"
  set suffix " ($s)"
end
printf '{"glyph":"%s","text":"%s","tooltip":"%s %s%s","tips":[["%s","%s%s"]]}\n' "$glyph" "$icon$p" "$name" "$p" "$suffix" "$name" "$p" "$suffix"
