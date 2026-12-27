{ config, lib, pkgs, stable, machine, inputs, ... }:
let
  hostname = machine.host;
  username = machine.username;
  allowUnfree = machine.allowUnfree;
in
{
  nix.settings.experimental-features = ["nix-command" "flakes"];
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ../modules/common-packages.nix 
    ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages;
  networking.hostName = hostname; # Define your hostname.
  #networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";
  
  # Enable networking
  networking.networkmanager.enable = true;
  # networking.useDHCP = false;
  # networking.interfaces.eno1.useDHCP = true;


  nixpkgs.config.allowUnfree = true;

  # Set your time zone.
  # time.timeZone = systemSettings.timezone;

  # Select internationalisation properties.
  # i18n.defaultLocale = systemSettings.defaultLocale;

  # Enable the X11 windowing system.
  services.xserver.enable = true;

  # Enable the GNOME Desktop Environment.
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;
  services.xserver.videoDrivers = [ "modesetting" ];
  # Configure keymap in X11
  services.xserver = 
    {
      xkb.layout = "us";
      xkb.variant = "";
    };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  services.throttled.enable = true;
  security.rtkit.enable = true;
  services.tlp.enable = false;
  services.power-profiles-daemon.enable = true;
  services.pipewire = 
    {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      # Deprecated globally; use `pw-jack` from `pipewire.jack` per-app if needed
      # jack.enable = true;

      # use the example session manager (no others are packaged yet so this is enabled by default,
      # no need to redefine it in your config for now)
      #media-session.enable = true;
    };

  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings.global = {
        overload_tap_timeout = 200; # Milliseconds to register a tap before timeout
      };
      settings.main = {
        compose = "layer(meta)"; # Make the menu key press super
        leftmeta = "overload(meta, macro(leftmeta+z))"; # Make left meta tap open anyrun keybind
      };
    };
  };
  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.fern = 
    {
      isNormalUser = true;
      description = "Fern";
      extraGroups = [ "networkmanager" "wheel" ];
      packages = [];
    };

  fonts.packages = with pkgs.nerd-fonts; 
    [ 
      jetbrains-mono
      ubuntu
      fira-code
      fira-mono
      dejavu-sans-mono
      symbols-only
    ]++ (with pkgs;[
      noto-fonts-monochrome-emoji
    ]);
  fonts.fontconfig.defaultFonts.emoji = [ "Noto Emoji" ];
  
  programs.zsh.enable = true;
  users.defaultUserShell = pkgs.zsh;
  
  programs.niri.enable = true;

  environment.sessionVariables = {
    XDG_CURRENT_DESKTOP = "niri";
    XDG_SESSION_TYPE = "wayland";
    XDG_SESSION_DESKTOP = "niri";
  };
  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      xdg-desktop-portal-gnome
    ];
    config.niri = {
      default = lib.mkForce [ "gtk" "gnome" ];
      "org.freedesktop.impl.portal.ScreenCast" = lib.mkForce [ "gnome" ];
      "org.freedesktop.impl.portal.Screenshot" = lib.mkForce [ "gnome" ];
    };
  };
  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; 
    [
      vscode
      alacritty
      chromium
      qbittorrent
    ];

  # Unity Hub downloads editors as plain FHS binaries: they want
  # /lib64/ld-linux-x86-64.so.2 and a normal /usr/lib. nix-ld supplies the
  # loader and the libs, so the editor runs with no bwrap/steam-run wrapper
  # and without the read-only host /usr partition mounted over NixOS's own.
  # The new Unity CLI (unity.com/install.sh → ~/.local/bin/unity) is also an
  # unpatched ELF, but its own NEEDED entries are only libc/libm/libpthread/
  # libdl/libgcc_s (readelf on 1.1.0); the GUI list below is for the editor.
  # Caveat: while /lib64 is a symlink into the ro /usr mount, tmpfiles cannot
  # place nix-ld's loader there and the host loader wins — unmount /usr first.
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      # direct NEEDED entries of Editor/Unity
      zlib
      libxml2
      udev
      gtk3
      gdk-pixbuf
      glib
      libGL
      libx11
      libxcursor
      libxrandr
      # opened at runtime: audio, input, GPU, a11y, printing
      alsa-lib
      libpulseaudio
      libxext
      libxi
      libxfixes
      libxcomposite
      libxdamage
      libxrender
      libxinerama
      libxscrnsaver
      libxtst
      libxcb
      libxkbcommon
      libdrm
      libgbm
      libepoxy
      cairo
      pango
      harfbuzz
      fontconfig
      freetype
      expat
      dbus
      atk
      at-spi2-atk
      at-spi2-core
      nss
      nspr
      cups
      libsecret
      json-glib
      wayland
      libselinux
      brotli
      libjpeg
      libpng
      icu
    ];
  };

  services.fprintd.enable = false;
  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh.settings = {
    enable = true;
    PasswordAuthentication = false;
    PermitRootLogin = "no";
  };

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.11"; # Did you read the comment?
}
