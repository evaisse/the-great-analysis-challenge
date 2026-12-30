"""Install the pinned npm tarballs used by the shared image without npm lifecycle scripts."""
import base64
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
from urllib.parse import urlparse


def accepts_platform(values, platform):
    positive = [value for value in values if not value.startswith("!")]
    return "!" + platform not in values and (not positive or platform in positive)


def packages(lock_path, cpu):
    lock = json.loads(lock_path.read_text())
    if lock["lockfileVersion"] != 3:
        raise ValueError(f"{lock_path}: expected npm lockfile version 3")
    for package_path, info in lock["packages"].items():
        if not package_path:
            continue
        if not accepts_platform(info.get("os", []), "linux"):
            continue
        if not accepts_platform(info.get("cpu", []), cpu):
            continue
        if not re.fullmatch(r"(?:node_modules/(?:@[\w.-]+/)?[\w.-]+/?)+", package_path):
            raise ValueError(f"Invalid lockfile path: {package_path}")
        if ".." in Path(package_path).parts:
            raise ValueError(f"Invalid lockfile path: {package_path}")
        origin = urlparse(info["resolved"])
        if origin.scheme != "https" or origin.netloc != "registry.npmjs.org":
            raise ValueError(f"Unexpected npm origin: {origin.netloc}")
        algorithm, data = info["integrity"].split("-", 1)
        if algorithm != "sha512":
            raise ValueError(f"Unexpected npm integrity algorithm: {algorithm}")
        digest = base64.b64decode(data, validate=True)
        if len(digest) != 64:
            raise ValueError("Invalid npm digest")
        yield Path(package_path), info["resolved"], digest


def verify(archive, digest):
    if hashlib.sha512(archive.read_bytes()).digest() != digest:
        raise ValueError(f"Integrity mismatch: {archive.name}")


def install(archive, destination):
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=destination.parent) as temp:
        staging = Path(temp)
        with tarfile.open(archive, "r:gz") as tar:
            tar.extractall(staging, filter="data")
        package_entries = sorted(staging.iterdir())
        if len(package_entries) != 1 or not package_entries[0].is_dir():
            raise ValueError(f"Unexpected layout: {archive.name}")
        package_entries[0].rename(destination)
    metadata = json.loads((destination / "package.json").read_text())
    bins = metadata.get("bin", {})
    if isinstance(bins, str):
        bins = {metadata["name"].rsplit("/", 1)[-1]: bins}
    for executable, relative in bins.items():
        binary = (destination / relative).resolve()
        if Path(executable).name != executable or not binary.is_relative_to(destination):
            raise ValueError(f"Invalid bin entry in {metadata['name']}")
        binary.chmod(binary.stat().st_mode | 0o111)
        modules = destination.parent
        if modules.name.startswith("@"):
            modules = modules.parent
        links = modules / ".bin"
        links.mkdir(exist_ok=True)
        (links / executable).symlink_to(os.path.relpath(binary, links))


def main():
    action, = sys.argv[1:]
    sources = Path(os.environ["TGAC_SOURCES"])
    prefix = Path(os.environ["TGAC_PREFIX"])
    cpu = {"amd64": "x64", "arm64": "arm64"}[os.environ["TGAC_ARCH"]]
    lock_name = "package-lock.json"
    lock_path = sources / lock_name
    if action == "fetch":
        with tempfile.TemporaryDirectory(dir=sources) as temp:
            copied = Path(temp, lock_name)
            shutil.copyfile(Path(os.environ["TGAC_RECIPE_DIR"]) / lock_name, copied)
            copied.replace(lock_path)
    for package_path, url, digest in packages(lock_path, cpu):
        archive = sources / f"{digest.hex()}.tgz"
        if action == "fetch":
            if not archive.exists():
                with tempfile.TemporaryDirectory(dir=sources) as temp:
                    downloaded = Path(temp, archive.name)
                    subprocess.run(["curl", "-fsS", "--proto", "=https", url,
                                    "-o", downloaded], check=True)
                    verify(downloaded, digest)
                    downloaded.replace(archive)
            verify(archive, digest)
        elif action == "install":
            verify(archive, digest)
            install(archive, prefix / package_path)
        else:
            raise ValueError(f"Unknown npm action: {action}")
    if action == "install":
        shutil.copyfile(lock_path, prefix / lock_name)


if __name__ == "__main__":
    main()
