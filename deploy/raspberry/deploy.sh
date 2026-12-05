#!/usr/bin/env bash
# Récupère la branche configurée et publie le site si elle a changé.
# Lancé par site-deploy.timer (toutes les 5 min) ou à la main : sudo systemctl start site-deploy
set -euo pipefail
source /etc/site-deploy.env

if [[ ! -d "$REPO_DIR/.git" ]]; then
	git clone --branch "$REPO_BRANCH" --single-branch --depth 1 "$REPO_URL" "$REPO_DIR"
	force=1
fi

cd "$REPO_DIR"
before=$(git rev-parse HEAD)
git fetch --depth 1 origin "$REPO_BRANCH"
after=$(git rev-parse FETCH_HEAD)

if [[ "$before" == "$after" && -z "${force:-}" && -f "$WEB_ROOT/index.html" ]]; then
	exit 0
fi

git reset --hard -q FETCH_HEAD
rsync -a --delete --delay-updates \
	--exclude='.git*' --exclude='.idea' --exclude='deploy' --exclude='*.md' \
	"$REPO_DIR"/ "$WEB_ROOT"/
echo "Déployé ${after:0:7} sur $WEB_ROOT"
