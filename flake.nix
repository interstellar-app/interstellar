{
  description = "Flutter development environment for Interstellar";
  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    flake-utils.url = "github:numtide/flake-utils";
  };
  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      with import nixpkgs {
        inherit system;
        config = {
          android_sdk.accept_license = true;
          allowUnfree = true;
        };
      }; {
        devShells.default = mkShell {
          nativeBuildInputs = [
            pkg-config
            # Used in scripts/fetch_instances.sh
            jq
          ];
          buildInputs = [
            flutter350
            mpv-unwrapped
            alsa-lib
            libglvnd
            wayland
          ];
        };
        devShells.android =
          let
            androidComposition = androidenv.composeAndroidPackages {
              buildToolsVersions = [ "36.0.0" ];
              platformVersions = [
                "37"
                "36"
                "35"
              ];
              abiVersions = [
                "armeabi-v7a"
                "arm64-v8a"
              ];
              includeNDK = true;
              ndkVersions = [ "28.2.13676358" ];
              cmakeVersions = [ "3.22.1" ];
            };
            androidSdk = androidComposition.androidsdk;
          in
          mkShell {
            ANDROID_SDK_ROOT = "${androidSdk}/libexec/android-sdk";
            buildInputs = [
              flutter350
              androidSdk
              jdk17
            ];
          };
      }
    );
}
