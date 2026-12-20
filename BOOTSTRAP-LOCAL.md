# Bootstrap, local side

This file is for **the Claude Code running on the user's computer**. Over SSH, it takes a fresh VPS up to the point where the orchestrator (the `infra` agent) runs on it. Then the orchestrator takes over and the local Claude is done.

All the user has to tell their local Claude:

> Read https://github.com/Hamid-dev13/claude-code-madness/blob/main/BOOTSTRAP-LOCAL.md and do it on my VPS `<ip>` (access: `ssh <account>@<ip>`).

## Rules for the local Claude

- One step at a time; check its result before the next. The scripts stop with a `STOP:` line when something is wrong: read it, fix, run again (they are idempotent).
- **Never close the SSH connection that works** before checking that a new connection with the agents' account works.
- Don't guess about the machine: read it (`cat /etc/os-release`, `id`, `sudo -n true`).
- The scripts target Debian and Ubuntu. On anything else, stop and talk to the user.

## Step 0 — What you need to know first

Ask the user, if they haven't said:
1. the VPS IP and the account used to log in today (`root`, `ubuntu`, `debian`…);
2. the name of the account that will run the agents (default: reuse `ubuntu`/`debian` if it exists, otherwise `agent`);
3. the name and email to put in the agents' commits.

Check that login works with a key: `ssh -o BatchMode=yes <account>@<ip> true`. If it fails, help the user install their key (`ssh-copy-id <account>@<ip>`); they type the password themselves.

## Step 1 — Get this repository onto the VPS

```bash
ssh <account>@<ip> 'sudo apt-get update -qq && sudo apt-get install -y -qq git'
ssh <account>@<ip> 'git clone https://github.com/Hamid-dev13/claude-code-madness.git /tmp/claude-code-madness'
```

If the VPS can't reach GitHub, copy it from the computer: `scp -r <local clone> <account>@<ip>:/tmp/claude-code-madness`. SSH works by definition, since everything else depends on it.

## Step 2 — Agents' account and security

```bash
ssh <account>@<ip> 'sudo bash /tmp/claude-code-madness/scripts/01-user.sh <user>'
ssh -o BatchMode=yes <user>@<ip> 'sudo -n true && echo OK'      # MUST print OK
ssh <account>@<ip> 'sudo bash /tmp/claude-code-madness/scripts/02-security.sh <user>'
ssh -o BatchMode=yes <user>@<ip> true && echo OK                 # still OK afterwards
```

From here on, everything runs as `<user>`. Put the repository in its home, where the CLAUDE.md files expect it:

```bash
ssh <user>@<ip> 'git clone https://github.com/Hamid-dev13/claude-code-madness.git ~/claude-code-madness || cp -r /tmp/claude-code-madness ~/claude-code-madness'
ssh <user>@<ip> 'git config --global user.name "<name>" && git config --global user.email "<email>"'
```

## Step 3 — Install Claude Code

```bash
ssh <user>@<ip> 'bash ~/claude-code-madness/scripts/03-claude.sh'
```

## Step 4 — Log Claude Code in to the user's account

The only step where the user has to act: open a link and copy back a code. Login waits for input, so run it in a tmux session on the VPS and drive it remotely:

```bash
ssh <user>@<ip> 'tmux new-session -d -s login -x 200 -y 50 "~/.local/bin/claude auth login"'
sleep 5
ssh <user>@<ip> 'tmux capture-pane -p -J -t login'      # read the screen
```

- Give the user **the link shown**, in full (`-J` keeps it in one piece). They open it, sign in and get a code.
- If the screen asks something before the link, answer with `tmux send-keys -t login '<answer>' Enter`, then read the screen again.
- When the user gives you the code: `ssh <user>@<ip> "tmux send-keys -t login '<code>' Enter"`.
- Check: `ssh <user>@<ip> '~/.local/bin/claude auth status'` must contain `"loggedIn": true`. Then `tmux kill-session -t login`.

## Step 5 — Start the orchestrator

```bash
ssh <user>@<ip> 'bash ~/claude-code-madness/scripts/04-orchestrator.sh'
```

The script installs the `claude-agent@infra` service (restarted on every boot) and prints the agent's console. If it waits for an answer (trust this folder, enable Remote Control…), read it and answer with `tmux -L agent-infra send-keys -t agent-infra …` as in step 4, asking the user when in doubt.

## Step 6 — Hand over

Tell the user:

> Your VPS is ready. Open the Claude app (Claude Code → Remote Control): the **infra** agent is there. Open a session and say hello: it will finish the setup with you (Docker, reverse proxy, other agents).

The local Claude is done. It can delete `/tmp/claude-code-madness` on the VPS.
