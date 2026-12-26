# claude-code-madness

A VPS where several Claude Code agents work around the clock, each in its own folder, reachable from the Claude app on your phone or desktop, and back on their own after a reboot. This repository takes a blank machine and installs a first agent that runs the machine and creates the others.

<p align="center"><img src="docs/machine.svg" alt="The VPS: agents under systemd connect out to Anthropic's Remote Control relay, so no port is opened for Claude. Web traffic goes through Caddy to Docker containers bound to 127.0.0.1. The local Claude only uses SSH to bootstrap." width="100%"></p>

Your Claude Code no longer depends on your computer. Close the laptop, lose your connection: the agents keep working on the server, and you talk to them from your phone through Remote Control, with no SSH session to keep open.

## Getting started

You need a fresh Debian or Ubuntu VPS you can reach over SSH, a Claude Pro or Max subscription, and Claude Code on your own computer. Tell your local Claude:

> Read https://github.com/Hamid-dev13/claude-code-madness/blob/main/BOOTSTRAP-LOCAL.md and do it on my VPS `<ip>` (access: `ssh <account>@<ip>`).

<p align="center"><img src="docs/handover.svg" alt="Timeline: the local Claude prepares the machine over SSH, you give it the login code, it starts the infra agent, and infra carries on alone by reading its own CLAUDE.md." width="100%"></p>

You step in twice: once to open the login link and paste the code back, once to say hello to the `infra` agent in the app. The handover sends no prompt and copies no instructions over. The local Claude starts an agent whose `CLAUDE.md` says *"if `state.md` doesn't exist, bootstrap isn't finished: follow `BOOTSTRAP-VPS.md`"*. From there, `infra` installs Docker and Caddy with you, offers swap and backups, and creates the agents you ask for.

## One agent, one folder

<p align="center"><img src="docs/agent.svg" alt="Three fresh sessions of the same agent read the same files: the shared instructions, the agent's role, and a one-page state. History stays in git; agents talk through notes." width="100%"></p>

Every session starts empty on purpose. It picks up the work by reading files, not a long conversation, so context stays small after months of use. Three rules make that work:

- **`state.md` is one page, rewritten, never appended to.** In progress, next action, blocked by. History lives in git.
- **Agents don't touch each other's folders.** An agent that needs something from another leaves `note-for-<agent>.md` in its own repository, and deletes it once handled.
- **Shared rules live in one file**, `~/infra/claude/CLAUDE.md`, symlinked from `~/.claude/CLAUDE.md` and versioned by the orchestrator.

Adding an agent is one command, which the orchestrator runs for you:

```bash
~/claude-code-madness/scripts/add-agent.sh website "maintains the website: content, fixes, deployments"
```

## Decisions

**Scripts for security, Claude for the rest.** Creating the user, locking SSH down and closing the firewall are shell scripts you can read before running. They refuse to disable password login while the user has no key, so you can't lock yourself out. Claude runs them and handles whatever differs from one provider to another.

**Remote Control instead of an open port.** Each agent runs `claude remote-control` and connects *out* to Anthropic. Nothing listens for Claude on the VPS: the firewall lets in SSH only, and 80/443 open when you install Caddy to host websites.

**systemd + tmux, nothing custom.** `claude-agent@<name>` is a template unit that starts Claude in a tmux session in `~/<name>`, restarts it if it dies, and brings it back on boot. `tmux -L agent-<name> attach` shows its console.

**Docker behind Caddy, on 127.0.0.1.** Docker writes its own iptables rules and bypasses ufw, so containers only publish on localhost and Caddy handles TLS.

## What it costs, what it risks

- **Agents have passwordless sudo and run in `bypassPermissions` mode.** That is what lets them work with nobody watching. It is also real power over the machine: only put there what you accept to hand over, and don't reuse the VPS for anything sensitive. For a production server, see [claude-ops](https://github.com/Hamid-dev13/claude-ops): access through server-side validated commands, no root.
- **Several active agents burn through the weekly limit of a subscription.** The shared rules push toward the lightest model that does the job, short sessions and subagents for bounded tasks.
- **Pitfalls we actually hit:**
  - the provider's `50-cloud-init.conf` turned password login back on, which is why the hardening file is named `00-` (sshd keeps the first value it reads);
  - Caddy 2.6 from the distribution failed on ZeroSSL and hung recent Chromium over HTTP/3, which is why we use the official repository;
  - Docker bypassed the firewall.

## What's in here

| File | Used by | Does |
|---|---|---|
| [`BOOTSTRAP-LOCAL.md`](BOOTSTRAP-LOCAL.md) | your local Claude | fresh VPS → orchestrator running |
| [`BOOTSTRAP-VPS.md`](BOOTSTRAP-VPS.md) | the orchestrator | Docker, Caddy, agents, backups |
| `scripts/01-user.sh` | root | agents' account, SSH keys, sudo, base packages |
| `scripts/02-security.sh` | root | key-only SSH, firewall (22 only), security updates |
| `scripts/03-claude.sh` | agents' account | installs Claude Code |
| `scripts/04-orchestrator.sh` | agents' account | `claude-agent@` unit, `~/infra`, shared instructions, starts `infra` |
| `scripts/add-agent.sh` | orchestrator | new agent: folder, shared table, service |
| `scripts/docker.sh`, `scripts/caddy.sh` | orchestrator | Docker and Caddy from their official repositories; Caddy opens 80/443 |
| `systemd/claude-agent@.service` | | the agents' template unit |
| `templates/` | | shared, orchestrator and agent `CLAUDE.md`, `state.md`, settings |

## License

MIT
