#!/usr/bin/env python3
"""PostToolUse hook for Edit / Write / MultiEdit.

Runs `swiftformat` on the touched file when it is Swift source *inside this
repository*. Silent on success. Exits 0 even on formatter failure: swiftformat
returns non-zero on a file that does not parse, which is the normal state
part-way through a multi-file edit, and a blocking exit there would make Claude
react to a transient.

The version is the one mise.toml pins, the config the root .swiftformat.
"""

import json
import os
import shutil
import subprocess
import sys

PROJECT_DIR = os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()


def inside_project(path: str) -> bool:
    try:
        root = os.path.realpath(PROJECT_DIR)
        target = os.path.realpath(path)
    except OSError:
        return False
    return os.path.commonpath([root, target]) == root


def main() -> int:
    try:
        data = json.load(sys.stdin)
    except Exception:
        return 0

    tool_input = data.get("tool_input") or {}
    file_path = tool_input.get("file_path", "")
    if not file_path.endswith(".swift"):
        return 0
    if not os.path.isfile(file_path):
        return 0
    if not inside_project(file_path):
        sys.stderr.write(f"swiftformat hook skipped {file_path}: outside {PROJECT_DIR}\n")
        return 0

    mise = shutil.which("mise")
    if not mise:
        sys.stderr.write("mise not found on PATH; skipping format-on-edit hook.\n")
        return 0

    config = os.path.join(PROJECT_DIR, ".swiftformat")
    argv = [mise, "exec", "--", "swiftformat", os.path.abspath(file_path), "--quiet", "--config", config]

    result = subprocess.run(argv, capture_output=True, text=True, cwd=PROJECT_DIR)
    if result.returncode != 0:
        sys.stderr.write(result.stderr or result.stdout or "")
    return 0


if __name__ == "__main__":
    sys.exit(main())
