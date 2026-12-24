{
  config,
  lib,
  pkgs,
  username,
  gitName,
  gitEmail,
  zen-browser,
  tmux-project-switcher,
  spicetify-nix,
  workmux,
  hex,
  ...
}: let
  tex = pkgs.texliveMedium.withPackages (
    ps:
      with ps; [
        latexmk
        algorithms
        minted
        newtx
        diagbox
        textpos
        subfigure
        titlesec
        xpatch
        xstring
        mathdots
        cancel
        pgfplots
      ]
  );
  # Firefox-family add-ons, shared by Zen and LibreWolf.
  # Add-on IDs checked against addons.mozilla.org/api/v5.
  firefoxExtensionSettings = {
    "uBlock0@raymondhill.net" = {
      installation_mode = "force_installed";
      install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
      default_area = "navbar";
    };
    "78272b6fa58f4a1abaac99321d503a20@proton.me" = {
      installation_mode = "force_installed";
      install_url = "https://addons.mozilla.org/firefox/downloads/latest/proton-pass/latest.xpi";
      default_area = "navbar";
    };
    "addon@darkreader.org" = {
      installation_mode = "force_installed";
      install_url = "https://addons.mozilla.org/firefox/downloads/latest/darkreader/latest.xpi";
      default_area = "navbar";
    };
    "extension@kimchi-reader.app" = {
      installation_mode = "force_installed";
      install_url = "https://addons.mozilla.org/firefox/downloads/latest/kimchi-reader/latest.xpi";
      default_area = "navbar";
    };
    "myallychou@gmail.com" = {
      installation_mode = "force_installed";
      install_url = "https://addons.mozilla.org/firefox/downloads/latest/youtube-recommended-videos/latest.xpi";
      default_area = "navbar";
    };
  };

  # Chromium extensions from the Chrome Web Store.
  chromiumExtensions = [
    {id = "cjpalhdlnbpafiamejdnhcphjbkeiagm";} # uBlock Origin
    {id = "ghmbeldphafepmbegfdlkpapadhbakde";} # Proton Pass
    {id = "eimadpbcbfnmbkopoojfekhnkhdbieeh";} # Dark Reader
    {id = "mhballnbcieehgglecpjocnbggoogbge";} # Kimchi Reader (paid subscription)
    {id = "khncfooichmfjbepaaaebmommgaepoid";} # Unhook
  ];

  dotfiles = "${config.home.homeDirectory}/Desktop/repos/dotfiles/home/config";
  create_symlink = path: config.lib.file.mkOutOfStoreSymlink path;
  bin_dir = ".local/bin";
  claude_dir = "${config.home.homeDirectory}/Desktop/repos/dotfiles/home/claude";
  dotfiles_root = "${config.home.homeDirectory}/Desktop/repos/dotfiles";
  better_claude = pkgs.fetchFromGitHub {
    owner = "midudev";
    repo = "better-claude";
    rev = "5abacf0ff67a0f6e343a400d7953f78afba57017";
    hash = "sha256-hc+tyN34s+iqXgDzUNJBS04khZY7+bbwG95RW4SLRyw=";
  };

  # DeepLearning.AI MCP Server (dlai-mcp) — built from source
  dlai_mcp = pkgs.python3Packages.buildPythonPackage {
    pname = "dlai-mcp";
    version = "0.1.0";
    src = pkgs.fetchFromGitHub {
      owner = "WilliamAxelC";
      repo = "deeplearning.ai-MCP-Server";
      rev = "7bd32e5429da2985e3f2b6fca9c898b472fa1eaa";
      hash = "sha256-i64K9CEIgpNGEg3UCAuTneKhs8r8PZC5WA3xbIRv55Y=";
    };
    # Use pyproject.toml with hatchling backend
    pyproject = true;
    nativeBuildInputs = with pkgs.python3Packages; [ hatchling ];
    propagatedBuildInputs = with pkgs.python3Packages; [
      mcp
      httpx
      typer
      rich
      pydantic
      playwright
    ];
  };
  # Claude Code keeps runtime state in ~/.claude, so link each agent/command file
  # instead of the whole directory.
  claude_links = sub:
    builtins.listToAttrs (map (name: {
      name = ".claude/${sub}/${name}";
      value.source = create_symlink "${claude_dir}/${sub}/${name}";
    }) (builtins.attrNames (builtins.readDir ./home/claude/${sub})));

  # pi has no native agents, so the Claude agents and commands are reused as
  # prompt templates (/code-qa, /autocommit, ...). pi only substitutes
  # $ARGUMENTS where a template names it, so files without it get a generated
  # copy that appends the request; the Claude originals stay unchanged.
  pi_prompt_links = sub:
    builtins.listToAttrs (map (name: let
      text = builtins.readFile ./home/claude/${sub}/${name};
    in {
      name = ".pi/agent/prompts/${name}";
      value.source =
        if lib.hasInfix "$ARGUMENTS" text
        then create_symlink "${claude_dir}/${sub}/${name}"
        else pkgs.writeText name (text + "\n\n## Request\n\n$ARGUMENTS\n");
    }) (builtins.attrNames (builtins.readDir ./home/claude/${sub})));
in {
  home.username = username;
  home.homeDirectory = "/home/${username}";
  home.stateVersion = "26.05";
  programs.git = {
    enable = true;
    settings.user = {
      name = gitName;
      email = gitEmail;
    };
  };
  programs.zsh = {
    enable = true;

    history = {
      path = "${config.home.homeDirectory}/.config/zsh/zhistory";
      size = 5000;
      save = 5000;
      append = true;
      ignoreDups = true;
      ignoreSpace = true;
      share = true;
    };

    initContent = builtins.readFile ./home/.zshrc;

    profileExtra = ''
      if [[ -z "$DISPLAY" && -z "$WAYLAND_DISPLAY" && "$(tty)" == "/dev/tty1" ]]; then
        exec start-hyprland
      fi
    '';

    plugins = [
      {
        name = "sudo";
        src = pkgs.fetchFromGitHub {
          owner = "ohmyzsh";
          repo = "ohmyzsh";
          rev = "f8bf8f0";
          hash = "sha256-5xS5SPNnQTde/2UbOBmjKHiq+nr2Wgj4mt7cNa5m7fs=";
        };
        file = "plugins/sudo/sudo.plugin.zsh";
      }

      {
        name = "fzf-tab";
        src = pkgs.zsh-fzf-tab;
        file = "share/fzf-tab/fzf-tab.plugin.zsh";
      }

      {
        name = "zsh-autosuggestions";
        src = pkgs.zsh-autosuggestions;
        file = "share/zsh-autosuggestions/zsh-autosuggestions.zsh";
      }

      {
        name = "zsh-syntax-highlighting";
        src = pkgs.zsh-syntax-highlighting;
        file = "share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh";
      }

      {
        name = "zsh-history-substring-search";
        src = pkgs.zsh-history-substring-search;
        file = "share/zsh-history-substring-search/zsh-history-substring-search.zsh";
      }
    ];
  };

  programs.tmux = {
    enable = true;
    plugins = with pkgs.tmuxPlugins; [
      {
        plugin = power-theme;
        extraConfig = ''
          set -g @tmux_power_theme 'colour6'
        '';
      }
      vim-tmux-navigator
    ];

    extraConfig = builtins.readFile ./home/.tmux.conf;
  };

  programs.rofi = {
    enable = true;
    plugins = [
      pkgs.rofi-calc
      pkgs.rofi-emoji
    ];
    theme = ./home/rofi/themes/spotlight-dark.rasi;
  };

  programs.uv.enable = true;

  home.activation = {
    # Make nautilus the handler for inode/directory, so xdg-open on a folder and
    # "open containing folder" open it instead of whatever else claims the
    # mimetype. Without this they resolve to cursor.desktop.
    #
    # The desktop entry is org.gnome.Nautilus.desktop (GNOME 47+ renamed it from
    # nautilus.desktop), so xdg-mime needs that exact id. XDG_DATA_DIRS is
    # pointed at the package so the entry resolves regardless of what the
    # activation environment has on PATH.
    #
    # Deliberately not using xdg.mimeApps: that option links mimeapps.list into
    # the store read-only, which would replace the hand-maintained
    # ~/.config/mimeapps.list and break `xdg-mime set-default` for apps.
    setNautilusAsDefault = ''
      export XDG_DATA_DIRS="${pkgs.nautilus}/share:''${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
      current=$(${pkgs.xdg-utils}/bin/xdg-mime query default inode/directory 2>/dev/null || true)
      if [ "$current" != "org.gnome.Nautilus.desktop" ]; then
        ${pkgs.xdg-utils}/bin/xdg-mime default org.gnome.Nautilus.desktop inode/directory || true
      fi
    '';
  };

  qt = {
    enable = true;
    platformTheme = {
      name = "kde";
      package = [
        pkgs.kdePackages.plasma-integration
        pkgs.kdePackages.plasma-integration.qt5
      ];
    };

    kde.settings = {
      kdeglobals = {
        Icons = {
          Theme = "Papirus-Dark";
        };
        General = {
          ColorScheme = "BreezeDark";
        };
        UiSettings = {
          ColorScheme = "BreezeDark";
        };
        KDE = {
          widgetStyle = "breeze";
        };
      };
    };
  };

  xdg.dataFile."color-schemes/BreezeDark.colors".source = "${pkgs.kdePackages.breeze}/share/color-schemes/BreezeDark.colors";

  xdg.userDirs = {
    enable = true;
    createDirectories = true;
  };

  home.pointerCursor = {
    enable = true;
    package = pkgs.rose-pine-cursor;
    name = "BreezeX-RosePine-Linux";
    size = 30;
    x11.enable = true;
    gtk.enable = true;
  };

  gtk = {
    enable = true;
    colorScheme = "dark";

    gtk4.extraConfig = {
      gtk-interface-color-scheme = "dark";
    };

    theme = {
      package = pkgs.gnome-themes-extra;
      name = "Adwaita-dark";
    };

    iconTheme = {
      package = pkgs.papirus-icon-theme;
      name = "Papirus-Dark";
    };
  };

  # xdg-desktop-portal.service has Requisite=graphical-session.target, so the
  # portal (Settings for libadwaita's color scheme, ScreenCast for OBS —
  # issue #14) only comes up while the target is active. The stock target is
  # static with RefuseManualStart=yes and StopWhenUnneeded=yes, so it can
  # only be activated by being wanted; redefining it here (user unit files
  # override the system ones) drops those flags and pulls in the portal.
  #
  # Do NOT want it from default.target: the user manager starts before
  # Hyprland, so the portal would start before Hyprland has imported
  # WAYLAND_DISPLAY / XDG_CURRENT_DESKTOP into the user manager. It would
  # then never select hyprland.portal (UseIn=Hyprland) and never register
  # org.freedesktop.portal.ScreenCast, and units gated on
  # ConditionEnvironment=WAYLAND_DISPLAY (hyprsunset, wpaperd) would be
  # skipped for the whole login. autostart.lua imports the session
  # environment and starts the target from hyprland.start instead — hence
  # the missing [Install] section. (If you ever re-add installation
  # config: systemd.user.targets has no `wantedBy` option, and
  # Install.WantedBy must be a list of strings, or HM silently drops it.)
  systemd.user.targets.graphical-session = {
    Unit.Wants = ["xdg-desktop-portal.service"];
  };

  services.playerctld.enable = true;
  services.cliphist.enable = true;
  services.mako.enable = true;

  programs.hyprlock.enable = true;
  services.hyprsunset.enable = true;

  services.wpaperd.enable = true;
  services.hyprpolkitagent.enable = true;
  services.gnome-keyring.enable = true;

  systemd.user.services.input-remapper-autoload = {
    Unit.Description = "Apply input-remapper autoload presets at login";
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.input-remapper}/bin/input-remapper-control --command autoload";
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = ["default.target"];
  };

  home.file =
    builtins.mapAttrs (name: _: {
      source = ./bin/${name};
      target = "${bin_dir}/${name}";
      executable = true;
    }) (builtins.readDir ./bin)
    // claude_links "agents"
    // claude_links "commands"
    // pi_prompt_links "agents"
    // pi_prompt_links "commands"
    // {".pi/agent/extensions/exa-always-on.ts".source = create_symlink "${dotfiles_root}/home/pi/extensions/exa-always-on.ts";}
    # pi reads MCP servers ONLY from ~/.pi/agent/mcp.json (and project
    # .pi/mcp.json) — it ignores ~/.config/mcp/mcp.json, so programs.mcp alone
    # doesn't reach it (verified with pi 1.10.0: docs/mcp.md and `pi mcp list`).
    # Mirror of the shared programs.mcp servers; edit those, don't use
    # `pi mcp add -g` (this file is a read-only store symlink).
    // {
      ".pi/agent/mcp.json".text = builtins.toJSON {
        mcpServers =
          lib.mapAttrs (
            _: server:
              (
                if server.command != null
                then {command = server.command; args = server.args;}
                else {url = server.url;}
              )
              // lib.optionalAttrs (server.headers != {}) {inherit (server) headers;}
              // lib.optionalAttrs (server.env != {}) {inherit (server) env;}
          ) (lib.filterAttrs (_: server: server.enabled != false) config.programs.mcp.servers);
      };
    };

  programs.pi-coding-agent = {
    enable = true;
    # Writable so pi can save its own state (model choice, `pi install`).
    mutableSettings = true;
    # pi installs npm: sources itself on first run, and needs npm to do so.
    extraPackages = [pkgs.nodejs];
    settings.packages = [
      "npm:pi-exa@0.6.1"
      "npm:pi-lmstudio@1.5.0"
      "npm:pi-plan@0.2.0"
    ];
  };

  # Spotify via spicetify-nix (patched build). Hides the Home page's shelves
  # while keeping its header/filter chips. Selectors are unverified against the
  # live client; check with `spicetify enable-devtools` after a rebuild.
  programs.spicetify = {
    enable = true;
    theme =
      spicetify-nix.legacyPackages.${pkgs.stdenv.hostPlatform.system}.themes.default
      // {
        additionalCss = ''
          [data-testid="home-page"] .main-home-content > section {
            display: none !important;
          }
        '';
      };
  };

  programs.obs-studio.enable = true;

  # mutableSettings merges these keys into the writable ~/.claude/settings.json
  # at activation instead of linking it read-only from the store, so /model and
  # /config can still write to it. Keys not declared here (the gateway token in
  # `env`, model, theme, other enabledPlugins) are left untouched and never enter
  # git or the store. Don't declare secrets or model/theme here: declared values
  # win (so `tui` below is pinned and /config can't keep a different value).
  # The better-claude mods come from the pinned `marketplaces` entry and are
  # enabled through `enabledPlugins`, which merges with the existing entries.
  programs.claude-code = {
    enable = true;
    mutableSettings = true;
    configDir = "${config.home.homeDirectory}/.claude";
    # Merge shared programs.mcp servers (dlai) into Claude as a generated plugin.
    enableMcpIntegration = true;
    marketplaces.better-claude = better_claude;
    settings = {
      enabledPlugins = {
        "context-meter@better-claude" = true;
        "commit@better-claude" = true;
        "time-machine@better-claude" = true;
      };
      statusLine = {
        type = "command";
        command = "${config.home.homeDirectory}/${bin_dir}/claude-statusline";
      };
    };
  };

  programs.waybar = {
    enable = true;
  };

  programs.librewolf = {
    enable = true;
    policies = {
      ExtensionSettings =
        firefoxExtensionSettings
        // {
          # Tokyo Night Dark Theme (AMO guid from the add-on API).
          "{cebd391d-f568-473f-bb6e-698d08ec81ec}" = {
            installation_mode = "force_installed";
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/tokyo-night-dark-theme/latest.xpi";
          };
        };
      PasswordManagerEnabled = false;
      # Dedicated policy: browser.toolbars.bookmarks.visibility is not on the Preferences allowlist.
      DisplayBookmarksToolbar = "never";
      Preferences = {
        # Turn off saved-password suggestions and autofill prompts.
        "signon.rememberSignons" = false;
        "signon.autofillForms" = false;
        "signon.generation.enabled" = false;
      };
    };
    settings = {
      # Make the Tokyo Night theme the active theme.
      "extensions.activeThemeID" = "{cebd391d-f568-473f-bb6e-698d08ec81ec}";
      # Vertical tabs. Set here, not via policy: the Preferences policy only allows the
      # sidebar. prefix from Firefox 151.
      "sidebar.verticalTabs" = true;
    };
  };

  # Chromium policies live in the NixOS module (programs.chromium.extraOpts in
  # configuration.nix); home-manager's module only handles extensions.
  programs.chromium = {
    enable = true;
    extensions = chromiumExtensions;
  };

  programs.foot = {
    enable = true;
    settings = {
      main = {
        font = "JetBrainsMono NF:size=14";
        pad = "10x10";
      };
      bell = {
        system = "no";
        urgent = "no";
      };
      cursor = {
        style = "block";
        blink = "no";
      };
      mouse = {
        hide-when-typing = "yes";
      };
      colors-dark = {
        alpha = 0.6;
        blur = "yes";

        foreground = "c0caf5";
        background = "1a1b26";

        ## Normal/regular colors (color palette 0-7)
        regular0 = "15161E"; # black;
        regular1 = "f7768e"; # red;
        regular2 = "9ece6a"; # green;
        regular3 = "e0af68"; # yellow;
        regular4 = "7aa2f7"; # blue;
        regular5 = "bb9af7"; # magenta;
        regular6 = "7dcfff"; # cyan;
        regular7 = "a9b1d6"; # white;

        ## Bright colors (color palette 8-15)
        bright0 = "414868"; # bright black
        bright1 = "f7768e"; # bright red
        bright2 = "9ece6a"; # bright green
        bright3 = "e0af68"; # bright yellow
        bright4 = "7aa2f7"; # bright blue
        bright5 = "bb9af7"; # bright magenta
        bright6 = "7dcfff"; # bright cyan
        bright7 = "c0caf5"; # bright white

        ## dimmed colors (see foot.ini(5) man page)
        dim0 = "ff9e64";
        dim1 = "db4b4b";
      };
    };
  };

  programs.zathura = {
    enable = true;
    package = pkgs.zathura.override {
      useMupdf = true;
    };
    options = {
      selection-clipboard = "clipboard";
    };
  };

  programs.anki = {
    enable = true;
    style = "anki";
    theme = "dark";

    # Anki cannot persist the AnkiWeb account on its own: this module makes
    # ~/.local/share/Anki2/prefs21.db a symlink into the read-only nix store,
    # and its bundled "home-manager" addon sets `aqt.mw.pm.save = lambda: None`
    # to match. So the credentials are read from outside the store instead, and
    # the module's hm-sync-config addon re-applies them on every profile open.
    #
    # Nothing has to be created up front: the anki-persist-sync-creds addon
    # below writes both files the moment Anki accepts a login, so a machine
    # needs the AnkiWeb prompt exactly once and never asks again.
    #
    # The credentials live in ~/.config/anki, which xdg.configFile symlinks to
    # home/config/anki like every other config dir. Only the two secret files
    # are gitignored (.gitkeep is tracked so the dir survives a fresh clone), so
    # the account never lands in git. See the note in .gitignore.
    # The sync key is not the account password; see issue #19.
    profiles."User 1".sync = {
      usernameFile = "${config.home.homeDirectory}/.config/anki/sync-username";
      keyFile = "${config.home.homeDirectory}/.config/anki/sync-key";
    };

    addons = [
      pkgs.ankiAddons.review-heatmap
      pkgs.ankiAddons.passfail2

      # Mirrors a successful AnkiWeb login into the two files the module's
      # hm-sync-config addon reads back on every profile open. That addon only
      # reads, and Anki's own save is disabled by the module (prefs21.db is a
      # symlink into the read-only store), so without this the account is asked
      # for on every single launch. Anki calls set_sync_key/set_sync_username
      # right after a login succeeds (aqt/sync.py), which is the only moment
      # worth capturing.
      #
      # Both files are chmod 600 and land in home/config/anki, which is
      # gitignored file-by-file, so the account and key stay out of git.
      (pkgs.anki-utils.buildAnkiAddon (finalAttrs: {
        pname = "anki-persist-sync-creds";
        version = "1.0";

        src = pkgs.writeTextDir "__init__.py" ''
          import os
          from pathlib import Path
          from unittest.mock import patch

          import aqt

          USERNAME_FILE = Path("${config.home.homeDirectory}/.config/anki/sync-username")
          KEY_FILE = Path("${config.home.homeDirectory}/.config/anki/sync-key")

          def persist(path: Path, value: str | None) -> None:
              # None means Anki has no account (or just logged out). Leave any
              # stored credential alone rather than blanking the file.
              if not value:
                  return
              path.parent.mkdir(parents=True, exist_ok=True)
              # Create with 0600 from the start, and never widen it on rewrite.
              fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
              with os.fdopen(fd, "w") as f:
                  f.write(value)

          # No self parameter: patch.object installs these on the *instance*,
          # and instance attributes are not descriptors, so they are not bound.
          def set_sync_key(val: str | None) -> None:
              persist(KEY_FILE, val)
              _orig_set_sync_key(val)

          def set_sync_username(val: str | None) -> None:
              persist(USERNAME_FILE, val)
              _orig_set_sync_username(val)

          _orig_set_sync_key = aqt.mw.pm.set_sync_key
          _orig_set_sync_username = aqt.mw.pm.set_sync_username

          # Wrap on the instance rather than the class: the module's own
          # addon replaces pm.save() the same way.
          patch.object(aqt.mw.pm, "set_sync_key", set_sync_key).start()
          patch.object(aqt.mw.pm, "set_sync_username", set_sync_username).start()
        '';
      }))

      (pkgs.anki-utils.buildAnkiAddon (finalAttrs: {
        pname = "more-overview-stats";
        version = "2.1";

        src = pkgs.fetchFromGitHub {
          owner = "patrick-nohira";
          repo = "Anki_More_Overview_Stats";
          rev = "58242a21d1895bdba7a5a2c15781ea10132ab980";
          hash = "sha256-UFT3FBljrCC/WcLjzh61ElPcJURYYgqqQfSVh+ePK0k=";
        };
      }))
    ];
  };

  # Shared MCP servers — single source of truth, written to
  # ~/.config/mcp/mcp.json. opencode (enableMcpIntegration, flat entries) and
  # Claude Code (enableMcpIntegration, generated plugin .mcp.json) merge it in;
  # pi can't read that file (see the mirror under programs.pi-coding-agent).
  # Only dlai lives here; chrome-devtools stays opencode-only in settings.mcp.
  programs.mcp = {
    enable = true;
    servers = {
      "deeplearning-ai" = {
        command = "${dlai_mcp}/bin/dlai-mcp";
        args = ["serve"];
      };
    };
  };

  # opencode-voice-dictation plugin (voice dictation and read-aloud)
  programs.opencode = {
    enable = true;
    mutableSettings = false;
    # Merge shared programs.mcp servers into settings.mcp (settings win).
    enableMcpIntegration = true;
    settings = {
      mcp.servers."chrome-devtools" = {
        type = "local";
        command = [
          "npx"
          "-y"
          "chrome-devtools-mcp@latest"
          "--browserUrl"
          "http://127.0.0.1:9222"
        ];
      };
      # Don't set plugin = [] — let opencode load commands from ~/.config/opencode/commands/
      # and plugins from ~/.config/opencode/plugins/
    };
  };

  # Hex voice dictation — autostart with graphical session via systemd user service
  programs.hex = {
    enable = true;
    autostart = true;
    package = hex.packages.${pkgs.stdenv.hostPlatform.system}.default;
    model = "cohere_transcribe_2";
    installModel = true;
  };

  xdg.configFile =
    builtins.mapAttrs (name: _: {
      source = create_symlink "${dotfiles}/${name}";
      recursive = true;
    }) (removeAttrs (builtins.readDir ./home/config) ["opencode"])
    # Home Manager generates opencode.json; keep the other OpenCode links live.
    // lib.mapAttrs' (name: type:
      lib.nameValuePair "opencode/${name}" {
        source = create_symlink "${dotfiles}/opencode/${name}";
        recursive = type == "directory";
      }) (removeAttrs (builtins.readDir ./home/config/opencode) ["opencode.json"]);

  home.packages = with pkgs; [
    krita
    gimp

    tmux-project-switcher.packages.${pkgs.stdenv.hostPlatform.system}.default

    pipewire.jack # provides pw-jack wrapper for JACK apps on PipeWire

    gnumake
    tree-sitter
    ripgrep
    neovim

    workmux.packages.${pkgs.stdenv.hostPlatform.system}.default
    t3code

    # Nvim LSP's
    typescript-language-server # Typescript LSP
    vscode-langservers-extracted # HTML/CSS/JSON/ESlint LSP
    tailwindcss-language-server # Tailwindcss LSP
    lua-language-server # Lua LSP
    emmet-language-server # Emmet LSP
    pyright # Python LSP
    texlab # Latex LSP
    ltex-ls-plus # Languagetool LSP
    nixd

    # Nvim formatters
    prettier
    stylua
    ruff
    alejandra
    shfmt

    bootdev-cli

    unzip
    psmisc # Provides killall
    yazi
    fzf
    lazygit
    inotify-tools
    bluetui
    btop
    htop
    fastfetch
    gh
    hyprshutdown
    batsignal
    hypridle

    ncdu
    libnotify

    polychromatic

    (zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
      extraPolicies = {
        # Ask where to save each downloaded file.
        PromptForDownloadLocation = true;
        ExtensionSettings = firefoxExtensionSettings;
        PasswordManagerEnabled = false;
      };
      extraPrefs = ''
        pref("extensions.activeThemeID", "firefox-compact-dark@mozilla.org");
        pref("zen.widget.linux.transparency", true);
        pref("zen.theme.disable-lightweight", false);
        lockPref("zen.view.use-single-toolbar", false);
        lockPref("zen.view.compact.enable-at-startup", false);
      '';
    })
    opencode
    opencode-desktop
    wlogout
    localsend
    lmstudio
    obsidian
    papirus-icon-theme

    # Hyprland is not a DE Electron recognizes; without this Cursor skips the OS keyring.
    (code-cursor.override {
      commandLineArgs = "--password-store=gnome-libsecret";
    })

    pavucontrol
    yt-dlp

    ghostty

    playerctl
    brightnessctl
    xdg-desktop-portal-hyprland
    satty
    kdePackages.plasma-integration
    nautilus
    udiskie
    imv
    mpv
    vlc
    hyprpicker
    grim
    slurp
    kdePackages.breeze
    (tesseract.override {
      enableLanguages = ["eng" "spa" "cat" "kor"];
    })
    (stdenv.mkDerivation {
      pname = "zscroll";
      version = "35c50fa";

      src = fetchFromGitHub {
        owner = "noctuid";
        repo = "zscroll";
        rev = "35c50faae2787e13649146bad216e1f6444f13b8";
        hash = "sha256-j9drC3BtQUSHlQf7FWIXBy2PUlPOwBu1sL3JR0nmHzM=";
      };

      buildInputs = [python3];

      dontBuild = true;
      dontConfigure = true;

      installPhase = ''
        mkdir -p $out/bin
        mkdir -p $out/share/man/man1
        mkdir -p $out/share/zsh/site-functions

        cp zscroll $out/bin/zscroll
        chmod +x $out/bin/zscroll

        cp zscroll.1 $out/share/man/man1/zscroll.1

        cp completion/_zscroll $out/share/zsh/site-functions/_zscroll
      '';
    })

    qt5.qtwayland
    qt6.qtwayland

    wl-clipboard

    eza
    bat
    zoxide
    jq

    pnpm
    lazygit
    nixpkgs-fmt
    nodejs
    gcc

    usbimager

    xournalpp
    libreoffice

    go
    python3
    python3Packages.pip

    jre
    tex
    system-config-printer
    simple-scan

    (pkgs.writeShellApplication {
      name = "ns";
      runtimeInputs = with pkgs; [
        fzf
        nix-search-tv
      ];
      text = builtins.readFile "${pkgs.nix-search-tv.src}/nixpkgs.sh";
    })

    davinci-resolve
    audacity
    ffmpeg-full
    proton-authenticator
  ];
}
