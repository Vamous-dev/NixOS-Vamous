# Standard-Notes-Kommandozeile (sn-cli von Jon Hadfield, AGPL-3.0).
# nixpkgs hat sie nicht. Quelle kommt vom offiziellen Go-Modul-Spiegel
# (proxy.golang.org), dort sind die Dateien unveränderlich und per Hash fest.
{ lib, buildGoModule, fetchurl, unzip }:

let
  stand = "v0.0.0-20261102074300-78e7d4c316d8";
in
buildGoModule {
  pname = "sn-cli";
  version = "0.8.0-unstable-2026-11-02";

  src = fetchurl {
    url = "https://proxy.golang.org/github.com/jonhadfield/sn-cli/@v/${stand}.zip";
    hash = "sha256-lkaI5Q4JdPcnlPL+a/BTi+eLNsxQWk3ACcEqoelWf1U=";
  };
  nativeBuildInputs = [ unzip ];
  sourceRoot = "github.com/jonhadfield/sn-cli@${stand}";

  vendorHash = "sha256-r4ieza2E8sOF/scYFcOHAdVVhUomaoOV7hbDaDiBK8w=";

  subPackages = [ "cmd/sncli" ];
  ldflags = [ "-s" "-w" ];
  doCheck = false; # die Tests brauchen ein echtes Standard-Notes-Konto

  postInstall = ''
    mv $out/bin/sncli $out/bin/sn
  '';

  meta = {
    description = "Kommandozeile für Standard Notes";
    homepage = "https://github.com/jonhadfield/sn-cli";
    license = lib.licenses.agpl3Only;
    mainProgram = "sn";
  };
}
