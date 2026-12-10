{ lib, pkgs, ... }:

let
  mod = "Mod4";
  workspaceNumbers = [ "1" "2" "3" "4" "5" "6" "7" "8" "9" "10" ];
  workspaceKeys = [ "1" "2" "3" "4" "5" "6" "7" "8" "9" "0" ];
  monitorLayouts = [
    {
      output = "DP-0";
      mode = "3440x1440";
      rotate = "normal";
      pos = "1920x0";
      primary = true;
    }
    {
      output = "HDMI-0";
      mode = "1920x1080";
      rotate = "normal";
      pos = "0x180";
      primary = false;
    }
    {
      output = "DVI-D-0";
      mode = "1920x1080";
      rotate = "right"; # vertical
      pos = "5360x0";
      primary = false;
    }
  ];
  workspaceOutputAssign = [
    {
      workspace = "1";
      output = "DP-0";
    }
    {
      workspace = "2";
      output = "HDMI-0";
    }
    {
      workspace = "10";
      output = "DVI-D-0";
    }
  ];
  wallpaperDir = ../../assets/wallpapers;
  randomWallpaperScript = pkgs.writeShellScript "set-random-wallpaper" ''
    wallpapers="${
      wallpaperDir
    }"
    wallpaper="$(${pkgs.findutils}/bin/find "$wallpapers" -maxdepth 1 -type f \( -name '*.jpg' -o -name '*.png' \) | ${pkgs.coreutils}/bin/shuf -n 1)"

    if [ -n "$wallpaper" ]; then
      exec ${pkgs.feh}/bin/feh --bg-fill "$wallpaper"
    fi
  '';
  monitorArgs =
    monitor:
    let
      primaryFlag = if monitor.primary then " --primary" else "";
    in
    "--output ${monitor.output}${primaryFlag} --mode ${monitor.mode} --rotate ${monitor.rotate} --pos ${monitor.pos}";
  monitorsCommand = "xrandr " + lib.concatStringsSep " " (map monitorArgs monitorLayouts);
  workspaceBindings =
    builtins.listToAttrs (
      lib.flatten (
        lib.zipListsWith
          (key: workspace: [
            {
              name = "${mod}+${key}";
              value = "workspace ${workspace}";
            }
            {
              name = "${mod}+Shift+${key}";
              value = "move container to workspace ${workspace}";
            }
          ])
          workspaceKeys
          workspaceNumbers
      )
    );
in
{
  home.packages = with pkgs; [
    feh
    i3status-rust
    nerd-fonts.jetbrains-mono
    (writeShellScriptBin "rio-help" ''
      cat <<'EOF'
      RIO - colinha (Ctrl+Shift = C-S)

      ABAS      C-S-t nova      C-S-w fechar     C-S-1..8 ir p/ aba   C-S-9 última
                Ctrl+Tab / C-S-] próxima         Ctrl+Shift+Tab / C-S-[ anterior
      SPLITS    C-S-r direita   C-S-d baixo      C-S-] / C-S-[ próximo/anterior
                C-S-Alt+setas  redimensionar
      TEXTO     C-S-c copiar    C-S-v colar
                C-S-f buscar    C-S-b buscar p/ trás   (Enter/Shift+Enter navega, Esc sai)
      FONTE     Ctrl+= maior    Ctrl+- menor     Ctrl+0 resetar
      VI MODE   Alt+Shift+Space (hjkl move, v seleciona, y copia)
      OUTROS    C-S-n nova janela   C-S-p paleta de comandos   C-S-, abre config
      EOF
    '')
    rofi
    setxkbmap
    # quick-calculator extension needs simpleeval in ulauncher's python env
    (ulauncher.overridePythonAttrs (old: {
      dependencies = (old.dependencies or [ ]) ++ [ python3Packages.simpleeval ];
      # built-in calc (typing "2+2") uses ast.Num, removed in python 3.14
      postPatch = (old.postPatch or "") + ''
        substituteInPlace ulauncher/search/calc/CalcMode.py \
          --replace-fail "isinstance(node, ast.Num)" "isinstance(node, ast.Constant) and isinstance(node.value, (int, float))" \
          --replace-fail "str(node.n)" "str(node.value)"
      '';
    }))
    xrandr
  ];

  fonts.fontconfig.enable = true;

  programs.rio = {
    enable = true;
    settings = {
      theme = "rose-pine";
      confirm-before-quit = false;
      padding-x = 12;
      cursor = {
        shape = "beam";
        blinking = true;
      };
      fonts = {
        family = "JetBrainsMono Nerd Font";
        size = 14;
      };
      window.opacity = 0.9;
    };
    themes.rose-pine.colors = {
      background = "#191724";
      foreground = "#e0def4";
      cursor = "#ebbcba";
      selection-background = "#403d52";
      selection-foreground = "#e0def4";
      tabs = "#1f1d2e";
      tabs-active = "#ebbcba";
      normal = {
        black = "#26233a"; red = "#eb6f92"; green = "#31748f"; yellow = "#f6c177";
        blue = "#9ccfd8"; magenta = "#c4a7e7"; cyan = "#ebbcba"; white = "#e0def4";
      };
      bright = {
        black = "#6e6a86"; red = "#eb6f92"; green = "#31748f"; yellow = "#f6c177";
        blue = "#9ccfd8"; magenta = "#c4a7e7"; cyan = "#ebbcba"; white = "#e0def4";
      };
    };
  };

  # compositor: transparência do rio; glx + vsync evita tearing na nvidia
  services.picom = {
    enable = true;
    backend = "glx";
    vSync = true;
  };

  programs.i3status-rust = {
    enable = true;

    bars = {
      default = {
        settings = {
          theme = {
            theme = "dracula";
          };

          icons = "awesome6";

          blocks = [
            { block = "cpu"; }
            { block = "memory"; }
            { block = "disk_space"; path = "/"; }
            {
              block = "time";
              interval = 60;
              format = "%d/%m %H:%M";
            }
          ];
        };
      };
    };
  };

  xsession.enable = true;

  xsession.windowManager.i3 = {
    enable = true;

    config = {
      modifier = mod;
      terminal = "rio";

      startup = [
        {
          command = "${randomWallpaperScript}";
          always = true;
        }
        {
          command = "ulauncher --hide-window";
          always = false;
        }
        {
          # TV como monitor: não apagar/desligar a tela por inatividade (X11 vinha com 10 min)
          command = "${pkgs.xorg.xset}/bin/xset s off s noblank -dpms";
          always = true;
        }
        {
          # dashboard da Pi: sobe o servidor e abre a janela quando responder
          command = "sh -c 'cd ~/pi-dashboard && ./dash.py >/tmp/pi-dash.log 2>&1 & until ${pkgs.curl}/bin/curl -s -o /dev/null 127.0.0.1:8765; do sleep 1; done; brave --new-window --app=http://127.0.0.1:8765'";
          always = false;
        }
      ]
      ++ [{
        command = monitorsCommand;
        always = true;
      }]
      ++ map (workspace: {
        command = "i3-msg 'workspace ${workspace.workspace}'";
        always = true;
      }) workspaceOutputAssign;

      workspaceOutputAssign = workspaceOutputAssign;

      # dashboard da Pi (brave --app) sempre no workspace 10 / DVI-D-0
      assigns."10" = [ { instance = "^127\\.0\\.0\\.1"; } ];

      keybindings = workspaceBindings // {
        "${mod}+Return" = "exec rio";
        "${mod}+d" = "exec ulauncher-toggle";
        "Print" = "exec flameshot gui";

        "${mod}+Shift+q" = "kill";
        "${mod}+Shift+r" = "reload";
        "${mod}+Shift+c" = "restart";

        "${mod}+f" = "fullscreen toggle";
        "${mod}+w" = "layout toggle splith splitv tabbed stacking";

        "${mod}+space" = "exec setxkbmap -layout us";
        "${mod}+Shift+space" = "exec setxkbmap -layout br";

        "${mod}+h" = "focus left";
        "${mod}+j" = "focus down";
        "${mod}+k" = "focus up";
        "${mod}+l" = "focus right";
      };

      bars = [
        {
          statusCommand = "i3status-rs ~/.config/i3status-rust/config.toml";
        }
      ];
    };
  };
}
