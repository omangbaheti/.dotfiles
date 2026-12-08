{ config, pkgs, lib, stable, machine, inputs, ... }:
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
  boot.loader.systemd-boot.enable = lib.mkForce false;
  # boot.loader.systemd-boot.enable = true;
  boot.lanzaboote =
    {
      enable = true;
      pkiBundle = "/var/lib/sbctl";
    };
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelParams = [ "pcie_aspm=off" ];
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
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  services.xserver.videoDrivers = [ "amdgpu" "nvidia" ];
  hardware.nvidia = {
    open = true;  
    modesetting.enable = true;
    powerManagement.enable = true;
    prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true;
      nvidiaBusId  = "PCI:1:0:0";
      amdgpuBusId  = "PCI:6:0:0";
    };
  };
  
  services.xserver.enable = true;

  # Enable the GNOME Desktop Environment.
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.tlp.enable = false;
  services.power-profiles-daemon.enable = true;
  services.pipewire = 
    {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      # If you want to use JACK applications, uncomment this
      #jack.enable = true;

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

services.tailscale.enable = true;

# Open the UDP port for Tailscale
networking.firewall.allowedUDPPorts = [ config.services.tailscale.port ];

# Optional: trust the tailscale interface (skips firewall for tailnet traffic)
networking.firewall.trustedInterfaces = [ "tailscale0" ];


  hardware.i2c.enable = true;
  users.groups.i2c.members = [ "nyx" ];

  
  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.nyx = {
    isNormalUser = true;
    description = "Nyx";
    extraGroups = [ "networkmanager" "wheel" ];
    packages = with pkgs; [];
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
      linux-wallpaperengine
    ];
  
  environment.sessionVariables = {
    XDG_CURRENT_DESKTOP = "niri";
    XDG_SESSION_TYPE = "wayland";
    XDG_SESSION_DESKTOP = "niri";
  };

  # Enable nix-ld so unpatched FHS binaries like the Unity CLI (~/.local/bin/unity)
  # and Unity Hub-installed editors find /lib64/ld-linux-x86-64.so.2 and shared libs.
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
  #services.openssh.enable = true;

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
  system.stateVersion = "26.05"; # Did you read the comment?
}
