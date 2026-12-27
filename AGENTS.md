# AGENTS.md — Andrewix NixOS Config

## Quick Commands

Use Justfile shortcuts. Best way. Default host = `hostname -s` (auto-detect).

```bash
just fmt          # attr-style + alejandra
just lint         # statix + deadnix + comment markers
just build <h>    # nix run .#<h> -- build
just boot <h>     # boot new build at next restart
just switch <h>   # nix run .#<h> -- switch
just test <h>     # nix run .#<h> -- test (needs sudo)
just vm <h>       # build + run test VM, host store, disk untouched
just update       # fzf-pick pins, npins update (no commit)
just update -a    # npins update all pins (skip fzf)
just look         # npins update --dry-run: preview pin drift
just freeze <p>   # hold a pin at its rev (npins update skips it)
just pins         # npins show: list pins without eval
just lock         # sync npins/ with flake-file.inputs (guards stray flake.lock)
just search <pkg> # nps -e <pkg> in fzf
just homelab      # ssh into the homelab once tailscale reaches it
just list-gen     # nixos-rebuild list-generations
just gc           # wipe old system gens + store gc
just clean-up     # user+system GC, keep 7d (sudo)
```

Hosts: `asus-rog-gl552vx`, `msi-gf63`, `home-pc`, `home-wsl`, `work-wsl`. Only non-WSL hosts installable — WSL hosts have no disk layout.

### No Justfile?

```bash
alejandra . && statix check && deadnix --no-underscore --fail
nix flake check .
nix run .#<host> -- build|boot|switch|test
just lock               # sync npins/ with flake-file.inputs
npins update            # update pins (or just update)
```

## Communication

- Answer the question asked. No preamble, no restating it, no plan nobody asked for.
- Point first, then the fix. Name `file:line`. Skip praise, hedging, and what you are about to do.
- One line if one line enough. No headers, tables or bullet lists for a yes/no answer.
- Explain a concept only when asked; never repeat it next reply.
- No summary of your own work at the end, no "what I did not check" essay unless the risk is real and unknown.

## Validation Pipeline (run before commit)

```bash
just fmt && just lint && just test <host>
```

`just test` need sudo, check running system. Build with `just build <host>` to catch eval error without sudo (slower than old `just check`, but accurate).

## Architecture

NixOS + Home Manager via **flake-parts** + **vic/den** dendritic framework. Module auto-found via `vic/import-tree`.

| Path                    | Purpose                                           |
| ----------------------- | ------------------------------------------------- |
| `modules/core/`         | All aspects (NixOS + Home Manager)                |
| `modules/hosts.nix`     | Host definitions (6 hosts) + host→variant wiring  |
| `modules/schema.nix`    | Host facts → `den.schema.host` (`_lib/host-facts.nix`) |
| `modules/devices/`      | Variant aspects (`workstation`, `homelab`, `wsl`)  |
| `modules/defaults.nix`  | Default includes + dev shell                      |
| `modules/dendritic.nix` | Framework bootstrapping                           |
| `modules/_settings.nix` | Shared host settings (path-imported by `mkHost`)  |
| `modules/_lib/`         | Host builder (`mk-host.nix`, `host-facts.nix`)   |
| `npins/`                | Generated input lock + resolver — DO NOT EDIT    |
| `secrets/`              | sops-nix encrypted secrets                        |
| `config/`               | Non-Nix app configs (symlinked into `~/.config`)  |
| `flake.nix`             | Hand-owned shim: `{ outputs = _: import ./.; }` — inputs come from npins + with-inputs |

Host builder: `mkHost` in `modules/_lib/mk-host.nix` compose `_settings.nix` + per-host data + workstation/homelab/wsl variant. Layout turn flat monitor attrs into niri nested shape, set variant flag (`homelab.enable` for homelab hosts, `wsl.enable` for WSL hosts).

**Host facts** (set in `modules/hosts.nix`). One definition live in `modules/_lib/host-facts.nix`; `modules/schema.nix` feed it to `den.schema.host` (types, defaults), `mkHost` reject unknown fact names against it, and cross-fact checks be `assertions` in `modules/core/hardware/default.nix`:

| Fact              | Values / meaning                                                                 |
| ----------------- | -------------------------------------------------------------------------------- |
| `chassis`         | `desktop` (default) \| `laptop`; derives `host.isLaptop`                         |
| `cpu`             | `intel` (default) \| `amd`; kvm module + microcode in `core.hardware.bootable`   |
| `gpu`             | list of `{vendor = intel \| nvidia; kind = integrated \| discrete; busId ? null}`; integrated Intel + NVIDIA = hybrid. `busId` is the PRIME form `PCI:bus@domain:dev:fn` |
| `bootLoader`      | `systemd-boot` (default) \| `grub` \| `limine`                                       |
| `storage`         | `{layout = "single" \| "multi" \| "dual"; swap = "24G";}`; `multi` = nixos/works/entertainment, `dual` = root + data disk |
| `chargeThreshold` | `{start, stop, msiEc}` battery limits; laptops default to 70/80, others `null` = unmanaged |
| `enableGaming`    | include `<core.gaming>`                                                          |

Aspects come from facts, **never from hostname**: hardware aspects in `modules/core/hardware/default.nix` (`power-manager`, `intel-gpu`, `nvidia`), gaming in `modules/devices/workstation.nix`. Variant per host generated in `hosts.nix` via `provides.to-users`.

**Adding a device:** add one `mkHost` entry in `hosts.nix` with facts and monitors (keyed by connector name), nothing else: `install.fish` read `flake.installableHosts` (all non-WSL hosts). No other file mention hostname.

`monitors` take optional `order = ["eDP-1" "HDMI-A-1"]` for left→right placement (positions computed in logical pixels; without it, connector name order). `is-primary` only mark output niri focus at startup, never where it sit.

## Conventions

- **Namespace:** `core.<name>` = all aspects (NixOS + Home Manager).
- **Composition:** `den.aspects.<name>.includes` with angle-bracket imports (`<core/sound>`, `<core/editor/nvf>`,
  `<workstation>`). Compose with `includes`, **not** `imports`, in this repo.
- **No dead top-level args.** Module need nothing from module system → write bare attrset (`{ core.x = ...; }`). Only take args actually used (`{__findFile, ...}:`, `{lib, inputs, self, ...}:`). Same for aspect's `nixos`/`homeManager` fn — omit fn wrapper when no args used.
- **Branches:** git-flow prefixes (`feat/`, `fix/`, `refactor/`, `chore/`, `docs/`, `test/`, `perf/`) + kebab slug, e.g. `feat/noctalia-looks`.
- **Files:** `kebab-case.nix`, **options:** `camelCase`.
- **No relative-path imports.** Take `{self, ...}` and use `import "${self}/modules/_lib/foo.nix"`. **Exception:** `hosts.nix`, `schema.nix` and `_lib/mk-host.nix` run while flake outputs being computed, so `${self}` there = infinite recursion — those three use relative imports.
- **Underscore dirs = not aspects.** `_nvf/`, `_nwm/`, `_lib/` path-imported, **not** auto-discovered. Split big aspect into `_<name>/*.nix` sub-configs and `import "${self}/..."` them from aspect file (see `modules/core/editor/nwm.nix`).
- **`config/<tool>/`:** non-Nix app configs, one subfolder per tool (not per format). Symlink via `home.file."<dest>".source = "${self}/config/<tool>/<file>"` (see `modules/core/editor/cursor.nix`).
- **Booleans:** prefix with `enable`/`disable`. **Override defaults:** `lib.mkDefault`.
- **Formatter:** `alejandra`, 2-space indent, ≤100 chars.
- **Comments:** rare, and only for what the line cannot say. Marker-tagged: `TODO:` (actionable, or waiting on upstream — name the trigger), `BUG:` (known-wrong behaviour), `NOTE:` (why a workaround exists, non-obvious constraint), `README:` (reference link). Never invent another marker (`FIXME`, `HACK`, `XXX`, `shortcut:`, …); `just lint` reject those. Never restate the code it sits on: no units, ranges, enum meanings, package glosses or section labels (`# ms before repeat starts`, `# 1.0 = opaque; <1 ...`, `epiphany # web`). Listing the other valid values (`# flat | adaptive`, `# symbols | dots`) is fine — that is information the line doesn't carry, not a gloss.
- **Attribute nesting:** nest option group only when it have ≥4 children; 1–3 children → write dotted paths (`services.pipewire.enable = true;`, not `services.pipewire = { enable = true; };`). Only binding values count: `core`/`den`/`flake-file` skeletons keep shape, and so do aspect's `nixos`/`homeManager` body itself, `let` bindings (no dotted names there), function arguments (`mkOption { … }`), host data (`modules/hosts.nix`, `_lib/*-facts.nix`) and sets with `inherit`/`rec`/`${…}` names — everything inside module body follow rule. `x = { a = 1; };` and `x.a = 1;` be same path, so this spelling only; enforce with `just attr` (`just attr --check` to fail instead of rewrite).

### Module patterns

Simple aspect:

```nix
{
  core.sound.nixos = {
    services.pipewire.enable = true;
  };
}
```

With includes + nixos + homeManager:

```nix
{__findFile, ...}: {
  core.aspect = {
    includes = [ (<den/dep> ["pkg-name"]) ];
    nixos = {config, pkgs, ...}: { /* NixOS */ };
    homeManager = {pkgs, ...}: { /* Home Manager */ };
  };
}
```

Flake input (declared from aspect that need it):

```nix
{inputs, ...}: {
  flake-file.inputs.foo = {
    url = "github:owner/repo";
    inputs.nixpkgs.follows = "nixpkgs";
  };
}
```

## Adding new aspects

`git add` new file **before** build — nix flakes only see git-tracked files. Staged but uncommitted new aspect make: `error: Namespace 'core' has no aspect 'new-aspect'`.

```bash
git add modules/core/new-aspect.nix
just build <host>
```

After add inputs or edit `flake-file.*`, regenerate:

```bash
just lock               # sync npins/ with the new declared inputs
```

## Hard rules

1. **NEVER hand-edit `npins/`** — it is generated; sync with `just lock` after editing `flake-file.inputs`. `flake.nix` is a hand-owned shim — don't regenerate it.
2. **NEVER change `stateVersion`** (currently `26.05`, set in `modules/core/system/nix-setting.nix`).
3. **NEVER commit without** `just fmt && just lint` (add `just test <host>` when feasible).
4. **User: `andrew`, system: `x86_64-linux`.**
5. **No unit tests** — validate via `just build` + `just test <host>`.
6. **Tools installed via Nix** (`modules/core/`) — no pre-commit hooks.
7. **Never trust memory.** Verify every factual claim (options, flags, config keys) before assert, use combo: `deepwiki` (source-level) + `context7` (docs) + web search (`exa`). Cross-check between them — they contradict each other; raw source (`curl` + `grep` exact packaged rev) beat any summary.
8. **No system Python** — machine have no `python`/`python3`. Run Python via `uv run` (e.g. `uv run python script.py`, `uv run --with <pkg> ...`).
9. **PR/issue body = repo template, verbatim.** Read `.github/pull_request_template.md` or `.github/ISSUE_TEMPLATE/<kind>.yml` *before* running `gh`, copy every heading in order, and tick a checklist box only after running the command it names. `gh` never expand the template, so you write it out yourself — there is no reminder later. It also ignores the template's `labels`/`type` front matter: pass `--label` and `--type` from that front matter on `gh issue create` (e.g. `--label enhancement --type Feature`), or fix up with `gh issue edit` right after.

## Operational gotchas

- **Disko own the layout:** `disko.enableConfig = true` in `modules/core/hardware/disko.nix` — disko provide `fileSystems`/`swapDevices`/`boot.resumeDevice` (xfs root, dedicated swap partition, hibernate resume) for all physical hosts; layout and swap size come from `storage` fact. Per-host `hosts/<host>/_nixos/` configs gone; hardware boot bits (initrd `vmd`/`ahci`/`nvme`, kvm, microcode) live in `modules/core/hardware/bootable.nix`, shared by Intel workstations; loader come from `bootLoader` fact. Target disks picked at install time by `install.fish`, so `/dev/nvme0n1` in `disko.nix` only be default.
- **Hybrid GPU (`msi-gf63`, GTX 1650 Mobile):** `gpu` entries' `busId`s filled in from `lspci -D -d ::03xx` (see `hosts.nix`); hybrid host without them get PRIME off + build warning. niri run on Intel iGPU; games use nvidia dGPU via PRIME offload (`nvidia-offload <cmd>`, e.g. as Steam launch option). PRIME sync X11-only, not used. Verify connector names with `niri msg outputs`; HDMI ports wired to nvidia GPU may behave different.
- **Charge limit:** `core.hardware.power-manager` set TLP thresholds and asus_wmi workaround for any laptop (default 70/80 unless host set `chargeThreshold = null`). Hosts whose firmware missing from in-tree msi-ec allowlist (GF63 Thin 10SC, `msi-gf63`) set `msiEc = true`: aspect then pull out-of-tree `boot.kernelPackages.msi-ec` and write threshold to `BAT1/charge_control_end_threshold`.
- **Gradient NAR store on the HDD:** `services.gradient.baseDir` point at `/data/gradient`, mounted from the homelab's second disk `sdb` by label `gradient`. Disko only manage the SSD, so the HDD survive reinstall — but its filesystem must exist once, by hand on a fresh homelab:
  `sudo wipefs -a /dev/sdb && sudo mkfs.xfs -L gradient /dev/sdb`
  Then `sudo mount /data && sudo systemd-tmpfiles --create`. A stale GPT from an old disk make plain `mkfs` refuse, hence the `wipefs`; a bare labelled filesystem with no partition table is the mount target. Skip it and the box still boot (`nofail`) while `gradient-server` fail on the missing `baseDir`.
- **Gradient upgrade floor:** a newer gradient release refuse to start while the DB or storage migrations of its floor release are missing — log: `the database is behind the upgrade floor: migration <name> of <release> is not applied. Run <release> until its database and storage migrations finish, then start this release again`. Fix: change `flake-file.inputs.gradient.url` in `modules/core/services/gradient.nix` to that release tag (`github:wavelens/gradient/v2.1.0`), `just lock`, `just switch`; wait until every floor storage migration log `storage migration applied` — verify with `sudo -u postgres psql -d gradient -Atc "select name, applied_at from storage_migration"` — then unpin and switch again. Never jump past a floor release. Floor and its storage migration names live in `backend/gradient-migration/src/lib.rs` (`UPGRADE_FLOOR`) of the target rev; a pinned older module can take `state.tasks.*.wildcard` as comma-separated string where newer revs take a list — read `nix/modules/gradient-state.nix` at the tag before building.
- **First-boot password:** installer (`install.fish`) prompt for it and set with `nixos-enter` before reboot; no default password in repo. Known `admin123` survive only inside `virtualisation.vmVariant` (`modules/core/hardware/disko.nix`) for `just vm`. Machines installed before this still hold old bootstrap password — check with `sudo passwd -S andrew` and run `passwd` if it show `P`.
- **WSL PATH:** `modules/devices/wsl.nix` disable WSL interop `$PATH` because Windows PATH live on slow 9P/DrvFs mount. Invoke `.exe`s by absolute path; `wsl-open` wrapper handle explorer.exe's spurious non-zero exit.
- **Frozen pins:** `nixpkgs` (master tip breaks hid-parser via flit_core 4.2.0) and the 4 niri contract pins `niri-stable`/`niri-unstable`/`xwayland-satellite-stable`/`xwayland-satellite-unstable` — niri-flake's `packages.nix` reads `src.lastModifiedDate`, an attr npins pins don't carry, so any pin rev outside niri-flake's `refs.nix` (its `stable-revs`) breaks eval with `attribute 'lastModifiedDate' missing`. Keep them at the revs of niri-flake's own `flake.lock` (re-align after a `niri` pin bump: stable = tag rev from `refs.nix`, unstable = its lock rev), then re-freeze. `just unfreeze <p>` to move one deliberately.
- **Secrets:** sops aspect included on every workstation (via `<core.services>`), homelab and WSL host. Decrypt with shared age key at `~/.config/sops-nix/keys.txt`, which must be present on each host. Edit via `sops secrets/secrets.yaml`; declare new secrets in `modules/core/services/sync/sops.nix` under `sops.secrets`.
- **GC manual:** no `nix.gc` timer on workstations; run `just gc` (wipe old system gens + store gc, need sudo). The homelab GCs its worker store weekly on its own.

## Dev shell

`.envrc` run `use flake` (direnv). Auto-load via `.direnv/`. Dev shell (`just`-style `nix develop`) provide: `gh`, `alejandra`, `statix`, `deadnix`, `just`, `npins`.