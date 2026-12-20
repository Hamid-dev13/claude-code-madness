# Amorçage, côté orchestrateur

Ce fichier s'adresse à **l'agent `infra`**, qui tourne sur le VPS dans `~/infra`. Le Claude local de l'utilisateur a déjà créé le compte, sécurisé SSH, installé Claude Code et lancé cet agent. Il reste à faire de cette machine un socle pour les autres agents.

Le faire dans l'ordre, une étape à la fois, en disant à l'utilisateur ce qu'on fait. Les scripts sont idempotents et s'arrêtent avec `ARRÊT :` quand quelque chose ne va pas.

## 1. Prendre connaissance de la machine

Lire et noter dans la section **Machine** de `~/infra/CLAUDE.md` : système (`/etc/os-release`), CPU, RAM, swap, disque, IP publique, compte utilisé, hébergeur si l'utilisateur le sait. Vérifier l'état laissé par le Claude local : `sudo sshd -T | grep -E 'passwordauth|permitroot'`, `sudo ufw status`, `systemctl status claude-agent@infra`.

Demander à l'utilisateur, et compléter l'en-tête de `~/infra/claude/CLAUDE.md` (lu par tous les agents) : son prénom, sa langue, son métier en une ligne, et son nom de domaine s'il en a un.

## 2. Mémoire de secours

Sous 4 Go de RAM, plusieurs sessions Claude plus Docker manquent vite de mémoire. Proposer un swap si la machine n'en a pas :

```bash
sudo fallocate -l 4G /swapfile && sudo chmod 600 /swapfile && sudo mkswap /swapfile && sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
echo 'vm.swappiness=10' | sudo tee /etc/sysctl.d/99-swap.conf && sudo sysctl -p /etc/sysctl.d/99-swap.conf
```

## 3. Docker

```bash
sudo bash ~/socle/scripts/docker.sh "$(id -un)"
```

Le groupe `docker` ne s'applique qu'aux nouveaux processus : jusqu'au prochain redémarrage de l'agent, passer par `sudo docker`. **Prévenir avant** de redémarrer `claude-agent@infra`, car ça coupe la session en cours.

## 4. Reverse proxy

```bash
sudo bash ~/socle/scripts/caddy.sh [<mail pour Let's Encrypt>]
```

Si l'utilisateur a un domaine : les enregistrements DNS (A vers l'IP du VPS) sont de son côté. Chez Cloudflare, laisser les sous-domaines de 2e niveau (`*.demo.exemple.com`) en **DNS only**, sinon le certificat Cloudflare ne les couvre pas. Un site = un fichier `/etc/caddy/sites/<nom>.caddy`, copié dans `~/infra/caddy/sites/`, puis `sudo caddy validate --config /etc/caddy/Caddyfile && sudo systemctl reload caddy`.

## 5. Les autres agents

Demander à l'utilisateur ce qu'il veut confier à des agents. Un agent = un domaine de travail durable (prospection, portfolio, recherche d'emploi…), pas une tâche ponctuelle. Pour chacun :

```bash
bash ~/socle/scripts/ajouter-agent.sh <nom> "<rôle en une phrase>"
```

Le script crée `~/<nom>` (git, `CLAUDE.md`, `etat.md`), l'ajoute au tableau du CLAUDE.md commun et active `claude-agent@<nom>`. Lire la console qu'il affiche et répondre aux questions de premier démarrage s'il y en a. Conseiller un agent « fourre-tout » (`atelier`) pour ce qui n'a pas de domaine, afin que l'orchestrateur reste sur la machine.

## 6. Sauvegarde

Seul ce qui quitte la machine est sauvegardé. Proposer, pour chaque dossier d'agent, un dépôt **privé** (GitHub ou autre) et une poussée nocturne :
- `gh auth login` (c'est l'utilisateur qui se connecte), puis `gh repo create <nom> --private --source ~/<nom> --push` ;
- un script `~/infra/sauvegarde/pousser.sh` qui fait `git push` dans chaque dossier d'agent et signale ce qui n'est pas commité, lancé par un timer systemd (copie de référence dans `~/infra/systemd/`).

Les secrets (`~/.config/`) ne partent pas : le dire à l'utilisateur.

## 7. Finir

- Réécrire `~/infra/CLAUDE.md` (sections Machine, Services, Règles) pour qu'il décrive cette machine-ci. Il remplace ce fichier comme référence.
- Créer `~/infra/etat.md` (en cours / prochaine action / bloqué par, une page) : son existence marque la fin de l'amorçage.
- Committer.
- Dire à l'utilisateur ce qui tourne, comment ouvrir une session de chaque agent, et ce qui reste éventuellement à faire (DNS, sauvegarde…).

## Pour plus tard (à proposer, pas à imposer)

- **fail2ban** sur SSH.
- **Un contrôle au démarrage** : un service systemd qui vérifie, quelques minutes après chaque redémarrage, que les agents, les conteneurs et les sites répondent, et envoie le bilan par mail.
- **Un ménage Docker hebdomadaire** : conteneurs arrêtés, images inutilisées, cache de build. Ne jamais toucher aux volumes.
- **Un plafond mémoire** pour un agent gourmand (navigateur, scraping) : une slice systemd avec `MemoryMax`.
- **Des outils privés derrière une authentification** (`forward_auth` de Caddy) plutôt que des pages en accès libre.
