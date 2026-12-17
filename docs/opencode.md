# OpenCode with the desktop's model

`opencode-local` runs OpenCode against the Qwen model served by Ollama on the
desktop, over an SSH tunnel. Configuration: `opencode/opencode.json`,
`home/opencode.nix`, and the launcher `scripts/opencode-local.sh`.

## Using it

Run `opencode-local` in the directory you want to work in. It:

1. Opens (or reuses) an SSH tunnel from local port 11435 to port 11435 on
   `spenser@192.168.4.209`. That port is the Qwen Ollama instance; 11434 is an
   older one.
2. Checks that `qwen3.8:27b` is available.
3. Starts OpenCode.

`opencode-local --stop-tunnel` stops the tunnel for every session using it.
Plain `opencode` uses the same configuration but expects the tunnel to be up
already.

## Requirements

- The desktop is awake and reachable (LAN or VPN).
- An SSH key the desktop accepts at `~/.ssh/id_ed25519_desktop`, or set
  `OPENCODE_OLLAMA_SSH_IDENTITY`. An encrypted key must be unlocked in the SSH
  agent; the launcher never prompts for a password.
- The desktop's host key is already trusted.
- `OPENCODE_OLLAMA_SSH_HOST` overrides the host (for example a VPN address).
  Stop the tunnel before changing either variable.

## How the tunnel behaves

`autossh` supervises the tunnel and keeps running after OpenCode exits. A dead
connection is noticed within about 90 seconds and reconnected with backoff, so
it recovers after sleep or a network change. A reply that was being generated
when the connection dropped may need retrying. The supervisor's PID, lock, and
log (`ollama-autossh.log`) are in `~/.cache/opencode`.

## Settings

- Only the `home` provider (the desktop) is enabled, including for background
  tasks.
- 32768 tokens of context, up to 8192 output tokens; image input is on.
- Session sharing is off. Tool actions ask for approval; web fetch and search
  are denied. These are OpenCode's own permissions, not a sandbox: approved
  shell commands can still reach the network.
- Files and tools stay on this machine; only the model context goes to the
  desktop.
- Updates come from the pinned Nix package, not OpenCode's self-updater.
