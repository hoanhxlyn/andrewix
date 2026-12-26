# Conventions

- Files kebab-case.nix, options camelCase.
- Namespace core.<name> for aspects shared by NixOS + HM. Module files: bare attrset {core.x = ...;} when no args are needed; take ONLY the module args actually used ({config, ...}).
- Composition: den.aspects.<name>.includes = [ <core/editor/nvf> ]; angle brackets, NEVER imports.
- Big aspect split: _<name>/*.nix sub-configs path-imported from the aspect file via "${self}" (underscore dirs are not aspects). Same for _lib, _nvf, _nwm.
- Nest option groups only at >=4 bound children; 1-3 children use dotted paths (services.pipewire.enable = true;). Skeletons (core/den/flake-file), nixos/homeManager function bodies, let bindings and host data are exempt. Enforced by just attr.
- Booleans prefixed enable/disable. Defaults overridden with lib.mkDefault.
- Comments rare and marker-tagged: TODO: (actionable, name the upstream trigger), BUG:, NOTE: (why a workaround exists), README: (link). Never FIXME/HACK/XXX/WORKAROUND/shortcut/ponytail — just comments rejects them. No glosses restating the line (units, ranges and value lists are fine when the line cannot show them).
- No dead code, no options/features nobody asked for (lazy-yagni policy, ponytail).
- config/<tool>/ holds raw app configs; one subfolder per tool, symlinked into ~/.config via home.file.
- sops secrets: declare under modules/core/services/sync/sops.nix sops.secrets; env plumbing pattern: OPENCODE_WEB_ENV / CONTEXT7_API_KEY (sops.nix + fish.nix export).
- web/ has its own conventions (TS, styling, tests) — `mem:web/core`.

- Versioned upstream assets (GitHub release files etc.): declare a TOP-LEVEL flake-file input in the aspect module file (never inside the aspect attrset — den drops it there): flake-file.inputs.<name> = { url = <file URL>; flake = false; }; then src = inputs.<name> captured by the outer {inputs, ...} closure. NEVER hardcode a fetchurl sha256. Update = bump version in the module, `nix run .#write-lock` (re-pins because the declared URL changed); the hash lives in npins/sources.json automatically. (example: modules/core/gui/caprine.nix)
- Branches: git-flow prefixes feat/|fix/|refactor/|chore/|docs/|test/|perf/ + kebab slug, e.g. feat/noctalia-looks.
- git add edited module files BEFORE write-lock/write-npins or any flake eval — the flake only sees staged/tracked files; stale staging = silently stale eval.
- Long nix commands (write-lock, npins update, just build, nix flake check, just gc): run them in background from the start; never block the conversation waiting on them.
- Disabling an app/aspect = comment its include in the parent default.nix and KEEP the aspect file (precedent: `# <core.gui.rustdesk>` with modules/core/gui/rustdesk.nix on disk). NEVER git rm an aspect file to turn an app off — deleting it needs an explicit request from the user, and the includes-only change is the default even when the file's flake-file input then stays declared (pin stays in npins/sources.json; asset refetched on npins update; accepted cost).
