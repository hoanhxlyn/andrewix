# soundctl up|down [target]: default target = default sink.
# shebang is added by writeFishBin.
set -l target $argv[2]
if test -z "$target"
  set target @DEFAULT_AUDIO_SINK@
end
switch "$argv[1]"
  case up
    exec wpctl set-volume --limit 1.0 "$target" 5%+
  case down
    exec wpctl set-volume "$target" 5%-
  case '*'
    echo "usage: soundctl up|down [target]" >&2
    exit 1
end
