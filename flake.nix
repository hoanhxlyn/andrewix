# NOTE: hand-owned entrypoint; inputs come from npins + with-inputs. Regenerate
# pins with: nix run .#write-lock — or just update for single pins.
{
  outputs = _: let
    sources = import ./npins;
    # npins/follows.nix is written by write-npins from flake-file.inputs' follows.
    # self.outPath keeps `import "${self}/..."` working like a real flake's self.
    with-inputs = import sources.with-inputs (sources // {self.outPath = ./.;}) (
      import ./npins/follows.nix
    );

    outputs = inputs @ {
      flake-parts,
      import-tree,
      ...
    }:
      flake-parts.lib.mkFlake {inherit inputs;} (import-tree ./modules);
  in
    with-inputs outputs;
}
