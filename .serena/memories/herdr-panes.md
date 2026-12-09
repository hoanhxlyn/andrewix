# Reading adjacent herdr panes

User runs herdr terminal mux; when they execute a command in a neighboring pane, read the output instead of asking them to paste:

- `herdr pane list` — pane ids, tabs, which is mine (my opencode pane has agent:"opencode", the shell pane beside it shares tab_id)
- `herdr pane read --lines 60 <pane_id>` — read recent scrollback (also: --source visible|recent)
- `herdr pane read` takes a plain PANE_ID arg, no --json on `pane list`
- Full CLI surface: `herdr pane --help` (neighbor, wait-output, run, send-text...)

Incident (2026-12): user ran sudo SMART check themselves in adjacent pane; read via pane read — worked first try.
