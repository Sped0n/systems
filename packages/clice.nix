{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
}:

let
  releases = {
    x86_64-linux = {
      target = "x86_64-unknown-linux-gnu";
      hash = "sha256-8Sw0LohEyJvdX++hvXRCZ/nPhzUni+JmM0M8a/+DP6U=";
    };
    aarch64-linux = {
      target = "aarch64-unknown-linux-gnu";
      hash = "sha256-0ECTn8rvwUsMBv4/o1gvnypTV7v7gQIBB+vHHpP0XGg=";
    };
    aarch64-darwin = {
      target = "aarch64-apple-darwin";
      hash = "sha256-8r/FKdFA4eun5hbYyDKmLff3j0nChjbbb/yTEqL7+XA=";
    };
  };
  release = releases.${stdenvNoCC.hostPlatform.system};
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "clice";
  version = "1.3.2026122809";

  src = fetchurl {
    url = "https://github.com/clice-io/clice/releases/download/v${finalAttrs.version}/clice-${finalAttrs.version}.${release.target}.tar.gz";
    inherit (release) hash;
  };

  nativeBuildInputs = lib.optionals stdenvNoCC.hostPlatform.isLinux [ autoPatchelfHook ];

  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    install -Dm755 bin/clice "$out/bin/clice"
    # clice locates Clang's builtin headers relative to its executable.
    cp -r lib "$out/lib"
    install -Dm644 LICENSE "$out/share/licenses/clice/LICENSE"
    install -Dm644 clice.toml "$out/share/doc/clice/clice.toml"

    runHook postInstall
  '';

  doInstallCheck = stdenvNoCC.buildPlatform.canExecute stdenvNoCC.hostPlatform;
  installCheckPhase = ''
    runHook preInstallCheck
    "$out/bin/clice" --version
    runHook postInstallCheck
  '';

  meta = {
    description = "C and C++ language server and development toolkit";
    homepage = "https://github.com/clice-io/clice";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = builtins.attrNames releases;
    mainProgram = "clice";
  };
})
