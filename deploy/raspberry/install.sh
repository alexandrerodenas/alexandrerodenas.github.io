#!/usr/bin/env bash
# Installation sur Raspberry Pi OS / Debian (bookworm ou plus récent).
# Usage : sudo ./install.sh   (depuis deploy/raspberry, après avoir rempli /etc/site-deploy.env)
# Idempotent : peut être relancé sans casse.
set -euo pipefail
cd "$(dirname "$0")"
[[ $EUID -eq 0 ]] || { echo "Lancer avec sudo." >&2; exit 1; }

if [[ ! -f /etc/site-deploy.env ]]; then
	install -m 644 site.env.example /etc/site-deploy.env
	echo "Remplir /etc/site-deploy.env puis relancer ce script."; exit 1
fi
source /etc/site-deploy.env
grep -q 'example.fr' /etc/site-deploy.env && { echo "/etc/site-deploy.env contient encore example.fr." >&2; exit 1; }

echo "== Paquets"
apt-get update -q
apt-get install -y -q git rsync curl ufw fail2ban unattended-upgrades \
	debian-keyring debian-archive-keyring apt-transport-https gpg

echo "== Caddy (dépôt officiel)"
if [[ ! -f /usr/share/keyrings/caddy-stable-archive-keyring.gpg ]]; then
	curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
	curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' > /etc/apt/sources.list.d/caddy-stable.list
	apt-get update -q
fi
apt-get install -y -q caddy

echo "== Utilisateur et dossiers"
id site-deploy &>/dev/null || useradd --system --home /opt/site --shell /usr/sbin/nologin site-deploy
install -d -o site-deploy -g site-deploy /opt/site "$WEB_ROOT"
install -d -o caddy -g caddy /var/log/caddy

echo "== Scripts et services"
install -m 755 deploy.sh /usr/local/bin/site-deploy
install -m 755 ovh-dynhost.sh /usr/local/bin/ovh-dynhost
install -m 644 systemd/site-deploy.{service,timer} systemd/ovh-dynhost.{service,timer} /etc/systemd/system/
install -d /etc/systemd/system/caddy.service.d
install -m 644 systemd/caddy-env.conf /etc/systemd/system/caddy.service.d/site-env.conf
install -m 644 Caddyfile /etc/caddy/Caddyfile
[[ -f /etc/ovh-dynhost.env ]] && chmod 600 /etc/ovh-dynhost.env
systemctl daemon-reload

echo "== Premier déploiement"
systemctl start site-deploy.service
systemctl enable --now site-deploy.timer ovh-dynhost.timer
caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile --envfile /etc/site-deploy.env
systemctl enable caddy && systemctl restart caddy

echo "== Durcissement"
./harden.sh

echo "OK. Vérifier : systemctl status caddy site-deploy.timer ; journalctl -u site-deploy -n 20"
