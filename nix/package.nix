# The lock files here are pubspec.lock as JSON. After changing a pubspec.lock, regenerate them:
#   nix run nixpkgs#yq-go -- -o json pubspec.lock > nix/pubspec.lock.json
#   nix run nixpkgs#yq-go -- -o json server/pubspec.lock > nix/server-pubspec.lock.json
{
  lib,
  flutter,
  buildDartApplication,
  stdenvNoCC,
}:

let
  version = "2.10.0";

  web = flutter.buildFlutterApplication {
    pname = "gymmane-web";
    inherit version;
    src = lib.cleanSource ../.;
    pubspecLock = lib.importJSON ./pubspec.lock.json;
    targetFlutterPlatform = "web";
    flutterBuildFlags = [
      "--wasm"
      "--no-web-resources-cdn"
      "--pwa-strategy=none"
    ];
  };

  server = buildDartApplication {
    pname = "gymmane-server";
    inherit version;
    src = lib.cleanSource ../.;
    sourceRoot = "source/server";
    pubspecLock = lib.importJSON ./server-pubspec.lock.json;
    dartEntryPoints."bin/gymmane-server" = "bin/server.dart";
  };
in
# The server finds the web app next to its own binary, so keep them in one folder.
stdenvNoCC.mkDerivation {
  pname = "gymmane";
  inherit version;
  dontUnpack = true;
  installPhase = ''
    mkdir -p $out/share/gymmane $out/bin
    cp ${server}/bin/gymmane-server $out/share/gymmane/
    ln -s ${web} $out/share/gymmane/web
    ln -s $out/share/gymmane/gymmane-server $out/bin/gymmane-server
  '';
  passthru = { inherit web server; };
  meta = {
    description = "GymMane self-hosted: the full app on your own server";
    homepage = "https://github.com/InlitX/GymMane";
    license = lib.licenses.gpl3Only;
    mainProgram = "gymmane-server";
    platforms = lib.platforms.linux;
  };
}
