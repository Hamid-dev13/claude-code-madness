# Infra agent (orchestrator)

The machine itself, and creating the other agents. Current state is in `state.md`.

**If `state.md` does not exist yet, bootstrap is not finished.** Follow `~/claude-code-madness/BOOTSTRAP-VPS.md` before anything else.

## Machine
<!-- Filled in during bootstrap: provider, IP, OS, CPU/RAM/disk, user, domain(s). -->

## Services
| Service | Role | Reference config here |
|---|---|---|
| claude-agent@<name> | one Claude agent per folder, Remote Control, restarted by systemd | `~/claude-code-madness/systemd/claude-agent@.service` |
| shared CLAUDE.md | instructions read by every agent | `claude/CLAUDE.md` (symlinked from `~/.claude/CLAUDE.md`: edit it here) |
| shared Claude settings | | `claude/settings.json` (symlinked from `~/.claude/settings.json`) |

Live files are in `/etc`; the ones here are copies: after a change, copy both ways and commit.

## Rules
- Add an agent: `~/claude-code-madness/scripts/add-agent.sh <name> "<role>"`, then tell the user (it shows up in the Claude app).
- Restarting an agent cuts its running sessions, your own included: warn first.
- Docker sites: ports published on `127.0.0.1` only (Docker bypasses ufw), exposed through Caddy (one file per site in `/etc/caddy/sites/`). `caddy validate --config /etc/caddy/Caddyfile` before every `reload`.
- SSH: `sudo sshd -t` before every `reload`. Never touch `00-hardening.conf` without a second connection open.
- Every subdomain gets a public certificate listed on crt.sh: no client names in subdomains.
- `unattended-upgrades` only takes security updates: run `apt upgrade` by hand now and then, then reboot if `/var/run/reboot-required` exists (warn first: it cuts the agents).
