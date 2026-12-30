{
  config,
  lib,
  pkgs,
  username,
  hyprland,
  ...
}: {
  # Network: iwd for WiFi (impala TUI), systemd-networkd for wired
  networking.networkmanager.enable = false;

  networking.wireless.iwd = {
    enable = true;
    settings = {
      General = {
        EnableNetworkConfiguration = true; # iwd handles DHCP/DNS for WiFi
      };
    };
  };

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # systemd-networkd for wired/Ethernet
  networking.useNetworkd = true;
  systemd.network.enable = true;
  systemd.network.networks = {
    "20-wired" = {
      matchConfig.Name = "en*";
      networkConfig = {
        DHCP = "yes";
        IPv6PrivacyExtensions = true;
      };
    };
  };
  systemd.network.netdevs = {};

  boot.kernelPackages = pkgs.linuxPackages_zen;

  zramSwap = {
    enable = true;
    priority = 100;
    algorithm = "lz4";
    memoryPercent = 50;
  };

  hardware.bluetooth.enable = true;
  # Enable UPower daemon for battery monitoring (required for waybar's upower module)
  services.upower.enable = true;

  time.timeZone = "Europe/Madrid";

  nixpkgs.config.allowUnfree = true;

  # Hyprland binary cache (pre-built binaries, avoids building from source)
  nix.settings.substituters = [
    "https://cache.nixos.org"
    "https://hyprland.cachix.org"
  ];
  nix.settings.trusted-public-keys = [
    "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
    "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
  ];

  security.polkit.enable = true;
  # pkexec needs the setuid wrapper for input-remapper's GUI
  # (pkexec not setuid root -> "pkexec must be setuid root", exit 32512)
  security.polkit.enablePkexecWrapper = true;

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  console = {
    keyMap = "es";
    font = "sun12x22";
  };

  programs.zsh.enable = true;

  programs.bash = {
    enable = true;

    promptInit = ''
      PS1='\[\e[38;5;75m\]\u@\h \[\e[38;5;113m\]\w \[\e[38;5;189m\]\$\[\e[0m\] '
    '';
  };

  # Enables Gnome Keyring to store secrets for applications
  services.gnome.gnome-keyring.enable = true;
  # Unlock gnome-keyring with the login password (ly does not do this by default).
  security.pam.services.ly.enableGnomeKeyring = true;

  # nix-ld: lets dynamically linked non-Nix binaries (e.g. uv-managed Python wheels)
  # find system libraries such as libstdc++.so.6.
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib # provides libstdc++.so.6
      level-zero # libze_loader.so.1 for Strata's Intel (SYCL) engine, run outside an FHS sandbox
      intel-compute-runtime # libze_intel_gpu.so.1, the driver the Level Zero loader dlopens
      ocl-icd # libOpenCL.so.1, the OpenCL ICD loader the Strata engine links against
    ];
  };

  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
    package = hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
  };

  services.pipewire = {
    enable = true;

    alsa.enable = true;
    alsa.support32Bit = true;

    pulse.enable = true;
  };

  security.sudo.extraRules = [
    {
      users = [username];
      commands = [
        {
          command = "/home/${username}/.local/bin/toggle-airplane";
          options = ["NOPASSWD"];
        }
      ];
    }
  ];

  # Enable CUPS to print documents.
  services.printing.enable = true;
  services.avahi = {
    enable = true;
    nssmdns4 = true; # resolve printer .local hostnames
    openFirewall = true; # let UDP 5353 mDNS through the firewall
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.${username} = {
    isNormalUser = true;
    extraGroups = ["wheel" "storage" "docker" "libvirtd"];
    shell = pkgs.zsh;
  };

  # Docker
  virtualisation.docker.enable = true;

  # QEMU/KVM virtualization
  # libvirtd.enable provides the QEMU/KVM runtime support

  # libvirtd for remote management and VM orchestration
  virtualisation.libvirtd.enable = true;

  # virt-manager for graphical VM management
  programs.virt-manager.enable = true;

  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    vim
    wget
    pipewire.jack # provides pw-jack wrapper for JACK apps
    impala
  ];

  # Chromium managed policies. The NixOS module writes them to the managed-policy dirs
  # (/etc/chromium, /etc/opt/chrome, /etc/brave); verify at chromium://policy.
  programs.chromium = {
    enable = true;
    extraOpts = {
      PasswordManagerEnabled = false;
      BookmarkBarEnabled = false;
    };
  };

  # List services that you want to enable:
  hardware.openrazer = {
    enable = true;
    users = [username];
  };

  services.input-remapper.enable = true;
  services.udisks2.enable = true;

  # GIO has no built-in udisaks2 backend, so nothing in GTK/GLib apps (Nautilus)
  # can see or mount removable drives: `gio mount /dev/sdX1` fails with "volume
  # doesn't implement mount" and GVolumeMonitor lists no USB devices. KDE's
  # Solid/KIO talks to udisks2 over D-Bus itself, which is why Dolphin works.
  # gvfs ships the GIO volume monitor that bridges the two
  # (lib/gio/modules/libgioremote-volume-monitor.so ->
  # org.gtk.vfs.UDisks2VolumeMonitor), and it also provides gvfsd, whose
  # D-Bus activation those monitors rely on.
  #
  # The module also adds gvfs's lib/gio/modules to environment.sessionVariables
  # (GIO_EXTRA_MODULES), which pam_env puts into the session env — needed because
  # the GIO modules are not in the compiled-in module dir on NixOS. It pulls in
  # programs.fuse (gvfsd-fuse), systemd/dbus packaging (gvfs-daemon.service) and
  # libmtp. Takes effect in new sessions, so log out/in after rebuilding.
  services.gvfs.enable = true;

  # Enable the OpenSSH daemon. Key-only auth: this box is on a home LAN and the
  # account has a password, so leaving PasswordAuthentication on exposes sshd to
  # LAN-wide brute force for no benefit. Requires ~/.ssh/authorized_keys to be
  # populated before switching, or you will not be able to log in over SSH.
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      MaxAuthTries = 3;
      AllowUsers = [username];
    };
  };

  # Ollama — local LLM server (CPU-only for Iris Xe compatibility)
  services.ollama = {
    enable = true;
    environmentVariables = {
      OLLAMA_GPU_LAYERS = "0";
      OLLAMA_NUM_CTX = "4096";
    };
  };

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    liberation_ttf
    dejavu_fonts
    nerd-fonts.jetbrains-mono
  ];

  nix.settings.experimental-features = ["nix-command" "flakes"];

  # Keep the store from filling the disk: deduplicate on write, collect
  # garbage weekly, and collect during builds when free space drops below min-free.
  nix.settings.auto-optimise-store = true;
  nix.settings.min-free = 10 * 1024 * 1024 * 1024; # 10 GiB
  nix.settings.max-free = 20 * 1024 * 1024 * 1024; # 20 GiB
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };
  system.stateVersion = "26.05"; # Do NOT modfy this
}
