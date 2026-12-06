# system-backup
# Uploads your configuration (with its full history) to GitHub.
# persoenlich.nix is never uploaded. Old name: system-sichern
zum_ordner
if ! git remote get-url origin >/dev/null 2>&1 && [[ -z "$(git config nixos.originPausiert || true)" ]]; then
  gelb "No GitHub repository connected yet."
  echo "   Connect once with:  github-connect https://github.com/NAME/REPO"
  exit 1
fi
git_autor_setzen
github_hochladen || exit 1
