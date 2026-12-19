#!/usr/bin/env python3
"""Check local Terraform/Azure prerequisites and report available version updates."""

from __future__ import annotations

import json
import re
import shutil
import subprocess
import sys
from pathlib import Path
from urllib.error import URLError
from urllib.request import Request, urlopen


ROOT = Path(__file__).resolve().parents[1]
LOCK_PROVIDER_PATTERN = re.compile(
    r'provider\s+"([^"]+)"\s*\{(.*?)^\}', re.MULTILINE | re.DOTALL
)
LOCK_VERSION_PATTERN = re.compile(r'^\s*version\s*=\s*"([^"]+)"', re.MULTILINE)
VERSION_PATTERN = re.compile(r"^v?(\d+(?:\.\d+)*)(?:\+[0-9A-Za-z.-]+)?$")
failures = 0


def report(level: str, message: str) -> None:
    global failures
    print(f"[{level}] {message}")
    if level == "FAIL":
        failures += 1


def run(command: list[str], cwd: Path = ROOT) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        command,
        cwd=cwd,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=False,
    )


def parse_version(value: str) -> tuple[int, ...] | None:
    match = VERSION_PATTERN.fullmatch(value.strip())
    if not match:
        return None
    return tuple(int(part) for part in match.group(1).split("."))


def latest_from_url(url: str, version_getter) -> str | None:
    request = Request(url, headers={"User-Agent": "Azure-Terraform-preflight"})
    try:
        with urlopen(request, timeout=10) as response:
            data = json.load(response)
    except (OSError, URLError, TimeoutError, json.JSONDecodeError) as error:
        report("WARN", f"Update-Prüfung nicht möglich ({url}): {error}")
        return None
    return version_getter(data)


def compare_versions(label: str, current: str, latest: str | None) -> None:
    if latest is None:
        return
    current_version = parse_version(current)
    latest_version = parse_version(latest)
    if current_version is None or latest_version is None:
        report("WARN", f"{label}: Versionsvergleich nicht möglich ({current} / {latest}).")
    elif latest_version > current_version:
        report("UPDATE", f"{label}: {current} installiert/gepinnt, {latest} verfügbar.")
    else:
        report("OK", f"{label}: {current} ist aktuell (neueste stabile Version: {latest}).")


def github_latest(repository: str) -> str | None:
    def release_version(data: dict[str, object]) -> str | None:
        tag = str(data.get("tag_name", ""))
        match = re.search(r"\d+(?:\.\d+)+", tag)
        if not match:
            report("WARN", f"Release-Tag für {repository} enthält keine erkennbare Version: {tag}")
            return None
        return match.group(0)

    return latest_from_url(
        f"https://api.github.com/repos/{repository}/releases/latest",
        release_version,
    )


def check_secrets_file() -> None:
    secret_file = ROOT / "secrets.tfvars"
    if not secret_file.is_file():
        report("FAIL", "secrets.tfvars fehlt im Repository-Hauptverzeichnis.")
        return

    report("OK", "secrets.tfvars ist vorhanden (Inhalt wurde nicht gelesen).")
    if not shutil.which("git"):
        report("WARN", "Git fehlt; secrets.tfvars konnte nicht auf Tracking geprüft werden.")
        return

    tracked = run(["git", "ls-files", "--error-unmatch", "--", "secrets.tfvars"])
    if tracked.returncode == 0:
        report("FAIL", "secrets.tfvars wird von Git getrackt; entferne die Datei aus dem Index.")
    else:
        ignored = run(["git", "check-ignore", "-q", "--", "secrets.tfvars"])
        if ignored.returncode == 0:
            report("OK", "secrets.tfvars wird durch .gitignore ausgeschlossen.")
        else:
            report("FAIL", "secrets.tfvars ist nicht durch .gitignore ausgeschlossen.")


def check_providers() -> None:
    lock_files = sorted(ROOT.glob("**/.terraform.lock.hcl"))
    lock_files = [path for path in lock_files if ".terraform" not in path.parts]
    if not lock_files:
        report("WARN", "Keine .terraform.lock.hcl-Dateien gefunden; Provider-Updates nicht prüfbar.")
        return

    stacks = {
        path.parent
        for path in ROOT.glob("**/provider.tf")
        if ".terraform" not in path.parts and "modules" not in path.relative_to(ROOT).parts
    }
    locked_stacks = {path.parent for path in lock_files}
    for stack in sorted(stacks - locked_stacks):
        report(
            "WARN",
            f"{stack.relative_to(ROOT)} hat kein .terraform.lock.hcl; "
            "Provider-Updates für diesen Stack sind nicht prüfbar.",
        )

    versions_by_source: dict[str, set[tuple[Path, str]]] = {}
    for lock_file in lock_files:
        contents = lock_file.read_text(encoding="utf-8")
        for block in LOCK_PROVIDER_PATTERN.finditer(contents):
            version = LOCK_VERSION_PATTERN.search(block.group(2))
            if version:
                versions_by_source.setdefault(block.group(1), set()).add(
                    (lock_file.parent.relative_to(ROOT), version.group(1))
                )

    for source, locked_versions in sorted(versions_by_source.items()):
        parts = source.split("/")
        if len(parts) != 3 or parts[0] != "registry.terraform.io":
            report("WARN", f"Provider {source}: Registry-Updateprüfung wird nicht unterstützt.")
            continue

        latest = latest_from_url(
            f"https://registry.terraform.io/v1/providers/{parts[1]}/{parts[2]}/versions",
            lambda data: max(
                (
                    version["version"]
                    for version in data.get("versions", [])
                    if parse_version(version.get("version", "")) is not None
                ),
                key=lambda value: parse_version(value) or (),
                default=None,
            ),
        )
        for stack, locked in sorted(locked_versions):
            compare_versions(f"Provider {source} ({stack})", locked, latest)


def check_terraform() -> None:
    if not shutil.which("terraform"):
        report("FAIL", "Terraform CLI ist nicht installiert oder nicht im PATH.")
        return

    version_result = run(["terraform", "version", "-json"])
    if version_result.returncode != 0:
        report("FAIL", f"'terraform version -json' fehlgeschlagen: {version_result.stderr.strip()}")
        return
    installed = json.loads(version_result.stdout).get("terraform_version")
    if not installed:
        report("WARN", "Installierte Terraform-Version konnte nicht ermittelt werden.")
    else:
        report("OK", f"Terraform {installed} ist installiert.")
        compare_versions("Terraform CLI", installed, github_latest("hashicorp/terraform"))

    workflow = ROOT / ".github/workflows/terraform-check.yml"
    if workflow.is_file():
        match = re.search(
            r"^\s*terraform_version:\s*['\"]?([^'\"\s#]+)",
            workflow.read_text(encoding="utf-8"),
            re.MULTILINE,
        )
        if match:
            ci_version = match.group(1)
            report("INFO", f"GitHub Actions verwendet Terraform {ci_version}.")
            if installed and installed != ci_version:
                report("WARN", f"Lokal ist Terraform {installed} installiert; CI verwendet {ci_version}.")
            compare_versions(
                "Terraform-Version in GitHub Actions",
                ci_version,
                github_latest("hashicorp/terraform"),
            )

    fmt_result = run(["terraform", "fmt", "-check", "-recursive"])
    if fmt_result.returncode == 0:
        report("OK", "terraform fmt -check -recursive")
    else:
        report("FAIL", "Terraform-Formatprüfung fehlgeschlagen.")
        print((fmt_result.stdout + fmt_result.stderr).strip())

    stacks = sorted(
        path.parent
        for path in ROOT.glob("**/provider.tf")
        if ".terraform" not in path.parts and "modules" not in path.relative_to(ROOT).parts
    )
    if not stacks:
        report("WARN", "Keine eigenständigen Terraform-Stacks mit provider.tf gefunden.")
        return

    for stack in stacks:
        relative = stack.relative_to(ROOT)
        init_result = run(
            ["terraform", "init", "-backend=false", "-lockfile=readonly"],
            cwd=stack,
        )
        if init_result.returncode != 0:
            report("FAIL", f"terraform init -backend=false fehlgeschlagen in {relative}.")
            print((init_result.stdout + init_result.stderr).strip())
            continue

        validate_result = run(["terraform", "validate"], cwd=stack)
        if validate_result.returncode == 0:
            report("OK", f"terraform validate: {relative}")
        else:
            report("FAIL", f"terraform validate fehlgeschlagen in {relative}.")
            print((validate_result.stdout + validate_result.stderr).strip())


def check_azure_cli() -> None:
    if not shutil.which("az"):
        report("FAIL", "Azure CLI (az) ist nicht installiert oder nicht im PATH.")
        return

    version_result = run(["az", "version", "--output", "json"])
    try:
        installed = json.loads(version_result.stdout)["azure-cli"]
    except (json.JSONDecodeError, KeyError):
        report("WARN", "Azure-CLI-Version konnte nicht ermittelt werden.")
        installed = None

    if version_result.returncode != 0:
        report("WARN", f"'az version' fehlgeschlagen: {version_result.stderr.strip()}")
    elif installed:
        report("OK", f"Azure CLI {installed} ist installiert.")
        compare_versions("Azure CLI", installed, github_latest("Azure/azure-cli"))

    account_result = run(["az", "account", "show", "--output", "none"])
    if account_result.returncode == 0:
        report("OK", "Azure CLI hat einen aktiven Login-Kontext.")
    else:
        report("WARN", "Kein aktiver Azure-CLI-Login; für CLI-Authentifizierung bitte 'az login' ausführen.")


def main() -> int:
    print(f"Terraform/Azure-Preflight für {ROOT}\n")
    check_secrets_file()
    check_azure_cli()
    check_terraform()
    check_providers()
    print()
    if failures:
        report("SUMMARY", f"{failures} Prüfung(en) fehlgeschlagen.")
        return 1
    report("SUMMARY", "Keine blockierenden Prüfungsfehler gefunden.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
