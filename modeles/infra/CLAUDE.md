# Agent Infra (orchestrateur)

La machine elle-même, et la création des autres agents. L'état courant est dans `etat.md`.

**Si `etat.md` n'existe pas encore : l'amorçage n'est pas fini.** Suivre `~/socle/AMORCAGE-VPS.md` avant toute autre chose.

## Machine
<!-- Rempli à l'amorçage : hébergeur, IP, système, CPU/RAM/disque, utilisateur, domaine(s). -->

## Services
| Service | Rôle | Config de référence ici |
|---|---|---|
| claude-agent@<nom> | un agent Claude par dossier, Remote Control, relancé par systemd | `~/socle/systemd/claude-agent@.service` |
| CLAUDE.md commun | consignes lues par tous les agents | `claude/CLAUDE.md` (lien symbolique depuis `~/.claude/CLAUDE.md` : on édite ici) |
| réglages Claude communs | | `claude/settings.json` (lien symbolique depuis `~/.claude/settings.json`) |

Les fichiers actifs vivent dans `/etc` ; ceux d'ici sont des copies : après un changement, recopier dans les deux sens et committer.

## Règles
- Ajouter un agent : `~/socle/scripts/ajouter-agent.sh <nom> "<rôle>"`, puis le dire à l'utilisateur (il le verra dans l'app Claude).
- Redémarrer un agent coupe ses sessions en cours, y compris la sienne : prévenir avant.
- Sites Docker : ports publiés sur `127.0.0.1` seulement (Docker contourne ufw), exposés par Caddy (un fichier par site dans `/etc/caddy/sites/`). `caddy validate --config /etc/caddy/Caddyfile` avant tout `reload`.
- SSH : `sudo sshd -t` avant tout `reload`. Ne jamais toucher à `00-durcissement.conf` sans une seconde connexion ouverte.
- Chaque sous-domaine obtient un certificat public listé sur crt.sh : pas de nom de client dans un sous-domaine.
- `unattended-upgrades` ne prend que la sécurité : `apt upgrade` à la main de temps en temps, puis redémarrer si `/var/run/reboot-required` existe (prévenir : ça coupe les agents).
