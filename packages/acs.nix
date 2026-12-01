{ buildGo126Module, fetchFromGitHub }:
buildGo126Module {
  pname = "acs";
  version = "0-unstable-2026-12-01";

  src = fetchFromGitHub {
    owner = "Sped0n";
    repo = "acs";
    rev = "4ff0b430f25fbcc3a7e3fc5670713242b6cdddf7";
    hash = "sha256-hkJ0CiU5Uv285QUESXHwO8OWGmRAwcQurarrS8EiHPE=";
  };
  vendorHash = "sha256-yb9ons1/UroR33G4qvWTaBUS2LsYcdHWsEhAZHJQ2Kw=";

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
