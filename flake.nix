{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/master";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "aarch64-darwin"
        "x86_64-darwin"
      ];

      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};

          cleanSrc = pkgs.lib.cleanSourceWith {
            src = ./.;
            filter =
              path: type:
              let
                baseName = baseNameOf path;
              in
              !(baseName == "nix" || baseName == "flake.nix" || baseName == "flake.lock");
          };

          callGrub =
            args:
            pkgs.callPackage ./nix/package.nix (
              {
                localSrc = cleanSrc;
              }
              // args
            );

          grubEfi = callGrub { efiSupport = true; };
          grubEfiX86 = callGrub {
            efiSupport = true;
            efiArchOverride = "x86_64";
          };
        in
        {
          default = grubEfi;
          efi-arm64 = grubEfi;
          efi-x86_64 = grubEfiX86;
        }
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};

          cleanSrc = pkgs.lib.cleanSourceWith {
            src = ./.;
            filter =
              path: type:
              let
                baseName = baseNameOf path;
              in
              !(baseName == "nix" || baseName == "flake.nix" || baseName == "flake.lock");
          };

          callGrub =
            args:
            pkgs.callPackage ./nix/package.nix (
              {
                localSrc = cleanSrc;
              }
              // args
            );

          grubEfi = callGrub { efiSupport = true; };
          grubEfiX86 = callGrub {
            efiSupport = true;
            efiArchOverride = "x86_64";
          };
        in
        {
          default = grubEfi.overrideAttrs (old: {
            shellHook = ''
              echo "GRUB dev shell (arm64-efi target)"
              echo "Run: ./bootstrap --no-git --gnulib-srcdir=\$GNULIB_SRCDIR"
              echo "Then: ./configure \''${configureFlagsArray[@]} \''${configureFlags[*]}"
              echo "Then: make -j$(sysctl -n hw.ncpu)"
            '';
          });
          x86_64 = grubEfiX86.overrideAttrs (old: {
            shellHook = ''
              echo "GRUB dev shell (x86_64-efi target)"
              echo "Run: ./bootstrap --no-git --gnulib-srcdir=\$GNULIB_SRCDIR"
              echo "Then: ./configure \''${configureFlagsArray[@]} \''${configureFlags[*]}"
              echo "Then: make -j$(sysctl -n hw.ncpu)"
            '';
          });
        }
      );
    };
}
