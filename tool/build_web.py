"""Build Flutter's JavaScript release and precache its same-origin assets."""

import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]


def install_worker(output):
    template = (ROOT / "tool/service_worker.js").read_text(encoding="utf-8")
    digest = hashlib.sha256(template.encode())
    assets = []
    for file in sorted(output.rglob("*")):
        if not file.is_file():
            continue
        relative = file.relative_to(output)
        if any(part.startswith(".") for part in relative.parts):
            continue
        if file.name in {"sw.js", "flutter_service_worker.js", "refresh.html"} or file.suffix in {".map", ".symbols"}:
            continue
        # The JS release uses CanvasKit on Chromium and Safari.
        if relative.parts[0] == "canvaskit" and (
            file.name.startswith(("skwasm", "wimp")) or "webparagraph" in relative.parts
        ):
            continue
        path = relative.as_posix()
        assets.append(path)
        digest.update(path.encode() + b"\0" + hashlib.sha256(file.read_bytes()).digest())

    required = {
        "index.html",
        "manifest.json",
        "flutter_bootstrap.js",
        "assets/assets/data/restaurants.json",
        "canvaskit/canvaskit.wasm",
    }
    if missing := required.difference(assets):
        raise ValueError("Missing offline assets: " + ", ".join(sorted(missing)))
    release = digest.hexdigest()[:20]
    worker = template.replace("__RELEASE__", json.dumps(release)).replace("__FILES__", json.dumps(assets))
    (output / "sw.js").write_text(worker, encoding="utf-8")
    refresh = (ROOT / "web/refresh.html").read_text(encoding="utf-8")
    (output / "refresh.html").write_text(refresh.replace("__RELEASE__", release), encoding="utf-8")
    print(f"Offline release {release} includes {len(assets)} files in {output}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--base-href", default="/Plate-Notes/")
    parser.add_argument("--output", type=Path, default=Path("build/web"))
    parser.add_argument("--build-number", type=int)
    args = parser.parse_args()
    if not re.fullmatch(r"/(?:[A-Za-z0-9._-]+/)*", args.base_href) or ".." in args.base_href.split("/"):
        parser.error("--base-href must be / or a path such as /plate-notes/")
    output = (ROOT / args.output).resolve()
    flutter = shutil.which("flutter")
    if flutter is None:
        parser.error("Flutter must be available on PATH.")
    command = [
        flutter, "build", "web", "--release", "--pwa-strategy=none",
        "--no-web-resources-cdn", f"--base-href={args.base_href}", f"--output={output}",
    ]
    if args.build_number is not None:
        command.append(f"--build-number={args.build_number}")
    subprocess.run(command, check=True, cwd=ROOT)
    install_worker(output)


if __name__ == "__main__":
    main()
