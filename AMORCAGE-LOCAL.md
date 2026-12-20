# Amorçage, côté Claude local

Ce fichier s'adresse au **Claude Code qui tourne sur l'ordinateur de l'utilisateur**. Il prépare un VPS neuf par SSH jusqu'à ce que l'orchestrateur (l'agent `infra`) tourne dessus. Ensuite, c'est l'orchestrateur qui prend la main ; le Claude local a fini.

À l'utilisateur, il suffit de dire à son Claude local :

> Lis https://github.com/Hamid-dev13/socle/blob/main/AMORCAGE-LOCAL.md et fais-le sur mon VPS `<ip>` (accès : `ssh <compte>@<ip>`).

## Règles pour le Claude local

- Une étape à la fois, et vérifier son résultat avant la suivante. Les scripts s'arrêtent net avec un message `ARRÊT :` quand quelque chose ne va pas : le lire, corriger, relancer (ils sont idempotents).
- **Ne jamais fermer la connexion SSH qui marche** avant d'avoir vérifié qu'une nouvelle connexion avec le compte des agents fonctionne.
- Ne rien inventer sur la machine : la lire (`cat /etc/os-release`, `id`, `sudo -n true`).
- Les scripts visent Debian/Ubuntu. Sur autre chose, s'arrêter et en parler à l'utilisateur.

## Étape 0 — Ce qu'il faut savoir avant de commencer

Demander à l'utilisateur, s'il ne l'a pas dit :
1. l'IP du VPS et le compte avec lequel on s'y connecte aujourd'hui (`root`, `ubuntu`, `debian`…) ;
2. le nom du compte qui fera tourner les agents (défaut : réutiliser `ubuntu`/`debian` s'il existe, sinon `agent`) ;
3. le nom et le mail à mettre dans les commits des agents.

Vérifier qu'on entre par clé : `ssh -o BatchMode=yes <compte>@<ip> true`. Si ça échoue, aider l'utilisateur à poser sa clé (`ssh-copy-id <compte>@<ip>`), c'est lui qui tape le mot de passe.

## Étape 1 — Récupérer le socle sur le VPS

```bash
ssh <compte>@<ip> 'sudo apt-get update -qq && sudo apt-get install -y -qq git'
ssh <compte>@<ip> 'git clone https://github.com/Hamid-dev13/socle.git /tmp/socle'
```

Si le VPS n'atteint pas GitHub, copier depuis l'ordinateur : `scp -r <clone local du socle> <compte>@<ip>:/tmp/socle`. SSH marche forcément, puisque tout le reste en dépend.

## Étape 2 — Compte des agents et sécurité

```bash
ssh <compte>@<ip> 'sudo bash /tmp/socle/scripts/01-utilisateur.sh <utilisateur>'
ssh -o BatchMode=yes <utilisateur>@<ip> 'sudo -n true && echo OK'      # DOIT répondre OK
ssh <compte>@<ip> 'sudo bash /tmp/socle/scripts/02-securite.sh <utilisateur>'
ssh -o BatchMode=yes <utilisateur>@<ip> true && echo OK                  # toujours OK après
```

À partir d'ici, tout se fait avec `<utilisateur>`. Placer le socle chez lui, à l'endroit où les CLAUDE.md l'attendent :

```bash
ssh <utilisateur>@<ip> 'git clone https://github.com/Hamid-dev13/socle.git ~/socle || cp -r /tmp/socle ~/socle'
ssh <utilisateur>@<ip> 'git config --global user.name "<nom>" && git config --global user.email "<mail>"'
```

## Étape 3 — Installer Claude Code

```bash
ssh <utilisateur>@<ip> 'bash ~/socle/scripts/03-claude.sh'
```

## Étape 4 — Connecter Claude Code au compte de l'utilisateur

La seule étape où l'utilisateur doit agir : ouvrir un lien et recopier un code. La connexion attend une saisie, on la fait donc tourner dans un tmux sur le VPS, qu'on pilote à distance :

```bash
ssh <utilisateur>@<ip> 'tmux new-session -d -s connexion -x 200 -y 50 "~/.local/bin/claude auth login"'
sleep 5
ssh <utilisateur>@<ip> 'tmux capture-pane -p -J -t connexion'     # lire l'écran
```

- Donner à l'utilisateur **le lien affiché**, en entier (avec `-J`, il n'est pas coupé). Il l'ouvre, se connecte et reçoit un code.
- Si l'écran pose une question avant le lien, répondre avec `tmux send-keys -t connexion '<réponse>' Enter`, puis relire l'écran.
- Quand l'utilisateur donne le code : `ssh <utilisateur>@<ip> "tmux send-keys -t connexion '<code>' Enter"`.
- Vérifier : `ssh <utilisateur>@<ip> '~/.local/bin/claude auth status'` doit contenir `"loggedIn": true`. Puis `tmux kill-session -t connexion`.

## Étape 5 — Lancer l'orchestrateur

```bash
ssh <utilisateur>@<ip> 'bash ~/socle/scripts/04-orchestrateur.sh'
```

Le script installe le service `claude-agent@infra` (relancé à chaque démarrage) et affiche la console de l'agent. Si elle attend une réponse (faire confiance au dossier, activer Remote Control…), la lire et répondre avec `tmux -L agent-infra send-keys -t agent-infra …`, comme à l'étape 4, en demandant à l'utilisateur en cas de doute.

## Étape 6 — Passer la main

Dire à l'utilisateur :

> Ton VPS est prêt. Ouvre l'app Claude (Claude Code → Remote Control) : l'agent **infra** y apparaît. Ouvre-lui une session et dis-lui bonjour : il va finir l'installation (Docker, reverse proxy, autres agents) avec toi.

Le Claude local a fini. Il peut supprimer `/tmp/socle` sur le VPS.
