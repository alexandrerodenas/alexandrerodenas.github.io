#!/usr/bin/env bash
# Durcissement de base : pare-feu, SSH par clé seulement, mises à jour auto, fail2ban.
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Lancer avec sudo." >&2; exit 1; }

# Pare-feu : SSH seulement depuis le réseau local, web ouvert.
LAN_CIDR=${LAN_CIDR:-192.168.0.0/16}
ufw default deny incoming
ufw default allow outgoing
ufw allow from "$LAN_CIDR" to any port 22 proto tcp
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable

# SSH : clés uniquement, pas de root. Ne s'applique que si une clé est déjà installée.
if compgen -G "/home/*/.ssh/authorized_keys" >/dev/null; then
	cat > /etc/ssh/sshd_config.d/10-hardening.conf <<'CONF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
CONF
	sshd -t && systemctl reload ssh
else
	echo "!! Aucune clé SSH trouvée : mot de passe SSH laissé actif. Ajouter une clé puis relancer." >&2
fi

# Mises à jour de sécurité automatiques.
dpkg-reconfigure -f noninteractive unattended-upgrades

# fail2ban sur sshd (backend systemd, pas de fichier auth.log sur bookworm).
cat > /etc/fail2ban/jail.d/sshd.local <<'CONF'
[sshd]
enabled = true
backend = systemd
maxretry = 5
bantime = 1h
CONF
systemctl enable --now fail2ban
systemctl restart fail2ban
