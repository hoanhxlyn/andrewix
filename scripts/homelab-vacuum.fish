#!/usr/bin/env fish
# Homelab update: refresh planner statistics. pg_upgrade does not transfer
# them, so the new cluster starts without stats until autovacuum catches up.

set -l host (hostname -s)
set -l bin (nix eval --raw .#nixosConfigurations.$host.config.services.postgresql.package.outPath; or exit 1)/bin

# Socket lives in the unit's RuntimeDirectory, not the compiled-in /tmp.
sudo -u postgres $bin/vacuumdb -h /run/postgresql -U postgres --all --analyze-only
