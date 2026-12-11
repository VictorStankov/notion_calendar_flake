# Notion Calendar only ships for macOS and Windows. The Windows build is a
# plain Electron app without native modules, so its app.asar runs on the
# nixpkgs Electron once a few win32-only code paths are opened up to Linux.
{
  lib,
  stdenvNoCC,
  fetchurl,
  p7zip,
  asar,
  icoutils,
  makeWrapper,
  copyDesktopItems,
  makeDesktopItem,
  electron_44,
}:
let
  electron = electron_44;
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "notion-calendar";
  version = "1.144.0";

  src = fetchurl {
    url = "https://calendar-desktop-release.notion-static.com/Notion%20Calendar%20Setup%20${finalAttrs.version}.exe";
    hash = "sha256-mMYPxF5jJC2YjQXO5j+Fb0XhfN25E3DKQFJneKy/zYI=";
  };

  nativeBuildInputs = [
    p7zip
    asar
    icoutils
    makeWrapper
    copyDesktopItems
  ];

  # NSIS installer -> app-64.7z -> resources/app.asar
  unpackPhase = ''
    runHook preUnpack
    7z x -y "$src" '$PLUGINSDIR/app-64.7z' > /dev/null
    7z x -y '$PLUGINSDIR/app-64.7z' resources/app.asar > /dev/null
    asar extract resources/app.asar app
    runHook postUnpack
  '';

  sourceRoot = "app";

  # The main bundle is minified, so these target exact snippets; --replace-fail
  # flags any that move on a version bump.
  postPatch = ''
    # Single-instance lock and cron:// deep links (OAuth callbacks) are only
    # wired up for win32; on Linux they arrive the same way, via argv.
    substituteInPlace build/main/main.js \
      --replace-fail \
        'process.platform===`win32`&&!en&&p.default.app.quit()' \
        'process.platform!==`darwin`&&!en&&p.default.app.quit()' \
      --replace-fail \
        'function Sn(e){if(process.platform!==`win32`)return;' \
        'function Sn(e){if(process.platform===`darwin`)return;' \
      --replace-fail \
        'process.platform===`win32`&&(sn(),Sn(t))' \
        'process.platform!==`darwin`&&(sn(),Sn(t))' \
      --replace-fail \
        'process.platform===`win32`&&Sn(process.argv)' \
        'process.platform!==`darwin`&&Sn(process.argv)'

    # Updates come from Nix; report "no update" instead of failing in the UI.
    substituteInPlace build/main/main.js \
      --replace-fail \
        'async function Nr(){let e=await x.autoUpdater.checkForUpdates();' \
        'async function Nr(){return;let e=await x.autoUpdater.checkForUpdates();'
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/notion-calendar
    asar pack . $out/share/notion-calendar/app.asar

    mkdir icons
    icotool -x assets/icon.ico -o icons
    for png in icons/*.png; do
      # icotool names them icon_<index>_<w>x<h>x<bpp>.png
      [[ $png =~ _([0-9]+)x[0-9]+x[0-9]+\.png$ ]]
      size=''${BASH_REMATCH[1]}
      install -Dm644 "$png" $out/share/icons/hicolor/''${size}x''${size}/apps/notion-calendar.png
    done

    makeWrapper ${lib.getExe electron} $out/bin/notion-calendar \
      --add-flags $out/share/notion-calendar/app.asar \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}" \
      --set ELECTRON_FORCE_IS_PACKAGED 1 \
      --inherit-argv0

    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "notion-calendar";
      desktopName = "Notion Calendar";
      comment = finalAttrs.meta.description;
      exec = "notion-calendar %U";
      icon = "notion-calendar";
      categories = [
        "Office"
        "Calendar"
      ];
      mimeTypes = [ "x-scheme-handler/cron" ];
      startupWMClass = "Notion Calendar";
    })
  ];

  meta = {
    description = "Calendar app from Notion (formerly Cron)";
    homepage = "https://www.notion.com/product/calendar";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryBytecode ];
    mainProgram = "notion-calendar";
  };
})
