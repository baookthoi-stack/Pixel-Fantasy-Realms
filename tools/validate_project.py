#!/usr/bin/env python3
"""Kiểm tra tĩnh cho Pixel Fantasy Realms."""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOKEN = re.compile(
    r"--\[(=*)\[.*?\]\1\]|--[^\n]*|\[(=*)\[.*?\]\2\]"
    r"|\"(?:\\.|[^\"\\\n])*\"|'(?:\\.|[^'\\\n])*'",
    re.S,
)


def strip(code):
    """Bỏ chú thích và chuỗi."""
    return TOKEN.sub(" ", code)


def balance_errors(code):
    code = strip(code)
    errors = []
    pairs = {")": "(", "]": "[", "}": "{"}
    stack = []
    for ch in code:
        if ch in "([{":
            stack.append(ch)
        elif ch in pairs and (not stack or stack.pop() != pairs[ch]):
            errors.append("ngoặc lệch")
            break
    if stack:
        errors.append("ngoặc chưa đóng")
    # Không hỗ trợ biểu thức if của Luau: dự án dùng and/or thay thế.
    blocks = []
    for word in re.findall(r"\b(function|if|do|repeat|end|until)\b", code):
        if word in ("function", "if", "do", "repeat"):
            blocks.append(word)
        elif not blocks or (word == "until") != (blocks.pop() == "repeat"):
            errors.append("khối lệnh lệch")
            break
    if blocks:
        errors.append("khối lệnh chưa đóng")
    return errors


def sources():
    return {p.relative_to(ROOT).as_posix(): p.read_text(encoding="utf-8") for p in (ROOT / "src").rglob("*.lua")}


def remote_errors(files):
    config = files["src/shared/Config.lua"]
    declared = set(re.findall(r'"(\w+)"', re.search(r"Config\.Remotes = \{(.*?)\}", config).group(1)))
    server = "".join(v for k, v in files.items() if k.startswith("src/server/"))
    client = "".join(v for k, v in files.items() if k.startswith("src/client/"))
    used_server = set(re.findall(r"\bR\.(\w+)", server))
    used_client = set(re.findall(r"\bR\.(\w+)", client))
    errors = [f"remote chưa khai báo: {n}" for n in sorted((used_server | used_client) - declared)]
    for name in sorted(declared):
        incoming = f"R.{name}.OnServerEvent" in server and f"R.{name}:FireServer" in client
        outgoing = re.search(rf"R\.{name}:Fire(All)?Clients?\b", server) and f"R.{name}.OnClientEvent" in client
        if not (incoming or outgoing):
            errors.append(f"remote không khớp hai phía: {name}")
    return errors


def validate():
    files = sources()
    errors = []
    for name, code in files.items():
        errors += [f"{name}: {e}" for e in balance_errors(code)]
        if "SurfaceType.Studs" in code:
            errors.append(f"{name}: có SurfaceType.Studs")
        if name != "src/shared/Util.lua" and re.search(r'Instance\.new\("(Part|WedgePart|SpawnLocation)"', code):
            errors.append(f"{name}: tạo khối ngoài Util.part")
    errors += remote_errors(files)
    project = json.loads((ROOT / "default.project.json").read_text(encoding="utf-8"))
    if project.get("emitLegacyScripts") is not True:
        errors.append("emitLegacyScripts phải là true")
    if project["tree"]["Workspace"]["$properties"].get("StreamingEnabled") is not False:
        errors.append("StreamingEnabled phải là false")
    return errors


if __name__ == "__main__":
    found = validate()
    print("\n".join(found) or "OK")
    sys.exit(1 if found else 0)
