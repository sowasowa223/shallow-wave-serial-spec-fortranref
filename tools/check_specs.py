"""Consistency checks for the specification tree (run by CI).

    python3 -I tools/check_specs.py

Checks:
  1. the catalog lists every spec directory, and every path it names exists;
  2. the version in the catalog, in the spec's meta section and in deps.yaml agree;
  3. every dependency names a cataloged spec whose version satisfies the constraint;
  4. every English document has a Japanese translation with the same versions,
     the same YAML blocks and the same generated blocks;
  5. every relative markdown link resolves;
  6. the generated expected values are up to date (make_golden.py --check).
"""

from __future__ import annotations

import pathlib
import re
import subprocess
import sys

import yaml

ROOT = pathlib.Path(__file__).resolve().parents[1]
SPEC = ROOT / "spec"
errors: list[str] = []


def err(msg: str) -> None:
    errors.append(msg)


def parse_version(v: str) -> tuple[int, int, int]:
    m = re.fullmatch(r"(\d+)\.(\d+)\.(\d+)", v)
    if not m:
        raise ValueError(f"bad version {v!r}")
    return tuple(int(x) for x in m.groups())  # type: ignore[return-value]


def satisfies(version: str, constraint: str) -> bool:
    m = re.fullmatch(r">=(\S+) <(\S+)", constraint)
    if not m:
        raise ValueError(f"bad constraint {constraint!r}")
    lo, hi = (parse_version(x) for x in m.groups())
    return lo <= parse_version(version) < hi


def meta_version(md: pathlib.Path) -> str | None:
    m = re.search(r"`spec_version`: `([^`]+)`", md.read_text())
    return m.group(1) if m else None


def check_catalog() -> dict[str, dict]:
    cat = yaml.safe_load((SPEC / "registry/spec_catalog.yaml").read_text())
    by_id: dict[str, dict] = {}
    for e in cat["specs"]:
        sid = e["spec_id"]
        if sid in by_id:
            err(f"catalog: duplicate {sid}")
        by_id[sid] = e
        for key in ("controlled_spec_path", "tests_path", "deps_path", "default_config"):
            if key in e and not (ROOT / e[key]).exists():
                err(f"catalog: {sid}: {key} {e[key]} does not exist")
        cs = ROOT / e["controlled_spec_path"]
        if cs.exists() and meta_version(cs) != e["spec_version"]:
            err(f"{sid}: catalog version {e['spec_version']} != controlled_spec {meta_version(cs)}")
        dp = ROOT / e["deps_path"]
        if dp.exists():
            deps = yaml.safe_load(dp.read_text())
            if deps.get("spec_id") != sid or deps.get("spec_version") != e["spec_version"]:
                err(f"{sid}: deps.yaml id/version disagree with catalog")
        if e["spec_kind"] in ("component", "problem") and "tests_path" not in e:
            err(f"{sid}: {e['spec_kind']} without tests_path")
    for t in cat.get("targets", []):
        if not (ROOT / t["path"]).exists():
            err(f"catalog: target {t['target_id']} path missing")
    # every spec directory is cataloged
    cataloged = {str(pathlib.Path(e["controlled_spec_path"]).parent) for e in cat["specs"]}
    for cs in SPEC.rglob("controlled_spec.md"):
        rel = str(cs.parent.relative_to(ROOT))
        if rel not in cataloged:
            err(f"catalog: {rel} is not listed")
    return by_id


def check_deps(by_id: dict[str, dict]) -> None:
    for sid, e in by_id.items():
        deps = yaml.safe_load((ROOT / e["deps_path"]).read_text())["dependencies"]
        for kind, key in (("components", "component_id"), ("profiles", "profile_id")):
            for d in deps.get(kind) or []:
                target = by_id.get(d[key])
                if target is None:
                    err(f"{sid}: depends on unknown {d[key]}")
                elif not satisfies(target["spec_version"], d["version_constraint"]):
                    err(f"{sid}: {d[key]} {target['spec_version']} violates {d['version_constraint']}")


YAML_BLOCK = re.compile(r"```yaml\n(.*?)```", re.S)
GEN_BLOCK = re.compile(r"<!-- BEGIN GENERATED: (\w+) -->(.*?)<!-- END GENERATED: \1 -->", re.S)
VERSIONS = re.compile(r"\d+\.\d+\.\d+")


def check_translations() -> None:
    for en in SPEC.rglob("*.md"):
        if en.name.endswith(".ja.md"):
            continue
        ja = en.with_name(en.name[:-3] + ".ja.md")
        if not ja.exists():
            err(f"missing translation {ja.relative_to(ROOT)}")
            continue
        te, tj = en.read_text(), ja.read_text()
        if YAML_BLOCK.findall(te) != YAML_BLOCK.findall(tj):
            err(f"{ja.relative_to(ROOT)}: YAML blocks differ from English")
        if GEN_BLOCK.findall(te) != GEN_BLOCK.findall(tj):
            err(f"{ja.relative_to(ROOT)}: generated blocks differ from English")
        if sorted(set(VERSIONS.findall(te))) != sorted(set(VERSIONS.findall(tj))):
            err(f"{ja.relative_to(ROOT)}: version numbers differ from English")
    for ja in SPEC.rglob("*.ja.md"):
        if not ja.with_name(ja.name[:-6] + ".md").exists():
            err(f"orphan translation {ja.relative_to(ROOT)}")


LINK = re.compile(r"\]\(([^)#\s]+)(?:#[^)]*)?\)")


def check_links() -> None:
    for md in list(ROOT.glob("*.md")) + list(SPEC.rglob("*.md")):
        for target in LINK.findall(md.read_text()):
            if re.match(r"[a-z]+://", target):
                continue
            if not (md.parent / target).exists():
                err(f"{md.relative_to(ROOT)}: broken link {target}")


def check_golden() -> None:
    r = subprocess.run(
        [sys.executable, "-I", str(ROOT / "tools/reference/make_golden.py"), "--check"],
        capture_output=True,
        text=True,
    )
    if r.returncode != 0:
        err("generated values are out of date:\n" + r.stderr)


def main() -> int:
    by_id = check_catalog()
    check_deps(by_id)
    check_translations()
    check_links()
    check_golden()
    for e in errors:
        print("ERROR:", e)
    print(f"{len(errors)} error(s)")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
