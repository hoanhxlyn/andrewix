host := `hostname -s`

# List all recipes
[group('info')]
l:
  just --list

# Flatten option groups, then format with alejandra
[group('validate')]
fmt:
  nix run .#attr-style
  alejandra .

# Statix + deadnix + comment marker check
[group('validate')]
lint:
  statix check
  deadnix --no-underscore --fail --exclude npins/
  just comments

# Reject invented comment markers: use TODO:/NOTE:/README: (AGENTS.md)
[group('validate')]
comments:
  @git grep --no-index --exclude-standard -nE '(#|//)[ \t]*(FIXME|HACK|XXX|WORKAROUND|shortcut|ponytail):' && { echo 'error: use TODO:/NOTE:/README: instead'; exit 1; } || true

# Flatten option groups with <4 children to dotted paths (AGENTS.md)
[group('validate')]
attr *args:
  nix run .#attr-style -- {{ args }}

# Build system config
[group('nixos')]
build h=host *args:
  nix run .#{{ h }} -- build {{ args }}  

# Boot new build at next restart
[group('nixos')]
boot h=host *args:
  nix run .#{{ h }} -- boot {{ args }}  

# Test system config
[group('nixos')]
test h=host *args:
  nix run .#{{ h }} -- test {{ args }}  

# Switch to system config
[group('nixos')]
switch h=host *args:
  nix run .#{{ h }} -- switch {{ args }}  

# Build + run test VM (host store mounted, disk untouched)
[group('nixos')]
vm h=host *args:
  nix run .#{{ h }} -- build-vm -r {{ args }}

# Build the custom installer ISO
[group('nixos')]
iso:
  nix build .#nixosConfigurations.iso.config.system.build.isoImage

# Homelab update: move the PostgreSQL data directory to the config's major version
[group('nixos')]
homelab-update:
  fish --no-config scripts/homelab-update.fish

# Homelab update: refresh planner statistics after a pg_upgrade
[group('nixos')]
homelab-vacuum:
  fish --no-config scripts/homelab-vacuum.fish

# Update flake inputs (fzf multi-select)
[group('nixos')]
update *args:
  fish --no-config scripts/update.fish {{ args }}

# Preview pin drift without writing the lock
[group('nixos')]
look:
  npins update --dry-run

# Hold a pin at its current rev (npins update skips it)
[group('nixos')]
freeze p:
  npins freeze {{ p }}

# Release a pin held by `just freeze`
[group('nixos')]
unfreeze p:
  npins unfreeze {{ p }}

# Show current pins without evaluating
[group('nixos')]
pins:
  npins show

# Sync npins/ with flake-file.inputs. rm first: with a stray flake.lock on
# disk, write-lock dispatches to write-flake and clobbers the hand-owned shim.
[group('nixos')]
lock:
  rm -f flake.lock
  nix run .#write-lock

# System-wide GC, delete old gens
[group('nixos')]
gc:
  sudo nix profile wipe-history --profile /nix/var/nix/profiles/system --older-than 3d
  nix profile wipe-history --older-than 3d
  sudo nix store gc -v

# List system generations
[group('nixos')]
list-gen:
  nix profile history --profile /nix/var/nix/profiles/system

# Rollback to a chosen generation via fzf
[group('nixos')]
rollback:
  fish --no-config scripts/rollback.fish

# Search nix packages
[group('info')]
search *args:
  fish --no-config scripts/search.fish {{ args }}

# Pick a base16 scheme with fzf (arg pre-fills the search), copy name on enter
[group('info')]
schemes *args:
  fish --no-config scripts/schemes.fish {{ args }}

# SSH into the homelab once the tailnet reaches it
[group('info')]
homelab *args:
  fish --no-config scripts/homelab.fish {{ args }}

