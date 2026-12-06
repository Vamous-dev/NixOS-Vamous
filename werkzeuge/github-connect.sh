# github-connect https://github.com/NAME/REPO
# Connects your configuration to your GitHub repository once and uploads it
# with its full history. persoenlich.nix stays private. Old name: github-verbinden
zum_ordner
adresse="${1:-}"
if [[ ! "$adresse" =~ ^https://github\.com/[^/]+/[^/]+$ ]]; then
  rot "Please run it like this:  github-connect https://github.com/YOURNAME/nixos-config"
  exit 1
fi
adresse="${adresse%.git}.git"
if ! gh auth status >/dev/null 2>&1; then
  info "Sign in to GitHub once (a browser opens, enter the code):"
  gh auth login --hostname github.com --git-protocol https --web
fi
gh auth setup-git
if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "$adresse"
else
  git remote add origin "$adresse"
fi
protokoll "GITHUB connected: $adresse"
git_autor_setzen
if github_hochladen; then
  gruen "✅ Connected. From now on  system-apply  uploads every change automatically."
else
  echo "   Does the repository exist? (create it empty on github.com/new)"
  exit 1
fi
