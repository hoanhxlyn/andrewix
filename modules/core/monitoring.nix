{
  core.monitoring.nixos = {
    lib,
    pkgs,
    config,
    ...
  }: {
    services.prometheus = {
      enable = true;
      # Raw API is internal-only: grafana is the only consumer, 1208 stays
      # the one monitoring port in the browser.
      listenAddress = "127.0.0.1";
      port = 1209;
      retentionTime = "180d";
      scrapeConfigs = [
        {
          job_name = "node";
          static_configs = [{targets = ["127.0.0.1:9100"];}];
        }
      ];
      exporters.node.enable = true;
      exporters.node.enabledCollectors = ["hwmon"];
    };

    # TSDB on the NAR-store HDD: the module hardcodes /var/lib/<stateDir>, so
    # symlink it out to /data. RequiresMountsFor keeps tmpfiles from planting
    # the dir on the root SSD when /data (nofail) is absent — same guard as
    # gradient-server. NOTE: the module's StateDirectory must be dropped —
    # systemd's state-dir setup refuses a symlinked /var/lib/prometheus2
    # (ELOOP, exit 238); the rest of the paths resolve through the symlink.
    systemd.tmpfiles.rules = [
      "d /data/prometheus 0700 prometheus prometheus -"
      "L+ /var/lib/prometheus2 - - - - /data/prometheus"
    ];
    systemd.services.prometheus.unitConfig.RequiresMountsFor = "/data";
    systemd.services.prometheus.serviceConfig.StateDirectory = lib.mkForce "";

    # No-login graph view at http://andrewix:1208, reachable only over the
    # tailnet (same firewall stance as the SSH rule in homelab.nix).
    services.grafana.enable = true;
    services.grafana.settings.server.http_addr = "0.0.0.0";
    services.grafana.settings.server.http_port = 1208;
    services.grafana.settings.analytics.reporting_enabled = false;
    # NOTE: the module demands a secret_key; nothing in the DB is secret
    # (anonymous view-only, unauthenticated datasource), so the legacy
    # default Grafana ships with is as good as any.
    services.grafana.settings.security.secret_key = "SW2YcwTIb9zpOOhoPsMm";
    services.grafana.settings."auth.anonymous".enable = true;
    services.grafana.settings."auth.anonymous".org_role = "Viewer";
    services.grafana.provision.datasources.settings.datasources = [
      {
        name = "Prometheus";
        type = "prometheus";
        uid = "prometheus";
        url = "http://127.0.0.1:1209";
        isDefault = true;
      }
    ];
    services.grafana.provision.dashboards.settings.providers = [
      {
        name = "node";
        options.path = pkgs.writeText "node-dash.json" (builtins.toJSON {
          uid = "node";
          title = "Node";
          time = {
            from = "now-6h";
            to = "now";
          };
          refresh = "30s";
          schemaVersion = 39;
          version = 1;
          panels = [
            {
              type = "timeseries";
              title = "Temps";
              datasource = {
                type = "prometheus";
                uid = "prometheus";
              };
              gridPos = {
                x = 0;
                y = 0;
                w = 12;
                h = 9;
              };
              fieldConfig.defaults.unit = "celsius";
              targets = [
                {
                  expr = "node_hwmon_temp_celsius";
                  legendFormat = "{{chip}} {{sensor}}";
                }
              ];
            }
            {
              type = "timeseries";
              title = "Load";
              datasource = {
                type = "prometheus";
                uid = "prometheus";
              };
              gridPos = {
                x = 12;
                y = 0;
                w = 12;
                h = 9;
              };
              targets = [
                {
                  expr = "node_load1";
                  legendFormat = "1m";
                }
                {
                  expr = "node_load5";
                  legendFormat = "5m";
                }
              ];
            }
            {
              type = "timeseries";
              title = "Memory used";
              datasource = {
                type = "prometheus";
                uid = "prometheus";
              };
              gridPos = {
                x = 0;
                y = 9;
                w = 12;
                h = 9;
              };
              fieldConfig.defaults.unit = "percent";
              targets = [
                {
                  expr = "100 * (1 - node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)";
                  legendFormat = "used %";
                }
              ];
            }
            {
              type = "timeseries";
              title = "Network";
              datasource = {
                type = "prometheus";
                uid = "prometheus";
              };
              gridPos = {
                x = 12;
                y = 9;
                w = 12;
                h = 9;
              };
              fieldConfig.defaults.unit = "Bps";
              targets = [
                {
                  expr = ''rate(node_network_receive_bytes_total{device!~"lo|tailscale[0-9]+|waydroid0"}[5m])'';
                  legendFormat = "rx {{device}}";
                }
                {
                  expr = ''rate(node_network_transmit_bytes_total{device!~"lo|tailscale[0-9]+|waydroid0"}[5m])'';
                  legendFormat = "tx {{device}}";
                }
              ];
            }
          ];
        });
      }
    ];
    networking.firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [1208];
  };
}
