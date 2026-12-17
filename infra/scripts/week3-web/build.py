"""Export the existing Next.js map and package it for the hosting Lambda."""

import os
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile


hosting = Path(__file__).resolve().parent
frontend = hosting.parents[2] / "frontend"
next_cli = frontend / "node_modules" / "next" / "dist" / "bin" / "next"
artifact = hosting / ".build" / "map.zip"

if not next_cli.is_file():
    raise SystemExit("Install the locked frontend dependencies before running this build.")

artifact.parent.mkdir(exist_ok=True)
with TemporaryDirectory(prefix="map-export-", dir=artifact.parent) as directory:
    build = Path(directory)
    # The hosted demo requests OpenStreetMap tiles directly from the browser.
    shutil.copytree(frontend / "app", build / "app", ignore=shutil.ignore_patterns("api"))
    shutil.copytree(frontend / "components", build / "components")
    shutil.copy2(frontend / "tsconfig.json", build)
    shutil.copy2(frontend / "package.json", build)
    (build / "next.config.mjs").write_text(
        "export default { output: 'export', devIndicators: false };\n", encoding="utf-8"
    )

    # Point module resolution at the existing frontend dependencies without copying them.
    dependencies = build / "node_modules"
    if os.name == "nt":
        subprocess.run(
            ["cmd.exe", "/d", "/c", "mklink", "/J", str(dependencies), str(frontend / "node_modules")],
            check=True,
            stdout=subprocess.DEVNULL,
        )
    else:
        dependencies.symlink_to(frontend / "node_modules", target_is_directory=True)

    try:
        subprocess.run(
            ["node", str(next_cli), "build", "--webpack"],
            cwd=build,
            check=True,
            env={
                **os.environ,
                "NEXT_TELEMETRY_DISABLED": "1",
                "NEXT_PUBLIC_MAP_TILE_URL": "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
            },
        )
        exported = build / "out"
        if not (exported / "index.html").is_file():
            raise SystemExit("Next.js did not export the map page.")

        staged = build / "map.zip"
        with ZipFile(staged, "w", ZIP_DEFLATED) as bundle:
            bundle.write(hosting / "site.py", "site_handler.py")
            for file in sorted(exported.rglob("*")):
                if file.is_file():
                    bundle.write(file, "web/" + file.relative_to(exported).as_posix())
        staged.replace(artifact)
    finally:
        if os.name == "nt":
            dependencies.rmdir()
        else:
            dependencies.unlink()

print(artifact)
