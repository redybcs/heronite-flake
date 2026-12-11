# Heronite (https://github.com/RafaelGoulartB/Heronite), packaged from its
# official release AppImage. Version and hash live in ./sources.json, which
# ./update.sh (and the GitHub Action) keeps current.
{
  lib,
  appimageTools,
  fetchurl,
}:
let
  info = lib.importJSON ./sources.json;
  pname = "heronite";
  inherit (info) version;

  src = fetchurl {
    inherit (info) url hash;
  };

  contents = appimageTools.extractType2 { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  # Add libraries here if Heronite complains about a missing .so at runtime.
  extraPkgs = pkgs: [ ];

  extraInstallCommands = ''
    # Desktop entry, so it shows up in the app menu
    desktop=$(find ${contents} -maxdepth 1 -name '*.desktop' | head -n1)
    if [ -n "$desktop" ]; then
      install -Dm444 "$desktop" $out/share/applications/heronite.desktop
      substituteInPlace $out/share/applications/heronite.desktop \
        --replace-quiet 'Exec=AppRun' 'Exec=heronite'
      sed -i -E 's|^Exec=[^ ]+|Exec=heronite|' $out/share/applications/heronite.desktop
    fi

    # Icons
    if [ -d ${contents}/usr/share/icons ]; then
      mkdir -p $out/share
      cp -r ${contents}/usr/share/icons $out/share/
    elif [ -e ${contents}/.DirIcon ]; then
      install -Dm444 ${contents}/.DirIcon $out/share/pixmaps/heronite.png
      [ -f $out/share/applications/heronite.desktop ] && \
        sed -i -E 's|^Icon=.*|Icon=heronite|' $out/share/applications/heronite.desktop
    fi
  '';

  meta = {
    description = "Light Linux game launcher (Steam, Epic, GOG, Amazon, emulators)";
    homepage = "https://github.com/RafaelGoulartB/Heronite";
    license = lib.licenses.gpl3Only;
    mainProgram = "heronite";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
