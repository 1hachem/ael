{
  description = "AEL: Agentic Engineering Language";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = {
    self,
    nixpkgs,
  }: let
    # Prebuilt release binaries. On each release, bump `version` and replace the
    # hashes with the SRI form of the lines in that release's SHA256SUMS:
    #   nix hash convert --hash-algo sha256 --to sri <hex>
    version = "0.2.0";
    targets = {
      x86_64-linux = {
        target = "x86_64-unknown-linux-gnu";
        hash = "sha256-KX4562CLB2/vwgNPBem0CGHXCmY2COK4dEJ9TNEvbSk=";
      };
      aarch64-linux = {
        target = "aarch64-unknown-linux-gnu";
        hash = "sha256-Hi5/I9Cg/xZ1Wgq5SZBabt3aEChxuFl3F6nYDS1Y5fA=";
      };
      aarch64-darwin = {
        target = "aarch64-apple-darwin";
        hash = "sha256-KNmJ2R79EyQEIx9KQqtDxjrbUYwk4MbBg2qik9RgBdw=";
      };
    };

    forAllSystems = f:
      nixpkgs.lib.genAttrs (builtins.attrNames targets)
      (system: f nixpkgs.legacyPackages.${system});

    mkAel = {
      lib,
      stdenv,
      fetchurl,
      autoPatchelfHook,
    }: let
      src = targets.${stdenv.hostPlatform.system} or (throw "ael: unsupported system ${stdenv.hostPlatform.system}");
    in
      stdenv.mkDerivation {
        pname = "ael";
        inherit version;

        src = fetchurl {
          url = "https://github.com/0xff-ai/ael/releases/download/v${version}/ael-${src.target}.tar.gz";
          inherit (src) hash;
        };

        sourceRoot = ".";

        nativeBuildInputs = lib.optionals stdenv.hostPlatform.isLinux [autoPatchelfHook];
        buildInputs = lib.optionals stdenv.hostPlatform.isLinux [stdenv.cc.cc.lib];

        installPhase = ''
          runHook preInstall
          install -Dm755 ael $out/bin/ael
          runHook postInstall
        '';

        doInstallCheck = true;
        installCheckPhase = ''
          runHook preInstallCheck
          $out/bin/ael --version | grep -F ${version}
          runHook postInstallCheck
        '';

        meta = {
          description = "Agentic Engineering Language";
          homepage = "https://github.com/0xff-ai/ael";
          license = lib.licenses.asl20;
          mainProgram = "ael";
          platforms = builtins.attrNames targets;
          sourceProvenance = [lib.sourceTypes.binaryNativeCode];
        };
      };
  in {
    packages = forAllSystems (pkgs: rec {
      ael = pkgs.callPackage mkAel {};
      default = ael;
    });

    overlays.default = final: _prev: {
      ael = final.callPackage mkAel {};
    };

    formatter = forAllSystems (pkgs: pkgs.alejandra);
  };
}
