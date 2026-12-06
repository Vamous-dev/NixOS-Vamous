# emergency-access   (old name: notfall-zugang)
# Sets an emergency password for the administrator (root) ONCE.
# If your normal password is ever not accepted:
#   Ctrl+Alt+F2 → login: root → emergency password → passwd nutzer → Ctrl+Alt+F1
# The password is not in the configuration, only encrypted on this PC.
gelb "You are now creating an EMERGENCY password (user: root)."
echo "  • Use something different from your normal password."
echo "  • Only lowercase letters (without y and z) and digits from the top row,"
echo "    so it works with any keyboard layout."
echo "  • Save it in Bitwarden right away (entry: \"PC emergency access root\")."
echo
echo "Use in an emergency:  Ctrl+Alt+F2 → root → emergency password → passwd $(id -un) → Ctrl+Alt+F1"
frage "Create it now?" || exit 0
sudo passwd root
gruen "✓ Emergency access set up. Guide: RETTUNG.md"
