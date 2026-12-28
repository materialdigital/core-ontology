# Local Development Setup

Build and quality-check PMDco on a Linux machine **without Docker**, using a
native ODK environment (`odk-core`) plus Konclude for A-box reasoning.

**Versions are pinned in [`tools.lock`](tools.lock)** — it is the single
source of truth for the whole build toolchain (local *and* CI). Before
installing, source the pins:

```sh
set -a; source <(grep -E '^[A-Z_]+=' tools.lock); set +a
```

Verified on Debian 12 (bookworm), x86_64.

## What you get

| Component | Version | Purpose |
| :--- | :--- | :--- |
| GNU Make, gawk | system | ODK workflow runner |
| OpenJDK 17 | system | runtime for ROBOT & co. |
| ROBOT | 1.9.11 | merge / reason (ELK) / report / SPARQL checks |
| odk-core | 0.1.4 (= ODK v1.7) | `odk` CLI: seed / **update repo** (regenerates Makefile) |
| Dicer, SSSOM, DOSDP, robot plugins | via `odk install` | standard ODK workflows |
| pyshacl + rdflib | venv | SHACL validation scripts (`scripts/`) |
| Konclude | v0.7.0-fiz (2026-09-09) | A-box materialization (pattern QC, see `.github/workflows/pr-shacl.yaml`) |

(Values mirror `tools.lock`.)

Layout:

- `/opt/odk` — Python venv (`odk` CLI, pyshacl, rdflib)
- `/opt/odk-env` — native ODK environment (`robot`, `Konclude`, plugins; `ODK_RESOURCES_DIR`)

## Installation

### 1. System packages

```sh
sudo apt-get update
sudo apt-get install -y make gawk openjdk-17-jdk-headless \
    python3 python3-pip python3-venv ca-certificates \
    libpcre2-dev libqt5core5a libqt5network5 libqt5xml5 libqt5concurrent5 \
    librdf0 libraptor2-0 librasqal3 libxml2 libjemalloc2
```

(The Qt5/RDF libraries are what CI installs for Konclude; the binary is
statically linked, but keep them for safety.)

### 2. ODK venv

```sh
python3 -m venv /opt/odk
/opt/odk/bin/pip install --upgrade pip
/opt/odk/bin/pip install "odk-core[workflows]==${ODK_CORE_VERSION}" \
    "pyshacl==${PYSHACL_VERSION}" "rdflib==${RDFLIB_VERSION}"
```

### 3. Native ODK environment

Downloads ROBOT, Dicer-CLI, SSSOM, DOSDP, robot plugins, sqlite3, etc.:

```sh
/opt/odk/bin/odk install /opt/odk-env
```

### 4. Konclude

Pinned by `tools.lock` (Koncludix commit `${KONCLUDE_COMMIT}`;
binary dated 2026-09-09, same build CI uses):

```sh
curl -L -o /opt/odk-env/bin/Konclude \
  "https://raw.githubusercontent.com/${KONCLUDE_REPO}/${KONCLUDE_COMMIT}/${KONCLUDE_BINARY}"
chmod +x /opt/odk-env/bin/Konclude
```

> The Konclude binary is pinned by commit in `tools.lock` and in
> `.github/workflows/pr-shacl.yaml` — the two must stay identical
> (`scripts/check_toolchain.sh` guards this).

### 5. Activate (add to `~/.bashrc`)

```sh
. /opt/odk-env/bin/activate-odk-environment.sh   # robot, Konclude, plugins, ODK_RESOURCES_DIR
export PATH=/opt/odk/bin:$PATH                   # odk CLI, pyshacl, rdflib
# ODK_VERSION is set by the docker images but not by native odk-core;
# odk update/seed use it for the generated Makefile header:
export ODK_VERSION=v1.7                          # keep in sync with tools.lock (ODK_IMAGE_TAG)
```

## Verification

```sh
robot --version          # ROBOT version 1.9.11
Konclude                 # v0.7.0 banner
cd src/ontology
make IMP=false PAT=false COMP=false MIR=false validate_idranges reason_test sparql_test robot_reports
```

All four targets should exit 0. (`make test_fast` additionally needs
`validate_profile`, which requires pre-built `mirror/` artefacts — build
those with `make` on a full run if you need it.)

Konclude + pyshacl on one pattern (mirrors CI):

```sh
robot --catalog src/ontology/catalog-v001.xml merge \
  --input src/ontology/pmdco-edit.owl --output /tmp/merged-pmdco.owl
cat > /tmp/catalog.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<catalog xmlns="urn:oasis:names:tc:entity:xmlns:xml:catalog" prefer="public">
  <uri name="https://w3id.org/pmd/co" uri="/tmp/merged-pmdco.owl" />
</catalog>
EOF
robot --catalog /tmp/catalog.xml merge --input /tmp/merged-pmdco.owl \
  --input "patterns/bronze casting/shape-data.ttl" \
  remove --select imports --output /tmp/merged2.ttl
Konclude materialize -w AUTO -i /tmp/merged2.ttl -o /tmp/inferences.ttl
cat /tmp/merged2.ttl /tmp/inferences.ttl > /tmp/reasoned.ttl
python3 -m pyshacl -s patterns/autoshape/auto-shapes-open.ttl /tmp/reasoned.ttl
```

And the drift guard itself:

```sh
bash scripts/check_toolchain.sh   # must exit 0
```

## Toolchain versioning and CI sync

`tools.lock` (repo root) is the **single source of truth** for tool
versions. The same pins are written into the CI workflows,
`src/ontology/run.sh` and `scripts/test_pr_checks.sh`; nobody edits those
consumer files for a version change except when applying a new
`tools.lock`.

Rules:

- **No floating references** — no `releases/latest`, no `refs/heads/<branch>`
  in workflows, `run.sh` or scripts. Konclude is pinned by commit.
- `src/ontology/Makefile`'s `ODK Version:` header must equal
  `MAKFILE_ODK_VERSION` in `tools.lock`.
- After any `update_repo` (ODK regenerates `run.sh`), re-apply the pinned
  `ODK_TAG` default in `src/ontology/run.sh` (ODK has no schema option for
  the image tag).

**Drift guard:** `scripts/check_toolchain.sh` fails on floating references
and Makefile-generator mismatch, warns when `MAKFILE_ODK_VERSION` ≠
`ODK_IMAGE_TAG` or when locally installed tools differ from the manifest.
It runs on every PR via `.github/workflows/toolchain-drift.yaml` and can be
run locally at any time.

**odk-core ↔ ODK version mapping.** There is no CLI flag for the ODK
version; the installed package only knows its own version
(`odk-core` 0.1.4). The mapping to the ODK release (v1.7) is stated in the
GitHub release body of each `odkcore-X.Y.Z` tag ("This release is the core
of the Ontology Development Kit v1.7."): extract the installed version, then
query the release:

```sh
V=$(/opt/odk/bin/python -c "import incatools.odk; print(incatools.odk.__version__)")
curl -s "https://api.github.com/repos/INCATools/odkcore/releases/tags/odkcore-$V" \
  | grep -oE 'core of the Ontology Development Kit v[0-9.]+' \
  | grep -oE 'v[0-9.]+'   # -> v1.7, must match ODK_IMAGE_TAG in tools.lock
```

The mapping is release-body prose, not a machine-readable field — use this as
a consistency cross-check when bumping `tools.lock`, not as the source of
the pin (which is why `ODK_CORE_VERSION` and `ODK_IMAGE_TAG` are separate
entries).

**Upgrade process** (one PR, in this order):

1. Test the new version locally first (this setup takes minutes):
   bump the venv / re-run `odk install`, then run *Verification* above.
2. If the ODK version changed: regenerate the Makefile
   (`cd src/ontology && sh run.sh update_repo`), re-apply the `run.sh`
   `ODK_TAG` pin, and review the generated diff carefully — ODK template
   changes can silently alter targets.
3. Update `tools.lock`.
4. Apply any consumer changes required by the new version.
5. PR: the drift guard + existing PR checks run against the new pins.
   Merge only when green.

Non-ODK bumps (ROBOT, Konclude, pyshacl) skip step 2.

## Keeping the Makefile current

`src/ontology/Makefile` is ODK-generated (currently v1.6.1) and **must not
be edited by hand**. Regenerate it after changing `pmdco-odk.yaml` or
upgrading ODK:

```sh
cd src/ontology
sh run.sh update_repo        # or natively: ODK_VERSION=v1.7 odk update
```

Review the diff before committing. Note: `odk update` also rewrites
`run.sh` — re-apply the pinned `ODK_TAG` default afterwards.

## Day-to-day

- Edit ontology source in `src/ontology/pmdco-edit.owl` and
  `src/ontology/components/`, then run the make targets above.
- PR QC equivalent: `bash scripts/test_pr_checks.sh` (uses the ODK Docker
  image — for machines **with** Docker; the targets in *Verification* above
  cover the same ground natively).
- SHACL annotation check: see `scripts/check_shacl_violations.py` and
  `.github/workflow_resources/abox_quality_shacl.ttl`.
