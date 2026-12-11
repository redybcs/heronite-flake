# Heronite inside an FHS environment (the one Steam itself uses on NixOS), so
# everything it starts finds a normal Linux layout, plus the tools behind its
# features. Heronite is NixOS-aware: for legendary/gogdl/nile and umu it prefers
# the copies on PATH (from nixpkgs) over the builds it would download.
#
# What each tool is for (Heronite works without the optional ones, that
# feature is just unavailable):
{
  steam,
  heronite-unwrapped,
}:
steam.buildRuntimeEnv {
  pname = "heronite-rs";
  inherit (heronite-unwrapped) version;

  extraPkgs =
    pkgs: with pkgs; [
      heronite-unwrapped

      # Stores: Epic, GOG, Amazon (used instead of Heronite's downloads)
      legendary-gl
      gogdl
      nile
      python3 # Heronite's own downloads of these, and the bundled umu

      # Running Windows games: Proton through umu and the Steam Linux Runtime
      umu-launcher
      winetricks
      cabextract # winetricks

      # Game options in its settings
      gamescope
      gamemode
      mangohud
      vulkan-tools # vulkaninfo / vkcube: GPU detection and checks

      # Saves, installs, mods, archives
      ludusavi # save backups
      p7zip
      unzip
      zip
      gnutar
      rsync # moving installed games
      fuse-overlayfs # overlay installs (HERONITE_FUSE_OVERLAYFS)

      # Media: trailers, replay, overlay audio
      ffmpeg
      gpu-screen-recorder
      pulseaudio # pactl

      # Controllers
      antimicrox
      bluez # bluetoothctl

      # Desktop integration
      xdg-utils # opening links/folders
      glib # gsettings (theme/accent)
      zenity
      bubblewrap # sandbox of extension host
      curl
      which
      pciutils
    ];

  extraEnv = {
    # Updates come from the flake (`nix flake update`); the in-app updater
    # can't replace files in the read-only Nix store.
    HERONITE_NO_UPDATE_CHECK = "1";
  };

  runScript = "${heronite-unwrapped}/bin/heronite-rs";

  privateTmp = false;

  extraInstallCommands = ''
    mkdir -p $out/share
    ln -s ${heronite-unwrapped}/share/applications $out/share
    ln -s ${heronite-unwrapped}/share/icons $out/share
    ln -s ${heronite-unwrapped}/share/metainfo $out/share
  '';

  passthru.unwrapped = heronite-unwrapped;

  meta = heronite-unwrapped.meta // {
    mainProgram = "heronite-rs";
  };
}
