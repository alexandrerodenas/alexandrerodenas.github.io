# Hébergement du site sur Raspberry Pi

Prépare la Pi pour servir ce site statique en HTTPS, à côté de GitHub Pages
(qui reste en ligne tant que le DNS n'est pas basculé).

## Architecture

- **Caddy** sert `/srv/site` et obtient/renouvelle seul le certificat Let's Encrypt.
- **site-deploy.timer** (toutes les 5 min) fait un `git fetch` de la branche `develop`
  et republie seulement si elle a changé. Modèle « pull » : aucun accès entrant
  à la Pi n'est nécessaire pour déployer, pas de secret GitHub à stocker.
- **ovh-dynhost.timer** met à jour le DynHost OVH si l'IP publique change
  (inactif si `/etc/ovh-dynhost.env` n'existe pas).
- **harden.sh** : ufw (SSH depuis le LAN seulement, 80/443 ouverts), SSH par clé,
  mises à jour de sécurité auto, fail2ban.

## Prérequis

- Raspberry Pi OS Lite 64 bits (bookworm ou plus récent), à jour, IP locale fixe
  (réservation DHCP sur la box).
- Une clé SSH installée pour ton utilisateur (`ssh-copy-id`), sinon harden.sh
  laisse le mot de passe SSH actif.
- Box : redirection des ports **80** et **443** TCP vers l'IP locale de la Pi.
  Le port 80 est requis pour l'émission du certificat.

## Installation

```bash
git clone https://github.com/alexandrerodenas/alexandrerodenas.github.io.git
cd alexandrerodenas.github.io/deploy/raspberry
sudo cp site.env.example /etc/site-deploy.env && sudo nano /etc/site-deploy.env
# Si IP dynamique :
sudo install -m 600 dynhost.env.example /etc/ovh-dynhost.env && sudo nano /etc/ovh-dynhost.env
sudo ./install.sh
```

Si ton LAN n'est pas en `192.168.x.x`, lancer `sudo LAN_CIDR=10.0.0.0/8 ./harden.sh`.

## Bascule DNS (le jour venu, pas avant)

Tant que le domaine ne pointe pas vers la Pi, Caddy échoue à obtenir le
certificat et réessaie : c'est normal. Pour basculer chez OVH :

1. Zone DNS : enregistrement `A` du domaine (et `www`) vers l'IP publique de la box
   (ou DynHost si IP dynamique). Supprimer les éventuels `A`/`CNAME` vers GitHub Pages.
2. Attendre la propagation, puis `journalctl -u caddy -f` pour voir le certificat arriver.
3. Vérifier `https://<domaine>`.

Retour arrière : remettre les enregistrements GitHub Pages dans la zone OVH.

## Exploitation

```bash
sudo systemctl start site-deploy      # déployer tout de suite
journalctl -u site-deploy -n 20       # derniers déploiements
journalctl -u caddy -n 50             # HTTPS, erreurs
sudo ufw status ; sudo fail2ban-client status sshd
```
