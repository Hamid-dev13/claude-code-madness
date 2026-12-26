# Bootstrap, orchestrator side

This file is for **the `infra` agent**, running on the VPS in `~/infra`. The user's local Claude has already created the account, locked SSH down, installed Claude Code and started this agent. What's left: turn this machine into a home for the other agents.

Go in order, one step at a time, telling the user what you're doing. The scripts are idempotent and stop with `STOP:` when something is wrong.

## 1. Get to know the machine

Read and write down in the **Machine** section of `~/infra/CLAUDE.md`: OS (`/etc/os-release`), CPU, RAM, swap, disk, public IP, account in use, provider if the user knows it. Check what the local Claude left: `sudo sshd -T | grep -E 'passwordauth|permitroot'`, `sudo ufw status`, `systemctl status claude-agent@infra`.

Ask the user, and fill in the header of `~/infra/claude/CLAUDE.md` (read by every agent): their first name, their language, their work in one line, and their domain name if they have one.

## 2. Memory headroom

Under 4 GB of RAM, a few Claude sessions plus Docker run out of memory fast. Offer a swap file if there is none:

```bash
sudo fallocate -l 4G /swapfile && sudo chmod 600 /swapfile && sudo mkswap /swapfile && sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
echo 'vm.swappiness=10' | sudo tee /etc/sysctl.d/99-swap.conf && sudo sysctl -p /etc/sysctl.d/99-swap.conf
```

## 3. Docker

```bash
sudo bash ~/claude-code-madness/scripts/docker.sh "$(id -un)"
```

The `docker` group only applies to new processes: until this agent restarts, use `sudo docker`. **Warn before** restarting `claude-agent@infra`: it cuts the current session.

## 4. Reverse proxy

```bash
sudo bash ~/claude-code-madness/scripts/caddy.sh [<email for Let's Encrypt>]
```

Only if the user wants to host websites: this script is also what opens ports 80 and 443 in the firewall. Agents alone need no open port.

If the user has a domain, the DNS records (A to the VPS IP) are on their side. At Cloudflare, keep second-level subdomains (`*.demo.example.com`) **DNS only**, otherwise Cloudflare's certificate doesn't cover them. One site = one file `/etc/caddy/sites/<name>.caddy`, copied into `~/infra/caddy/sites/`, then `sudo caddy validate --config /etc/caddy/Caddyfile && sudo systemctl reload caddy`.

## 5. The other agents

Ask the user what they want to hand over to agents. An agent = a lasting area of work (a website, a backend, documentation…), not a one-off task. For each:

```bash
bash ~/claude-code-madness/scripts/add-agent.sh <name> "<role in one sentence>"
```

The script creates `~/<name>` (git, `CLAUDE.md`, `state.md`), adds it to the shared CLAUDE.md table and enables `claude-agent@<name>`. Read the console it prints and answer any first-start question. Suggest a catch-all agent (`workshop`) for whatever has no area, so the orchestrator stays on the machine.

## 6. Backups

Only what leaves the machine is backed up. Offer, for each agent folder, a **private** repository (GitHub or other) and a nightly push:
- `gh auth login` (the user signs in), then `gh repo create <name> --private --source ~/<name> --push`;
- a script `~/infra/backup/push.sh` that runs `git push` in every agent folder and reports what isn't committed, run by a systemd timer (reference copy in `~/infra/systemd/`).

Secrets (`~/.config/`) don't leave the machine: tell the user.

## 7. Finish

- Rewrite `~/infra/CLAUDE.md` (Machine, Services, Rules) so it describes this machine. From now on it is the reference, not this file.
- Create `~/infra/state.md` (in progress / next action / blocked by, one page): its existence marks the end of bootstrap.
- Commit.
- Tell the user what runs, how to open a session with each agent, and what's left to do, if anything (DNS, backups…).

## Later (offer, don't impose)

- **fail2ban** on SSH.
- **A boot check**: a systemd service that checks, a few minutes after each reboot, that agents, containers and sites answer, and emails the report.
- **A weekly Docker cleanup**: stopped containers, unused images, build cache. Never volumes.
- **A memory cap** for a hungry agent (browser, scraping): a systemd slice with `MemoryMax`.
- **Private tools behind authentication** (Caddy's `forward_auth`) rather than open pages.
