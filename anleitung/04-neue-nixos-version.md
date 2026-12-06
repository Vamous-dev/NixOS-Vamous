# Neue NixOS-Version (2× im Jahr: Mai und November)

`system-update` hält dich innerhalb deiner Version (z.B. 26.11) aktuell. Etwa einen Monat
nach jeder neuen Version solltest du wechseln. Die alte Version bekommt ca. 7 Monate Updates.

1. In `~/nixos-config/flake.nix` die Zeile suchen:
   ```nix
   nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
   ```
   und die Zahl ändern, z.B. auf `nixos-27.05`.
2. `system-update`
3. Neu starten.

Geht etwas schief: `system-rollback` und die Zahl wieder zurückändern.

> Lass das am besten Claude machen. Dann wird vorher geprüft, ob Optionen umbenannt wurden.
