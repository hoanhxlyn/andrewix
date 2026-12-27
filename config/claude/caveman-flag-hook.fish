# UserPromptSubmit hook: tracks caveman mode -> statusline flag file.
# statusline.sh reads ${CLAUDE_CONFIG_DIR:-$HOME/.claude}/.caveman-active and
# renders [CAVE:<mode>]. Nothing else writes that flag, so this hook is the
# writer half of the pair. Registered in ~/.claude/settings.json.
set -l cfg "$CLAUDE_CONFIG_DIR"
if test -z "$cfg"
  set cfg "$HOME/.claude"
end
set -l flag "$cfg/.caveman-active"

set -l input (cat | string collect)
# jq may be absent from the hook PATH; on failure fall back to the raw payload
# (grep still finds /caveman inside the JSON envelope).
set -l prompt (printf '%s' "$input" | jq -r '.prompt // empty' 2>/dev/null | string collect)
if test -z "$prompt"
  set prompt $input
end

set -l lc (printf '%s' "$prompt" | tr '[:upper:]' '[:lower:]' | string collect)

# --- deactivation wins over activation ---
switch "$lc"
  case '*stop caveman*' '*normal mode*' '*/caveman off*' '*/caveman stop*'
    rm -f "$flag"
    exit 0
end

# --- activation: explicit /caveman command or trigger phrases ---
if printf '%s' "$lc" | grep -qE '(^|[[:space:]])/caveman([[:space:]]|$)|caveman mode|talk like caveman|use caveman'
  # level after /caveman; POSIX leftmost-longest picks wenyan-* over the bare
  # forms. Falls back to full when no level is given.
  set -l level (printf '%s' "$lc" | grep -oE '/caveman[[:space:]]+(wenyan-ultra|wenyan-full|wenyan-lite|wenyan|ultra|full|lite)' | grep -oE '(wenyan-ultra|wenyan-full|wenyan-lite|wenyan|ultra|full|lite)$' | head -1)
  if test -z "$level"
    set level full
  end
  printf '%s' "$level" > "$flag"
end

exit 0
