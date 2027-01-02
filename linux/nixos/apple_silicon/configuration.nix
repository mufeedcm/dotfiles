# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, inputs, ... }:

{
  imports =
    [ 
      ./hardware-configuration.nix # Include the results of the hardware scan.
      ./apple-silicon-support      # Include the necessary packages and configuration for Apple Silicon support
    ];

  # hardware and boot
  hardware.asahi.enable = true; # Enable basic nixos-apple-silicon support.
  hardware.bluetooth = {
   enable = true;
   powerOnBoot = true;
  };
  boot = {
    tmp.cleanOnBoot = true;
    loader = { # Use the systemd-boot EFI boot loader.
      systemd-boot = {
        enable = true;
        configurationLimit = 2;
      };
      efi.canTouchEfiVariables = false;
    };
    extraModprobeConfig = "options hid_apple iso_layout=0";  # For ` to < and - to > (for those with US keyboards)
      kernel.sysctl = {
        "vm.swappiness" = 100; # Tells the kernel to actively compress idle/cold pages
        "vm.watermark_boost_factor" = 0;
        "vm.watermark_scale_factor" = 125;
        "vm.page-cluster" = 0;
      };
  };

  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 100;
    priority = 10;
  };

  # nix build and binary cache stuff
  nixpkgs.config.allowUnfree = true;

  nix = {
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
    optimise = {
      automatic = true;
      dates = [ "weekly" ];
    };
    settings = {
      max-jobs = 4;
      cores = 4;
      experimental-features = [ "nix-command" "flakes" ];
      trusted-users = [ "root" "mufeedcm" ];
      extra-substituters = [ "https://mufeedcm-asahi.cachix.org?priority=50" ];
      extra-trusted-public-keys = [
        "mufeedcm-asahi.cachix.org-1:PCJQl6ibRclo0Sp61FQxceROY8M/LfcDojSuffYhzZI="
      ];
    };
  };

  networking = { # networking
    hostName = "mufeedcm";
    networkmanager = {
      enable = true;
      wifi.backend = "iwd";
    };
    # Configure network proxy if necessary
    # proxy.default = "http://user:password@proxy:port/";
    # proxy.noProxy = "127.0.0.1,localhost,internal.domain";

    # Open ports in the firewall.
    # firewall.allowedTCPPorts = [ ... ];
    # firewall.allowedUDPPorts = [ ... ];
    # Or disable the firewall altogether.
    # firewall.enable = false;
  };

  # Time Zone and Locale
  time.timeZone = "Asia/Kolkata"; 
  i18n.defaultLocale = "en_US.UTF-8"; 
  # Select internationalisation properties.
  # console = {
  #   font = "Lat2-Terminus16";
  #   keyMap = "us";
  #   useXkbConfig = true; # use xkb.options in tty.
  # };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.mufeedcm = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" "video" "input" "uinput" ];
    shell = pkgs.zsh;
    # packages = with pkgs; [ # add user only packages
    #   tree
    # ];
  };
  security = {
    sudo.enable = true;
    rtkit.enable = true;
  };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  programs = {
    zsh.enable = true;
    nix-ld.enable = true; # Run unpatched precompiled binaries
    hyprland = {
      enable = true;
      xwayland.enable = true;
    };
    # mtr.enable = true;
    # gnupg.agent = {
    #   enable = true;
    #   enableSSHSupport = true;
    # };
  };

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk];
  };

  environment.sessionVariables = {
    HYPRCURSOR_THEME = "Adwaita";
    HYPRCURSOR_SIZE = "24";
    XCURSOR_THEME = "Adwaita";
    XCURSOR_SIZE = "24";
  };

  fonts = { 
    packages = with pkgs; [
      inter
      nerd-fonts.jetbrains-mono
      noto-fonts
      noto-fonts-color-emoji
      (google-fonts.override { fonts = [ "PatrickHand" "Caveat" ]; })
    ];

    fontconfig = {
      enable = true;
      defaultFonts = {
        serif = [ "Noto Serif" "Noto Color Emoji" ];
        sansSerif = [ "Inter" "Noto Color Emoji" ];
        monospace = [ "JetBrainsMono Nerd Font" "Noto Color Emoji" ];
        emoji = [ "Noto Color Emoji" ];
      };
    };
  };

# List services that you want to enable:
  services = {
    # Enable the X11 windowing system.
    # xserver.enable = true;
    # Configure keymap in X11
    # xserver.xkb.layout = "us";
    # xserver.xkb.options = "eurosign:e,caps:escape";
    #
    # Enable sound.
    # pulseaudio.enable = true;
    # OR
    pipewire = {
      enable = true;
      pulse.enable = true;
      alsa.enable = true;
    };

    # Enable touchpad support (enabled default in most desktopManager).
    # libinput.enable = true;
    #
    # Enable CUPS to print documents.
    # printing.enable = true;
    #
    # Enable the OpenSSH daemon.
    # openssh.enable = true;

    upower.enable = true;                # battery info for waybar and hypridle
    power-profiles-daemon.enable = true; # switch power modes via powerprofilesctl
    gvfs.enable = true;                  # trash & network/virtual mounts in nemo
    udisks2.enable = true;               # auto-mount USB drives in Nemo
    fstrim.enable = true;                

    syncthing = {
      enable = true;
      user = "mufeedcm";
      group = "users";
      dataDir = "/home/mufeedcm/.config/syncthing";
      configDir = "/home/mufeedcm/.config/syncthing";
      openDefaultPorts = true;
    };
  };

  systemd = {
    services.kmonad = {
      description = "kmonad";
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        ExecStart = "${pkgs.kmonad}/bin/kmonad /home/mufeedcm/.config/kmonad/config.kbd";
        Restart = "always";
      };
    };
    user.services.mpd = {
      description = "Music Player Daemon";
      wantedBy = [ "default.target" ];
      serviceConfig = {
        ExecStart = "${pkgs.mpd}/bin/mpd --no-daemon";
        Restart = "on-failure";
      };
    };
  };

# List packages installed in system profile.
# You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
  # main stuff
    git
    gh
    curl
    wget
    unzip
    fd
    ripgrep
    fzf
    zoxide
    tree
    btop
    fastfetch

  # code stuff
    vim
    neovim
    emacs
    tmux
    wezterm

    gcc
    nodejs
    pnpm
    (python3.withPackages (ps: with ps; [
          beautifulsoup4
          reportlab
          requests
    ]))

  # wayland stuff
    waybar
    rofi
    hyprlock
    hypridle
    hyprpaper
    hyprpicker
    hyprsunset
    hyprshot
    swaynotificationcenter
    libnotify
    wl-clipboard
    copyq
    brightnessctl
    playerctl
    adwaita-icon-theme

  # others
    kmonad
    syncthing
    firefox
    nemo
    feh
    zathura
    rnote
    mpd
    mpc
    ncmpcpp
    pwvucontrol
    kicad

  # pdf and doc stuff
    typst
    pandoc
    ghostscript
    exiftool
    qpdf

  # ai stuff
    opencode
    antigravity-cli
    codex
    claude-code
    github-copilot-cli

    inputs.anchal.packages.${pkgs.stdenv.hostPlatform.system}.anchal
  ];


# Copy the NixOS configuration file and link it from the resulting system
# (/run/current-system/configuration.nix). This is useful in case you
# accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

# This option defines the first version of NixOS you have installed on this particular machine,
# and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
#
# Most users should NEVER change this value after the initial install, for any reason,
# even if you've upgraded your system to a new NixOS release.
#
# This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
# so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
# to actually do that.
#
# This value being lower than the current NixOS release does NOT mean your system is
# out of date, out of support, or vulnerable.
#
# Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
# and migrated your data accordingly.
#
# For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.11"; # Did you read the comment?

}
