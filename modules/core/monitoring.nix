{
  core.monitoring.nixos = {lib, ...}: {
    services.prometheus = {
      enable = true;
      port = 1208;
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
  };
}
