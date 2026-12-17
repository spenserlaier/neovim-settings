#!/usr/bin/env python3
"""Show selected tmux and Fish key bindings from annotations beside their definitions.

An annotation is a comment immediately above a binding:

    # CHEAT_SHEET_ENTRY: Group | What the binding does
    bind-key r source-file ...

Usage: cheat-sheet.py TMUX_CONF FISH_CONF [tmux|fish]
"""

import re
import sys
from pathlib import Path


MARKER = re.compile(r"^\s*# CHEAT_SHEET_ENTRY: ([^|]+) \| (.+)$")
PREFIX = re.compile(r"^set -g prefix (\S+)$")


def readable_tmux(key: str) -> str:
    key = key.strip("'\"")
    if key.startswith("C-"):
        return "Ctrl-" + key[2:]
    return key


def tmux_binding(line: str, prefix: str) -> str:
    words = line.split()
    if not words or words[0] not in ("bind", "bind-key"):
        raise ValueError("annotation must precede a tmux bind or bind-key command")
    index = 1
    prefixed = True
    while index < len(words) and words[index].startswith("-"):
        flag = words[index]
        if flag == "-n":
            prefixed = False
        elif flag == "-T":
            index += 1
            if index >= len(words) or words[index] != "prefix":
                raise ValueError("only the prefix key table is supported")
        elif flag != "-r":
            raise ValueError(f"unsupported tmux bind option: {flag}")
        index += 1
    if index >= len(words):
        raise ValueError("binding has no key")
    key = readable_tmux(words[index])
    return f"{prefix} {key}" if prefixed else key


FISH_KEY = re.compile(r"\\c(.)|\\t|\\e|(.)")


def readable_fish(key: str) -> str:
    """Turn a Fish key sequence such as \\caF into 'Ctrl-a F'."""
    keys = []
    for match in FISH_KEY.finditer(key.strip("'\"")):
        if match.group(1):
            keys.append("Ctrl-" + match.group(1))
        elif match.group(0) == "\\t":
            keys.append("Tab")
        elif match.group(0) == "\\e":
            keys.append("Esc")
        else:
            keys.append(match.group(2))
    return " ".join(keys)


def fish_binding(line: str) -> str:
    words = line.split()
    if not words or words[0] != "bind":
        raise ValueError("annotation must precede a Fish bind command")
    index = 1
    while index < len(words) and words[index].startswith("-"):
        if words[index] in ("-M", "--mode", "-m", "--sets-mode"):
            index += 1
        index += 1
    if index >= len(words):
        raise ValueError("binding has no key")
    return readable_fish(words[index])


def entries(config: Path, kind: str = "tmux") -> list[tuple[str, str, str]]:
    """(group, keys, description) for each annotated binding in a tmux or Fish file."""
    lines = config.read_text().splitlines()
    prefix = None
    if kind == "tmux":
        prefix = next((readable_tmux(m.group(1)) for line in lines if (m := PREFIX.match(line))), None)
        if prefix is None:
            raise ValueError("tmux prefix was not found")
    result = []
    for index, line in enumerate(lines):
        match = MARKER.fullmatch(line)
        if "# CHEAT_SHEET_ENTRY:" in line and match is None:
            raise ValueError(f"{config}:{index + 1}: malformed cheat sheet annotation")
        if match is None:
            continue
        if index + 1 >= len(lines):
            raise ValueError(f"{config}:{index + 1}: annotation has no binding")
        following = lines[index + 1].strip()
        try:
            keys = tmux_binding(following, prefix) if kind == "tmux" else fish_binding(following)
        except ValueError as error:
            raise ValueError(f"{config}:{index + 1}: {error}") from error
        result.append((match.group(1).strip(), keys, match.group(2).strip()))
    return result


def show(title: str, items: list[tuple[str, str, str]]) -> None:
    print(title)
    group = None
    width = max(len(key) for _, key, _ in items)
    for category, key, description in items:
        if category != group:
            print(f"\n{category}")
            group = category
        print(f"  {key:<{width}}  {description}")


def main() -> int:
    if len(sys.argv) < 3:
        print("cheat-sheet: missing tmux and Fish configuration paths", file=sys.stderr)
        return 2
    args = [arg.removeprefix("--") for arg in sys.argv[3:]]
    if args not in ([], ["tmux"], ["fish"]):
        print("Usage: cheat-sheet [tmux|fish]", file=sys.stderr)
        return 2
    sections = []
    if args in ([], ["tmux"]):
        sections.append(("Tmux shortcuts", Path(sys.argv[1]), "tmux"))
    if args in ([], ["fish"]):
        sections.append(("Fish shell shortcuts", Path(sys.argv[2]), "fish"))
    try:
        found = [(title, entries(path, kind)) for title, path, kind in sections]
    except (OSError, ValueError) as error:
        print(f"cheat-sheet: {error}", file=sys.stderr)
        return 1
    for number, (title, items) in enumerate(found):
        if number:
            print()
        show(title, items)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
