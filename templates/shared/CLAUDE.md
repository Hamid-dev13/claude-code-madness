# Shared by every agent on this machine

<!-- Who the user is, their language, their work: filled in by the infra agent during bootstrap. -->

## The agents

One folder = one agent (`~/<name>`), each with its own `CLAUDE.md`, `state.md`, skills and memory. Each runs under systemd (`claude-agent@<name>`) with Remote Control: its sessions are opened from the Claude app.

| Agent | Folder | Role |
|---|---|---|
| Infra | `~/infra` | the machine: systemd, reverse proxy, Docker, updates, backups, creating the other agents |

Leaving your own domain = say so, and leave a note for the right agent in **your own** repository (`note-for-<agent>.md`, deleted once handled) instead of touching its folder: work done in someone else's folder escapes their tracking.

## Shared rules

- **Keep the state, not the history.** Each agent has a one-page `state.md` (in progress / next action / blocked by). **Rewrite** it at the end of a task or when the next action changes; never append to it. History lives in git.
- **Memory = decisions, rules, pitfalls.** Only what the files don't already say. Fix an entry; don't add a dated paragraph.
- **Every agent folder is a git repository**; commit what you finished.
- **Secrets**: one folder per service in `~/.config/<service>/` (mode 600), never in a repository, never printed.
- **Keep context small.** Read only the parts you need, filter long outputs. One session per task: a long session resends its whole history on every turn. Well-bounded tasks (searching many files or the web, checks in series) go to a subagent on a light model; a grep or reading one file is done directly.
- **Usage**: the lightest model that does the job. Step up for architecture, hard bugs and deliverables that matter.
- **Irreversible or outward-facing actions** (delete, publish, send, pay): ask first.
