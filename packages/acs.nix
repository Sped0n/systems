{ buildGo126Module, fetchFromGitHub }:
buildGo126Module {
  pname = "acs";
  version = "0-unstable-2026-12-02";

  src = fetchFromGitHub {
    owner = "Sped0n";
    repo = "acs";
    rev = "35094fb807dcd079b30ddab35eca76f8a5dce665";
    hash = "sha256-PxCnOOjvxCIOnGyaMZGJQJnCovDHA6NuUB0NqlLJwbs=";
  };
  vendorHash = "sha256-yb9ons1/UroR33G4qvWTaBUS2LsYcdHWsEhAZHJQ2Kw=";

  postInstall = ''
    ln -s acs "$out/bin/acsctl"
  '';

  meta = {
    description = "Cache server for Forgejo Runner";
    homepage = "https://github.com/Sped0n/acs";
    mainProgram = "acs";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
      "aarch64-darwin"
    ];
  };
}
