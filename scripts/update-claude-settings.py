import json
import sys
from pathlib import Path
from tempfile import NamedTemporaryFile


def merge_settings(current, defaults, indicator_command):
    settings = defaults | current
    settings["enabledPlugins"] = defaults["enabledPlugins"] | current.get(
        "enabledPlugins", {}
    )

    # Remove previously installed tmux hooks before adding the current definitions.
    prefix = f"{indicator_command} "
    suffix = " >/dev/null 2>&1 || :"
    hooks = {}
    for event, groups in current.get("hooks", {}).items():
        hooks[event] = []
        for group in groups:
            commands = [
                hook
                for hook in group["hooks"]
                if not (
                    hook.get("command", "").startswith(prefix)
                    and hook["command"].endswith(suffix)
                )
            ]
            if commands:
                hooks[event].append(group | {"hooks": commands})
    for event, groups in defaults["hooks"].items():
        hooks.setdefault(event, []).extend(groups)
    settings["hooks"] = hooks
    return settings


def read_existing(path):
    try:
        return path.read_bytes()
    except FileNotFoundError:
        return None


def update_settings(path, defaults, indicator_command, nix_store):
    old_link = path.readlink() if path.is_symlink() else None
    if old_link is not None:
        generation_files = old_link.parent.parent
        if not (
            generation_files.parent == nix_store
            and generation_files.name.endswith("-home-manager-files")
            and old_link.relative_to(generation_files) == Path(".claude/settings.json")
        ):
            print(
                f"Claude Code settings link targets another configuration. Skipping {path}.",
                file=sys.stderr,
            )
            return

    previous = read_existing(path)
    current = json.loads(previous) if previous is not None else {}
    if not isinstance(current, dict):
        raise ValueError("Claude Code settings must be a JSON object")
    merged = merge_settings(current, defaults, indicator_command)
    if old_link is None and merged == current:
        return

    path.parent.mkdir(parents=True, exist_ok=True)
    with NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent, delete=False) as stream:
        temporary = Path(stream.name)
        try:
            json.dump(merged, stream, ensure_ascii=False, indent=2)
            stream.write("\n")
            stream.close()
            current_link = path.readlink() if path.is_symlink() else None
            if current_link != old_link or read_existing(path) != previous:
                raise ValueError(
                    "Claude Code settings changed during activation. Retry activation."
                )
            temporary.replace(path)
        finally:
            temporary.unlink(missing_ok=True)


if __name__ == "__main__":
    settings_file, defaults_file, indicator_command, nix_store = sys.argv[1:]
    defaults = json.loads(Path(defaults_file).read_bytes())
    update_settings(Path(settings_file), defaults, indicator_command, Path(nix_store))
