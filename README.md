# socle

Un VPS où plusieurs agents Claude Code travaillent en continu, chacun dans son domaine, joignables depuis l'app Claude (ordinateur ou téléphone), et relancés tout seuls quand la machine redémarre.

Ce dépôt est le **point de départ** : des scripts relus pour ce qui touche à la sécurité, et des consignes pour que Claude fasse le reste lui-même. On part d'un VPS neuf et de Claude Code installé sur son ordinateur ; on finit avec un orchestrateur sur le VPS qui gère la machine et crée les autres agents.

## L'idée

```
 Ordinateur                          VPS
┌──────────────┐   ssh    ┌──────────────────────────────────────────────┐
│ Claude local ├─────────►│ 1. compte, SSH par clé, pare-feu  (scripts)  │
└──────────────┘          │ 2. Claude Code + connexion au compte          │
   passe la main          │ 3. agent « infra » sous systemd               │
                          │                                              │
 App Claude ◄── Remote ───┤ infra  (orchestrateur) ── crée ──┐           │
 (sessions)     Control   │   Docker, Caddy, sauvegardes     ▼           │
                          │                        ~/prospection  ~/atelier … │
                          └──────────────────────────────────────────────┘
```

1. **Le Claude local prépare la machine** par SSH en suivant [`AMORCAGE-LOCAL.md`](AMORCAGE-LOCAL.md) : compte dédié, SSH par clé uniquement, pare-feu, Claude Code, connexion au compte (l'utilisateur ouvre un lien et recopie un code), puis lancement de l'agent `infra`.
2. **L'orchestrateur termine l'installation** en suivant [`AMORCAGE-VPS.md`](AMORCAGE-VPS.md), en dialogue avec l'utilisateur dans l'app : Docker, reverse proxy, autres agents, sauvegarde.
3. **Ensuite, chaque agent vit sa vie** dans son dossier. Le Claude local n'est plus nécessaire.

Le passage de relais ne demande aucun transfert de fichier ni long prompt envoyé à distance : le rôle de l'orchestrateur est écrit dans le `CLAUDE.md` de son dossier. Ce fichier contient une règle (« si `etat.md` n'existe pas, l'amorçage n'est pas fini ») qui suffit à le lancer dès la première session.

## Un agent = un dossier

```
~/socle/            ce dépôt (référence, scripts)
~/infra/            l'orchestrateur
  CLAUDE.md           son rôle, la machine, ses règles
  etat.md             une page : en cours / prochaine action / bloqué par
  claude/CLAUDE.md    consignes communes à tous les agents  ← lien depuis ~/.claude/CLAUDE.md
  claude/settings.json réglages communs                     ← lien depuis ~/.claude/settings.json
~/<agent>/          un dépôt git par agent : CLAUDE.md, etat.md, ses fichiers
```

- **systemd** : `claude-agent@<nom>` lance `claude remote-control` dans un tmux, dans `~/<nom>`. Il est relancé au démarrage et en cas d'arrêt. Depuis l'app, on ouvre jusqu'à 3 sessions vierges par agent.
- **Contexte propre** : chaque agent ne lit que son `CLAUDE.md` et le commun. L'état tient sur une page qu'on réécrit au lieu de l'allonger, l'historique reste dans git, et la mémoire ne garde que les décisions. Les tâches bien délimitées partent dans des sous-agents sur des modèles légers.
- **Frontières** : un agent ne touche pas au dossier d'un autre. Il laisse une `note-pour-<agent>.md` dans son propre dépôt.

## Ce qu'il faut savoir avant

- **Les agents ont `sudo` sans mot de passe et tournent en `bypassPermissions`.** C'est ce qui leur permet de travailler sans quelqu'un devant l'écran. C'est aussi un vrai pouvoir sur la machine : n'y mettre que ce qu'on accepte de leur confier, et ne jamais réutiliser ce VPS pour autre chose de sensible. Pour une machine de production, voir [claude-ops](https://github.com/Hamid-dev13/claude-ops) : accès par commandes validées côté serveur, sans root.
- Un abonnement Claude (Pro ou Max) est nécessaire pour Remote Control. Plusieurs agents actifs consomment vite la limite hebdomadaire : les règles communes poussent vers le modèle le plus léger qui suffit.
- Les scripts visent **Debian et Ubuntu**. Ailleurs, l'orchestrateur peut s'en inspirer, mais il faut vérifier.
- Docker contourne `ufw` : publier les ports des conteneurs sur `127.0.0.1` seulement et passer par Caddy.

## Contenu

| Fichier | Qui l'utilise | Rôle |
|---|---|---|
| `AMORCAGE-LOCAL.md` | Claude local | VPS neuf → orchestrateur lancé |
| `AMORCAGE-VPS.md` | orchestrateur | Docker, Caddy, agents, sauvegarde |
| `scripts/01-utilisateur.sh` | root | compte des agents, clés SSH, sudo, paquets de base |
| `scripts/02-securite.sh` | root | SSH par clé uniquement, ufw 22/80/443, mises à jour de sécurité |
| `scripts/03-claude.sh` | compte des agents | installe Claude Code |
| `scripts/04-orchestrateur.sh` | compte des agents | service `claude-agent@`, `~/infra`, consignes communes, lance `infra` |
| `scripts/ajouter-agent.sh` | orchestrateur | nouvel agent : dossier, tableau commun, service |
| `scripts/docker.sh`, `scripts/caddy.sh` | orchestrateur | Docker et Caddy depuis leurs dépôts officiels |
| `systemd/claude-agent@.service` | | le service modèle des agents |
| `modeles/` | | CLAUDE.md commun, de l'orchestrateur et d'un agent, `etat.md`, réglages |

Tiré de l'usage réel d'un VPS à sept agents (prospection, portfolio, emploi, missions freelance…).

## Licence

MIT
