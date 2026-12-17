#!/usr/bin/env python3
"""Feed Codex's own status reports to the tmux status bar markers.

Codex's terminal UI writes its state (idle, working, blocked, done, error) as
OSC 7501 escape sequences. `start` attaches a reader to the pane's output with
tmux pipe-pane; the reader (`watch`) turns each state change into a
task_indicator event. `stop` ends the reader when Codex exits. The `codex` Fish
function (fish/functions/codex.fish) runs start and stop around Codex.

Installed as ~/.config/tmux/codex-status.

Usage: codex-status start | stop ADDRESS | watch ADDRESS
"""

import os
import re
import selectors
import shlex
import socket
import subprocess
import sys
import tempfile
import time
from pathlib import Path

import task_indicator


STATUS = re.compile(
    rb"\x1b\]7501;state=(?:(idle|working|blocked|done|error):app=codex"
    rb"(?::kind=(?:permission|question|auth))?|(clear))(?:\x07|\x1b\\)"
)
ACTIONS = {
    b"idle": "agent-idle",
    b"working": "agent-start",
    b"blocked": "agent-waiting",
    b"done": "agent-done",
    b"error": "agent-failed",
}


def watch(address):
    pane = os.environ["TMUX_PANE"]
    pending = b""
    previous = None
    control = None
    try:
        with socket.socket(socket.AF_UNIX) as listener, selectors.DefaultSelector() as events:
            listener.bind(address)
            listener.listen(1)
            events.register(sys.stdin, selectors.EVENT_READ)
            events.register(listener, selectors.EVENT_READ)
            while True:
                for key, _ in events.select():
                    if key.fileobj is listener:
                        control, _ = listener.accept()
                        return
                    chunk = os.read(key.fd, 65536)
                    if not chunk:
                        return
                    pending += chunk
                    end = 0
                    for match in STATUS.finditer(pending):
                        end = match.end()
                        state = match[1] or b"idle"
                        # The visit hook acknowledges completion after a window switch.
                        if state == b"idle" and previous in (b"done", b"error"):
                            continue
                        if state != previous:
                            task_indicator.report(ACTIONS[state], pane)
                            previous = state
                    # Retain only enough of the tail for a split escape sequence.
                    pending = pending[end:][-128:]
    finally:
        if previous is not None:
            task_indicator.report("agent-exit", pane)
        # Tmux may keep an output-only pipe after its reader exits, until
        # the next write. Close our pipe without touching a replacement.
        subprocess.run([
            "tmux", "if-shell", "-F", "-t", pane,
            f"#{{==:#{{pane_pipe_pid}},{os.getpid()}}}",
            shlex.join(["pipe-pane", "-t", pane]),
        ], stderr=subprocess.DEVNULL, check=False)
        Path(address).unlink(missing_ok=True)
        Path(address).parent.rmdir()
        if control is not None:
            control.close()


def start():
    pane = os.environ["TMUX_PANE"]
    directory = Path(tempfile.mkdtemp(prefix="codex-tmux-", dir="/tmp"))
    address = str(directory / "status")
    command = "exec " + shlex.join([
        "/usr/bin/env", f"TMUX={os.environ['TMUX']}", f"TMUX_PANE={pane}",
        sys.executable, str(Path(__file__).resolve()), "watch", address,
    ]).replace("%", "%%").replace("#", "##")
    pipe = shlex.join(["pipe-pane", "-O", "-t", pane, command])
    result = subprocess.run(
        ["tmux", "if-shell", "-F", "-t", pane, "#{==:#{?pane_pipe,1,0},0}",
         f"{pipe} ; display-message -p started"], capture_output=True, text=True, check=False,
    )
    if result.returncode == 0 and result.stdout.strip() == "started":
        print(address)
    else:
        directory.rmdir()


def stop(address):
    # Codex can exit before the monitor process has finished opening the socket.
    with socket.socket(socket.AF_UNIX) as control:
        control.settimeout(1)
        deadline = time.monotonic() + 1
        while Path(address).parent.exists() and time.monotonic() < deadline:
            try:
                control.connect(address)
            except (FileNotFoundError, ConnectionRefusedError):
                time.sleep(0.02)
            else:
                try:
                    control.recv(1)
                except OSError:
                    pass
                return


if __name__ == "__main__":
    args = sys.argv[1:]
    if args == ["start"]:
        start()
    elif len(args) == 2 and args[0] == "stop":
        stop(args[1])
    elif len(args) == 2 and args[0] == "watch":
        watch(args[1])
    else:
        sys.exit(__doc__.strip())
