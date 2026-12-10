#!/usr/bin/env bash
# Builds the GitHub Pages site into public/ from the release tags:
#   public/X.Y.Z[-preN]/   Widoco docs of every release and pre-release tag
#                          vX.Y.Z[-alphaN|-betaN|-rcN] (>= MIN_VERSION), plus the docs
#                          of that tag in docs/ (docs/docs_HTML, or mkdocs for older tags)
#   public/                the latest release (not pre-release), its docs in public/docs/
# Everything is rebuilt on every run, so a new Widoco or doc builder updates all versions.
set -euo pipefail

WIDOCO_JAR=${WIDOCO_JAR:-widoco.jar}
OUT=$(realpath -m "${OUT:-public}")
MIN_VERSION=${MIN_VERSION:-2.0.7}
RAW=https://raw.githubusercontent.com/materialdigital/core-ontology
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# widoco <ontology file> <target folder>
widoco() {
  local work="$TMP/widoco"
  rm -rf "$work"
  java -jar "$WIDOCO_JAR" -ontFile "$1" -outFolder "$work" -uniteSections -includeAnnotationProperties -lang en-de -getOntologyMetadata -noPlaceHolderText -rewriteAll -webVowl
  # Widoco writes into doc/ for some inputs and directly into the folder for others
  [ -d "$work/doc" ] && work="$work/doc"
  mkdir -p "$2"
  cp -r "$work"/. "$2"/
  cp "$2/index-en.html" "$2/index.html"
  cp "$2/ontology.owl" "$2/ontology.rdf"
  # default response of the w3id rules when no Accept header is sent
  cp "$2/ontology.owl" "$2/base_ontology.rdf"
}

# docs <tag> <source tree> <target folder>
docs() {
  local scripts="$2/docs/docs_HTML/scripts"
  [ -d "$2/docs" ] || return 0
  # The docs load the ontology hierarchy and pattern files from main;
  # point them to the tag so every version shows its own state
  grep -rlZF "$RAW/refs/heads/main/" "$2/docs" | xargs -0 -r sed -i "s#$RAW/refs/heads/main/#$RAW/refs/tags/$1/#g"
  if [ -f "$scripts/run_all.py" ]; then
    python3 "$scripts/run_all.py" --out-dir "$3/docs"
  elif [ -f "$2/mkdocs.yaml" ]; then
    mkdocs build -f "$2/mkdocs.yaml" -d "$3/docs"
  fi
}

rm -rf "$OUT"
mkdir -p "$OUT"

# Release tags vX.Y.Z and pre-release tags vX.Y.Z-alphaN/-betaN/-rcN
# (also the historic spellings V2.0.1 and v.2.0.2)
latest=
for tag in $(git tag -l | grep -E '^[vV]\.?[0-9]+\.[0-9]+\.[0-9]+(-(alpha|beta|rc)[0-9]+)?$'); do
  version=$(echo "$tag" | sed -E 's/^[vV]\.?//')
  [ "$(printf '%s\n%s\n' "$MIN_VERSION" "$version" | sort -V | head -1)" = "$MIN_VERSION" ] || continue

  src="$TMP/src-$version"
  mkdir -p "$src"
  git archive "$tag" | tar -x -C "$src"
  if [ -f "$src/pmdco.owl" ]; then ont="$src/pmdco.owl"; else ont="$src/pmd_core.ttl"; fi

  echo "Building $version from tag $tag"
  widoco "$ont" "$OUT/$version"
  docs "$tag" "$src" "$OUT/$version"

  # The root shows the latest release, never a pre-release
  case "$version" in *-*) continue ;; esac
  if [ -z "$latest" ] || [ "$(printf '%s\n%s\n' "$latest" "$version" | sort -V | tail -1)" = "$version" ]; then
    latest=$version
    latest_src=$src
  fi
done

# The root shows the latest release
echo "Root: $latest"
for f in "$OUT/$latest"/*; do cp -r "$f" "$OUT"/; done
# AI-agent discovery (llmstxt.org) and crawler files at the site root
html="$latest_src/docs/docs_HTML"
[ -f "$html/llms-root.txt" ] && cp "$html/llms-root.txt" "$OUT/llms.txt"
[ -f "$html/robots.txt" ] && cp "$html/robots.txt" "$OUT/robots.txt"
[ -f "$OUT/docs/sitemap.xml" ] && cp "$OUT/docs/sitemap.xml" "$OUT/sitemap.xml"

ls "$OUT"
