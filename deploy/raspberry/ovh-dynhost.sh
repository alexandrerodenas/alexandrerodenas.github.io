#!/usr/bin/env bash
# Met à jour l'enregistrement DynHost OVH quand l'IP publique change.
set -euo pipefail
[[ -f /etc/ovh-dynhost.env ]] || exit 0
source /etc/ovh-dynhost.env
[[ "${DYNHOST_ENABLED:-false}" == "true" ]] || exit 0

state=/var/lib/site-deploy/last-ip
ip=$(curl -fsS4 --max-time 10 https://api.ipify.org)
[[ -f "$state" && "$(cat "$state")" == "$ip" ]] && exit 0

resp=$(curl -fsS --max-time 15 -u "$DYNHOST_USER:$DYNHOST_PASSWORD" \
	"https://www.ovh.com/nic/update?system=dyndns&hostname=${DYNHOST_HOSTNAME}&myip=${ip}")
echo "OVH DynHost: $resp"
case "$resp" in good*|nochg*) echo "$ip" > "$state" ;; *) exit 1 ;; esac
