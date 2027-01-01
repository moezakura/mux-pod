# Development shell for the MuxPod Flutter app.
#
# Usage:
#   nix-shell                          # interactive shell with the toolchain
#   nix-shell --run "flutter pub get"
#   nix-shell --run "flutter analyze"
#   nix-shell --run "flutter test"
#
# Provides the Flutter 3.38 toolchain (bundles Dart 3.10.x, satisfying
# pubspec.yaml `sdk: ^3.10.7` and matching the .mise.toml flutter 3.38.x pin)
# plus the CLI tools Flutter shells out to. Android/iOS SDKs are intentionally
# omitted: this shell targets `flutter pub get`, `flutter analyze` and the
# `flutter test` unit/widget suites, which run on the Dart VM.
{ pkgs ? import <nixpkgs> {
    config = {
      allowUnfree = true;
      android_sdk.accept_license = true;
    };
  }
}:

let
  androidComposition = pkgs.androidenv.composeAndroidPackages {
    cmdLineToolsVersion = "13.0";
    platformToolsVersion = "37.0.4";
    buildToolsVersions = [ "35.0.0" "36.0.0" ];
    platformVersions = [ "33" "34" "35" "36" ];
    includeNDK = true;
    ndkVersions = [ "28.2.13676358" ];
    cmakeVersions = [ "3.22.1" ];
  };
  androidSdk = "${androidComposition.androidsdk}/libexec/android-sdk";
in
pkgs.mkShell {
  name = "muxpod-dev";

  packages = [
    pkgs.jdk17
    pkgs.git
    androidComposition.androidsdk
  ];

  ANDROID_HOME = androidSdk;
  ANDROID_SDK_ROOT = androidSdk;
  JAVA_HOME = pkgs.jdk17.home;
  GRADLE_OPTS = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${androidSdk}/build-tools/36.0.0/aapt2 -Dorg.gradle.vfs.watch=false -Dorg.gradle.daemon=false";

  shellHook = ''
    export PATH="$ANDROID_HOME/platform-tools:$PATH"
    echo "MuxPod dev shell: $(flutter --version 2>/dev/null | head -n1)"
    echo "ANDROID_HOME=$ANDROID_HOME"
  '';
}
