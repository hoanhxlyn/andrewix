# User's shell is fish, not bash

Commands suggested to the user (interactive terminal snippets) MUST be fish-syntax. Bash-isms that break in fish:

- `for x in ...; do ...; done` → fish needs `for x in ...; ...; end` (no `do`/`done`)
- `if/while` blocks also end with `end`, not `fi`/`done`
- `export VAR=x` → `set -x VAR x`
- `(cmd)` process substitution, `$()` inside strings mostly work, but check

Incident (2026-12): gave a bash `for/do/done` SMART-check loop in a fish shell — syntax error. Brace expansion (`/dev/sd{a,b,c}`), `$var`, pipes all fine in fish.

# grep is aliased to rg (modules/core/shell/fish.nix:31)

- `grep -E` breaks: rg's `-E` is `--encoding`. GNU-grep flags `-E`/`-F`/`-P` do not exist in rg's CLI.
- In suggested commands pipe to `rg -i 'pattern'` directly (rg regex = PCRE-ish alternation by default), never `grep -E`.

