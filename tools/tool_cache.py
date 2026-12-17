"""Disposable, bounded results for local edit loops. Full verification never reads these."""

from contextlib import suppress
import hashlib
import json
import os
from pathlib import Path
import shutil
import tempfile

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / ".godot" / "agent-cache"


def digest(value):
    return hashlib.sha256(json.dumps(value, sort_keys=True).encode()).hexdigest()


def file_digest(path):
    checksum = hashlib.sha256()
    with path.open("rb") as source:
        while block := source.read(256 * 1024):
            checksum.update(block)
    return checksum.hexdigest()


def snapshot(godot, root=ROOT):
    """Hash source bytes, including untracked files, and the installed engine identity."""
    engine = Path(shutil.which(godot) or godot).resolve()
    binaries = [engine]
    if engine.name.endswith("_console.exe"):
        binaries.append(engine.with_name(engine.name.removesuffix("_console.exe") + ".exe"))
    stamps = [(str(p), p.stat().st_size, p.stat().st_mtime_ns) for p in binaries if p.is_file()]
    files = {}

    def unreadable(error):
        raise error

    for base, dirs, names in os.walk(root, onerror=unreadable):
        dirs[:] = [d for d in dirs if d not in {".git", ".godot", "__pycache__"}]
        folder = Path(base)
        auxiliary = folder != root and folder.relative_to(root).parts[0] == "reports"
        for name in names:
            if auxiliary and not name.endswith((".gd", "gdlintrc", "gdformatrc")):
                continue
            path = folder / name
            rel = path.relative_to(root).as_posix()
            if path.suffix in {".md", ".pyc", ".tmp"}:
                continue
            if rel.startswith(".") and "/" in rel and not rel.endswith((".gd", "gdlintrc", "gdformatrc")):
                continue
            files[rel] = file_digest(path)
    return digest([str(engine), stamps, files]), files


def imports(root=ROOT):
    directory = root / ".godot"
    files = [directory / name for name in ("global_script_class_cache.cfg", "uid_cache.bin",
                                           "scene_groups_cache.cfg")]
    try:
        files.extend((directory / "imported").iterdir())
        return digest({p.name: file_digest(p) for p in files})
    except OSError:
        return None


def unchanged(godot, key):
    """An edit mid-run must not publish a result under the old key."""
    try:
        return snapshot(godot)[0] == key
    except OSError:
        return False


def read(slot, key):
    try:
        data = json.loads((CACHE / slot).read_bytes())
        if data["key"] == key and data["checksum"] == digest([key, data["value"]]):
            return data["value"]
    except (OSError, ValueError, KeyError, TypeError):
        pass
    return None


def write(slot, key, value):
    """Publish a complete file or leave the last working entry alone."""
    tmp = None
    try:
        CACHE.mkdir(parents=True, exist_ok=True)
        with tempfile.NamedTemporaryFile(dir=CACHE, delete=False, mode="w") as f:
            tmp = Path(f.name)
            json.dump(dict(key=key, value=value, checksum=digest([key, value])), f)
        tmp.replace(CACHE / slot)
    except OSError:
        if tmp:
            with suppress(OSError):
                tmp.unlink(missing_ok=True)
