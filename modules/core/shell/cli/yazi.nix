{
  __findFile,
  inputs,
  self,
  ...
}: {
  flake-file.inputs = {
    omp-yazi = {
      url = "github:saumyajyoti/omp.yazi";
      flake = false;
    };
  };
  core.cli.yazi = {host, ...}: {
    # free _7zz ships without the RAR decoder (unRAR license); yazi's extract is 7zz-only
    # uasm: unfree Open-Watcom assembler that enableUnfree's asm build needs
    includes = [(<den.batteries.unfree> ["7zz" "uasm"])];
    nixos = {
      pkgs,
      lib,
      ...
    }: {
      xdg.portal.extraPortals = [pkgs.xdg-desktop-portal-termfilechooser];
      xdg.portal.config = lib.mkIf (host.wm != "cosmic") {
        ${
          if host.wm == "noctalia"
          then "niri"
          else host.wm
        }."org.freedesktop.impl.portal.FileChooser" =
          lib.mkForce ["termfilechooser"];
      };
    };

    homeManager = {pkgs, ...}: let
      plug = pkgs.yaziPlugins;
      yazi-rar = pkgs.yazi.override {
        _7zz = pkgs._7zz.override {enableUnfree = true;};
      };
      # omp.yazi isn't packaged in nixpkgs → build from flake input
      omp = plug.mkYaziPlugin {
        pname = "omp.yazi";
        version = "0-unstable-2026-02-17";
        src = inputs.omp-yazi;
      };
      # Cap preview at 1s: remote mounts (rclone/gdrive) hang eza/bat otherwise
      yambPreview = pkgs.writeShellScript "yamb-preview" ''
        if [ -d "$1" ]; then
          ${pkgs.coreutils}/bin/timeout 1 ${pkgs.eza}/bin/eza -T -L 1 --color=always --icons=always "$1" \
            || echo "(no preview: slow or remote path)"
        else
          ${pkgs.coreutils}/bin/timeout 1 ${pkgs.bat}/bin/bat --color=always --style=numbers --line-range=:100 "$1" \
            || echo "(no preview: slow or remote path)"
        fi
      '';
    in {
      home.packages = [pkgs.ueberzugpp];
      xdg.desktopEntries.yazi = {
        name = "Yazi File Manager";
        comment = "Blazing fast terminal file manager written in Rust, based on async I/O";
        icon = "yazi";
        exec = "${host.defaults.terminal} -e yazi %f";
        terminal = false;
        categories = ["System" "FileManager" "FileTools" "ConsoleOnly"];
        mimeType = ["inode/directory"];
      };
      xdg.mimeApps.defaultApplications = let
        yazi = "yazi.desktop";
      in {
        "inode/directory" = yazi;
        # Types with no default handler → open in yazi (file's folder)
        "text/csv" = yazi;
        "application/zip" = yazi;
        "application/x-tar" = yazi;
        "application/gzip" = yazi;
        "application/x-7z-compressed" = yazi;
      };
      xdg.configFile."xdg-desktop-portal-termfilechooser/config".text = ''
        [filechooser]
        cmd=${pkgs.xdg-desktop-portal-termfilechooser}/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh
        env=TERMCMD=${host.defaults.terminal} -e
        open_mode=suggested
        save_mode=suggested
      '';
      programs.yazi = {
        enable = true;
        package = yazi-rar;
        settings.mgr.show_hidden = true;
        # sort_by = "mtime";
        # sort_reverse = true;
        settings.mgr.linemode = "size";
        # csv is text/* → yazi defaults to $EDITOR; open in calc instead
        settings.opener.calc = [
          {
            run = ''onlyoffice-desktopeditors "$@"'';
            orphan = true;
            desc = "ONLYOFFICE";
          }
        ];
        settings.open.prepend_rules = [
          {
            url = "*.csv";
            use = ["calc" "reveal"];
          }
        ];
        plugins = {
          inherit (plug) full-border;
          inherit (plug) smart-enter;
          inherit (plug) lazygit;
          inherit (plug) git;
          inherit (plug) compress;
          inherit (plug) yamb;
          inherit omp;
        };
        initLua = ''
          require("full-border"):setup()
          require("git"):setup()
          require("yamb"):setup({
            cli = "fzf --delimiter='\t' --with-nth='{3} │ {1} {2}' --preview='${yambPreview} {2}' --preview-window=right:50%:wrap --height=40% --layout=reverse --border=rounded",
          })
          require("omp"):setup({ config = "${self}/config/omp/andrew.omp.json" })
          require("zoxide"):setup({ update_db = true })
        '';
        keymap.mgr.prepend_keymap = [
          {
            on = ["l"];
            run = "plugin smart-enter";
            desc = "Enter dir or open file";
          }
          {
            on = ["<C-g>"];
            run = "plugin lazygit";
            desc = "Open lazygit";
          }
          {
            on = ["g" "i"];
            run = "plugin lazygit";
            desc = "Open lazygit";
          }
          {
            on = ["c" "a" "a"];
            run = "plugin compress";
            desc = "Archive selected files";
          }
          {
            on = ["m" "a"];
            run = "plugin yamb -- save";
            desc = "Save bookmark";
          }
          {
            on = ["m" "g"];
            run = "plugin yamb -- jump_by_key";
            desc = "Jump bookmark by key";
          }
          {
            on = ["m" "G"];
            run = "plugin yamb -- jump_by_fzf";
            desc = "Jump bookmark by fzf";
          }
          {
            on = ["m" "d"];
            run = "plugin yamb -- delete_by_key";
            desc = "Delete bookmark by key";
          }
          {
            on = ["m" "A"];
            run = "plugin yamb -- delete_all";
            desc = "Delete all bookmarks";
          }
          {
            on = ["m" "r"];
            run = "plugin yamb -- rename_by_key";
            desc = "Rename bookmark by key";
          }
          {
            on = ["<c-f>"];
            run = "seek 5";
            desc = "Scroll preview down";
          }
          {
            on = ["<c-b>"];
            run = "seek -5";
            desc = "Scroll preview up";
          }
        ];
      };
    };
  };
}
