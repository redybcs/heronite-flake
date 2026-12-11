# Heronite built from source, following the latest commit on its main branch.
# The source is the flake input `heronite-src`; `nix flake update` moves it to
# the newest commit. No hashes to maintain: Cargo.lock (which has no git
# dependencies) is read straight from the source.
{
  lib,
  rustPlatform,
  src,
  rev ? "unknown",
  lastModifiedDate ? "19700101000000",
  pkg-config,
  cmake,
  wrapGAppsHook3,
  libxkbcommon,
  libxcb,
  libx11,
  wayland,
  systemdLibs,
  fontconfig,
  freetype,
  gtk3,
  webkitgtk_4_1,
  libsoup_3,
  glib-networking,
  vulkan-loader,
  libGL,
  sqlite,
  gst_all_1,
}:
let
  cargoToml = lib.importTOML "${src}/Cargo.toml";
  baseVersion = cargoToml.workspace.package.version;
  date = builtins.substring 0 8 lastModifiedDate;
in
rustPlatform.buildRustPackage {
  pname = "heronite";
  version = "${baseVersion}-unstable-${date}";
  inherit src;

  cargoLock.lockFile = "${src}/Cargo.lock";

  # Upstream links with clang + lld (.cargo/config.toml); Nix's default linker
  # works fine and avoids depending on that setup.
  postPatch = ''
    rm -f .cargo/config.toml
  '';

  nativeBuildInputs = [
    pkg-config
    cmake
    rustPlatform.bindgenHook
    wrapGAppsHook3
  ];
  dontUseCmakeConfigure = true;

  buildInputs = [
    libxkbcommon
    libxcb
    libx11
    wayland
    systemdLibs # libudev
    fontconfig
    freetype
    gtk3
    webkitgtk_4_1
    libsoup_3
    glib-networking
    sqlite # libsqlite3, linked by heronite-rs
    # GStreamer for WebKitGTK (heronite-epic-login's login window);
    # wrapGAppsHook3 points the programs at these plugins.
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base # appsink
    gst_all_1.gst-plugins-good
    gst_all_1.gst-plugins-bad
  ];

  # Same three binaries the official release ships
  cargoBuildFlags = [
    "-p" "heronite"
    "-p" "heronite-epic-login"
    "-p" "heronite-ext-host"
  ];
  doCheck = false;

  postInstall = ''
    id=app.heronite.Heronite
    install -Dm644 packaging/linux/$id.desktop $out/share/applications/$id.desktop
    install -Dm644 packaging/linux/$id.png $out/share/icons/hicolor/256x256/apps/$id.png
    install -Dm644 packaging/linux/$id.metainfo.xml $out/share/metainfo/$id.metainfo.xml
  '';

  # GPUI loads Vulkan, Wayland and xkbcommon at runtime with dlopen
  # (wrapGAppsHook3 turns bin/heronite-rs into a small wrapper, so patch the
  # real program behind it.)
  postFixup = ''
    real=$out/bin/.heronite-rs-wrapped
    [ -f "$real" ] || real=$out/bin/heronite-rs
    patchelf --add-rpath ${
      lib.makeLibraryPath [ vulkan-loader wayland libxkbcommon libxcb libx11 libGL ]
    } $real
  '';

  passthru = { inherit rev; };

  meta = {
    description = "Light Linux game launcher (Steam, Epic, GOG, Amazon, emulators), built from git";
    homepage = "https://github.com/RafaelGoulartB/Heronite";
    license = lib.licenses.gpl3Only;
    mainProgram = "heronite-rs";
    platforms = [ "x86_64-linux" ];
  };
}
