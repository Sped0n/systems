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
      hash = "sha256-2AT2SPCtkwvdm1iO/9Veo7fcOFfCZuniH8sOQ+FtgKo=";
    };
    aarch64-linux = {
      target = "aarch64-unknown-linux-gnu";
      hash = "sha256-XsRzBKhpSnypyXdiV789aL9SypMCl5T4+SeSUviE0RE=";
    };
    x86_64-darwin = {
      target = "x86_64-apple-darwin";
      hash = "sha256-/eF+cKIaLJJoy05uHHB4G5f8oiTV3tVrDTO/qBm4wtY=";
    };
    aarch64-darwin = {
      target = "aarch64-apple-darwin";
      hash = "sha256-qkcujVHHQC6JlIBvKDh3UFdYpTbi/TF4y9jM1Yf714Q=";
    };
  };
  release = releases.${stdenvNoCC.hostPlatform.system};
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "clice";
  version = "1.1.2026120403";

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
