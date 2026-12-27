{self, ...}: {
  core.agents.opencode = {
    nixos = {config, ...}: {
      networking.firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [1905];
    };
    homeManager = {
      config,
      pkgs,
      lib,
      osConfig,
      ...
    }: let
      isWsl = osConfig.wsl.enable or false;
    in {
      home.file.".config/opencode/commands/gh.md".source = "${self}/config/opencode/commands/gh.md";
      home.file.".config/opencode/instructions".source = "${self}/config/opencode/instructions";

      home.activation.opencodeCliSeed = lib.hm.dag.entryAfter ["linkGeneration"] ''
        if [ ! -e "$HOME/.config/opencode/cli.json" ]; then
          run ${pkgs.coreutils}/bin/install -Dm600 ${self}/config/opencode/cli.json \
            "$HOME/.config/opencode/cli.json"
        fi
      '';

      programs.opencode = {
        enable = !isWsl;
        # TODO: stylix still targets OpenCode 1's tui.json (ignored by v2 + warns);
        # drop this mkForce when stylix migrates to programs.opencode.cli
        tui = lib.mkForce {};
        enableMcpIntegration = true;
        web.enable = !isWsl;
        web.extraArgs = ["--hostname" "0.0.0.0" "--port" "1905"];
        web.environmentFile = config.sops.secrets.OPENCODE_WEB_ENV.path;
        settings = {
          update = "disable";
          websearch.provider = "exa";
          plugins = ["@dietrichgebert/ponytail"];
          formatter.nixfmt.disabled = true;
          formatter.alejandra.command = [
            "alejandra"
            "$FILE"
          ];
          formatter.alejandra.extensions = [".nix"];
          default_agent = "plan";
          instructions = ["~/.config/opencode/instructions/*.md"];
          model = "opencode-go/minimax-m4";
          agents = {
            plan.model = "opencode-go/glm-5.4#high";
            general.model = "opencode-go/kimi-k3.1-pro";
            explore.model = "opencode-go/deepseek-v4.1-flash";
            build.model = "opencode-go/glm-5.3-flash";
          };
          permissions = [
            {
              action = "shell";
              resource = "*";
              effect = "ask";
            }
            {
              action = "shell";
              resource = "git *";
              effect = "allow";
            }
            {
              action = "shell";
              resource = "bun *";
              effect = "allow";
            }
            {
              action = "shell";
              resource = "bunx *";
              effect = "allow";
            }
            {
              action = "shell";
              resource = "npm *";
              effect = "allow";
            }
            {
              action = "shell";
              resource = "grep *";
              effect = "allow";
            }
            {
              action = "shell";
              resource = "rg *";
              effect = "allow";
            }
            {
              action = "edit";
              resource = "*";
              effect = "ask";
            }
            {
              action = "external_directory";
              resource = "~/Projects/*";
              effect = "allow";
            }
            {
              action = "external_directory";
              resource = "~/.config/*";
              effect = "allow";
            }
            {
              action = "external_directory";
              resource = "~/.cache/*";
              effect = "allow";
            }
            {
              action = "external_directory";
              resource = "~/.local/*";
              effect = "allow";
            }
            {
              action = "external_directory";
              resource = "/nix/store/*";
              effect = "allow";
            }
          ];
        };
      };
    };
  };
}
