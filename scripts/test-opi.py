"""Drive the opi document picker with real keystrokes in a pseudo-terminal.

A stub `open`/`xdg-open` on PATH records each path it receives, so nothing is
actually opened.
"""

import errno
import fcntl
import os
from pathlib import Path
import pty
import select
import shlex
import signal
import struct
import tempfile
import termios
import time


ROOT = Path(__file__).resolve().parents[1]
BOOKS = [
    "Knuth/The Art of Computer Programming, Vol. 2.pdf",
    "Knuth/Concrete Mathematics (2nd ed.).pdf",
    "Fiction/Don't Panic.epub",
    "Fiction/notes.txt",
]


def run(keys, system="Darwin"):
    with tempfile.TemporaryDirectory(prefix="opi-") as temporary:
        directory = Path(temporary)
        library = directory / "library"
        for book in BOOKS:
            (library / book).parent.mkdir(parents=True, exist_ok=True)
            (library / book).write_text("")
        log = directory / "opened"
        stubs = directory / "bin"
        stubs.mkdir()
        for opener in ("open", "xdg-open"):
            stub = stubs / opener
            stub.write_text(f"#!/bin/sh\nfor f; do printf '%s\\n' \"$f\" >> {shlex.quote(str(log))}; done\n")
            stub.chmod(0o755)
        # opi picks `open` or `xdg-open` from uname; exercise both branches.
        uname = stubs / "uname"
        uname.write_text(f"#!/bin/sh\necho {system}\n")
        uname.chmod(0o755)
        script = directory / "picker.fish"
        script.write_text(
            f"source {shlex.quote(str(ROOT / 'fish/functions/vi_fzf.fish'))}\n"
            f"source {shlex.quote(str(ROOT / 'fish/functions/opi.fish'))}\n"
            f"cd {shlex.quote(str(library))}\n"
            "opi\n"
        )
        pid, terminal = pty.fork()
        if pid == 0:
            fcntl.ioctl(0, termios.TIOCSWINSZ, struct.pack("HHHH", 30, 140, 0, 0))
            os.environ.update(TERM="xterm-256color", FZF_DEFAULT_OPTS="",
                              PATH=f"{stubs}:{os.environ['PATH']}")
            os.environ.pop("FZF_DEFAULT_OPTS_FILE", None)
            os.execvp("fish", ["fish", "--no-config", str(script)])

        screen = bytearray()
        child_status = None

        def drain(seconds):
            deadline = time.monotonic() + seconds
            while time.monotonic() < deadline:
                if select.select([terminal], [], [], max(0, deadline - time.monotonic()))[0]:
                    try:
                        data = os.read(terminal, 65536)
                    except OSError as error:
                        if error.errno == errno.EIO:
                            return
                        raise
                    if not data:
                        return
                    screen.extend(data)

        try:
            deadline = time.monotonic() + 5
            while b"INSERT" not in screen and time.monotonic() < deadline:
                drain(0.1)
            assert b"INSERT" in screen, screen.decode(errors="replace")
            drain(0.3)
            for key in keys:
                os.write(terminal, key)
                drain(0.4)
            # Enter keeps the picker open; Escape twice leaves it.
            os.write(terminal, b"\x1b")
            drain(0.2)
            os.write(terminal, b"\x1b")
            deadline = time.monotonic() + 5
            while time.monotonic() < deadline:
                finished, child_status = os.waitpid(pid, os.WNOHANG)
                if finished:
                    break
                child_status = None
                drain(0.1)
            assert child_status is not None, screen.decode(errors="replace")
            drain(0.3)  # Linux openers run in the background.
            opened = log.read_text().splitlines() if log.exists() else []
            return sorted(opened), screen.decode(errors="replace")
        finally:
            if child_status is None:
                os.kill(pid, signal.SIGKILL)
                os.waitpid(pid, 0)
            os.close(terminal)


if __name__ == "__main__":
    # Fuzzy query across directory and title; punctuation reaches the opener intact.
    opened, _ = run([b"knuth vol", b"\r"])
    assert opened == ["Knuth/The Art of Computer Programming, Vol. 2.pdf"], opened
    opened, _ = run([b"panic", b"\r"])
    assert opened == ["Fiction/Don't Panic.epub"], opened
    # Tab marks several; one Enter opens them all.
    opened, _ = run([b"knuth", b"\t", b"\t", b"\r"])
    assert opened == sorted(BOOKS[:2]), opened
    # Non-document files are not offered ("txt" fuzzy-matches no document path),
    # and Enter with no match opens nothing.
    opened, _ = run([b"txt", b"\r"])
    assert opened == [], opened
    # On Linux, xdg-open takes one file per call.
    opened, _ = run([b"knuth", b"\t", b"\t", b"\r"], system="Linux")
    assert opened == sorted(BOOKS[:2]), opened
    print("Verified fuzzy matching, punctuation in paths, multi-select on macOS and Linux, and document filtering.")
