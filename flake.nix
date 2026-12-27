# NOTE: hand-owned entrypoint; inputs come from npins + with-inputs (default.nix).
# Regenerate pins with: nix run .#write-lock — or just update for single pins.
{
  outputs = _: import ./.;
}
