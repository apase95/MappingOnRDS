import shutil
import subprocess
import sys
import tempfile
import tomllib
import urllib.request
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo


def write_package(destination, dependencies, files):
    with ZipFile(destination, "w") as archive:
        for name, source in sorted((dependencies | files).items()):
            info = ZipInfo(name)
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            data = source.read_bytes()
            # Preserve the deployed ZIP byte layout across Git checkouts.
            if name in ("backend/db_secret.py", "backend/probe.py"):
                data = data.rstrip(b"\r\n")
                data += b"\n\r\n" if name == "backend/db_secret.py" else b"\r\n"
            if name == "001_bus_stops.sql":
                data = data.replace(b"\r\n", b"\n").replace(b"\n", b"\r\n")
            archive.writestr(info, data, compress_type=ZIP_DEFLATED)


def main():
    module_dir = Path(__file__).resolve().parent
    repo = module_dir.parents[1]
    output = module_dir / ".build"
    output.mkdir(exist_ok=True)

    with tempfile.TemporaryDirectory(dir=output) as build_dir:
        build = Path(build_dir)
        with (repo / "uv.lock").open("rb") as lock_file:
            packages = {package["name"]: package for package in tomllib.load(lock_file)["package"]}

        requirements = []
        for name in ("psycopg", "psycopg-binary", "typing-extensions"):
            package = packages[name]
            hashes = " ".join("--hash=" + wheel["hash"] for wheel in package["wheels"])
            requirements.append(f"{name}=={package['version']} {hashes}")
        requirements_path = build / "requirements.txt"
        requirements_path.write_text("\n".join(requirements) + "\n", encoding="utf-8")

        dependencies = build / "dependencies"
        subprocess.run(
            [
                sys.executable, "-m", "pip", "install", "--disable-pip-version-check",
                "--require-hashes", "--no-deps", "--no-compile", "--only-binary=:all:",
                "--python-version", "3.12", "--platform", "manylinux2014_x86_64",
                "--implementation", "cp", "--abi", "cp312", "--target", str(dependencies),
                "-r", str(requirements_path),
            ],
            check=True,
        )

        ca_bundle = build / "rds-ca.pem"
        ca_url = "https://truststore.pki.rds.amazonaws.com/us-east-1/us-east-1-bundle.pem"
        with urllib.request.urlopen(ca_url, timeout=30) as response, ca_bundle.open("wb") as file:
            shutil.copyfileobj(response, file)

        common = {
            path.relative_to(dependencies).as_posix(): path
            for path in dependencies.rglob("*") if path.is_file()
        }
        common["rds-ca.pem"] = ca_bundle
        common["backend/db_secret.py"] = repo / "backend/db_secret.py"
        probe = {"backend/probe.py": repo / "backend/probe.py"}
        packages = {
            "bootstrap.zip": {
                "bootstrap.py": module_dir / "bootstrap.py",
                "001_bus_stops.sql": repo / "data/migrations/001_bus_stops.sql",
            },
            "import.zip": {**probe, "backend/ingest.py": repo / "backend/ingest.py"},
            "nearest.zip": {**probe, "backend/lookup.py": repo / "backend/lookup.py"},
        }
        for name, files in packages.items():
            write_package(build / name, common, files)
        for name in packages:
            (build / name).replace(output / name)
            print(output / name)


if __name__ == "__main__":
    main()
