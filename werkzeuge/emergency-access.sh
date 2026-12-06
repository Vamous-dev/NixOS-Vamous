# emergency-access
# Setzt EINMAL ein Notfall-Passwort für den Verwalter (root).
# Wird dein normales Passwort einmal nicht angenommen:
#   Strg+Alt+F2 → login: root → Notfall-Passwort → passwd nutzer → Strg+Alt+F1
# Das Passwort steht nirgends in der Konfiguration, nur verschlüsselt auf diesem PC.
gelb "Du legst jetzt ein NOTFALL-Passwort an (Benutzer: root)."
echo "  • Nimm etwas anderes als dein normales Passwort."
echo "  • Nur Kleinbuchstaben (ohne y und z) und Ziffern aus der oberen Reihe,"
echo "    dann geht es mit jeder Tastatur-Einstellung."
echo "  • Sofort in Bitwarden speichern (Eintrag: \"PC Notfall-Zugang root\")."
echo
echo "Benutzen im Notfall:  Strg+Alt+F2 → root → Notfall-Passwort → passwd $(id -un) → Strg+Alt+F1"
frage "Jetzt anlegen?" || exit 0
sudo passwd root
gruen "✓ Notfall-Zugang eingerichtet. Anleitung: RETTUNG.md"
