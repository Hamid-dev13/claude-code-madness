# Commun à tous les agents de cette machine

<!-- Qui est l'utilisateur, sa langue, son métier : à compléter par l'agent infra à l'amorçage. -->

## Les agents

Un dossier = un agent (`~/<nom>`), chacun avec son `CLAUDE.md`, son `etat.md`, ses skills et sa mémoire. Chacun tourne sous systemd (`claude-agent@<nom>`), en Remote Control : on ouvre ses sessions depuis l'app Claude.

| Agent | Dossier | Rôle |
|---|---|---|
| Infra | `~/infra` | la machine : systemd, reverse proxy, Docker, mises à jour, sauvegardes, création des autres agents |

Sortir de son domaine = le dire, et laisser dans **son propre** dépôt une note pour le bon agent (`note-pour-<agent>.md`, supprimée une fois traitée) plutôt que de toucher son dossier : un travail fait chez un autre sort de son suivi.

## Règles communes

- **Garder l'état, pas l'historique.** Chaque agent a un `etat.md` d'une page (en cours / prochaine action / bloqué par). On le **réécrit** à la fin d'une tâche ou quand la prochaine action change ; on ne l'allonge jamais. L'historique est dans git.
- **Mémoire = décisions, règles, pièges.** Seulement ce qu'on ne retrouve pas dans les fichiers. On corrige une fiche, on n'ajoute pas de paragraphe daté.
- **Chaque dossier d'agent est un dépôt git** ; committer ce qu'on a fini.
- **Secrets** : un dossier par service dans `~/.config/<service>/` (droits 600), jamais dans un dépôt, jamais affichés.
- **Contexte léger.** Lire seulement les morceaux utiles, filtrer les sorties longues. Une session par tâche : une longue session renvoie tout son historique à chaque échange. Les tâches bien délimitées (recherche dans beaucoup de fichiers ou sur le web, vérifications en série) vont à un sous-agent sur un modèle léger ; un grep ou la lecture d'un fichier se font directement.
- **Consommation** : le modèle le plus léger qui suffit. Monter d'un cran pour l'architecture, les bugs difficiles et les livrables qui comptent.
- **Actions irréversibles ou visibles de l'extérieur** (supprimer, publier, envoyer, payer) : demander d'abord.
