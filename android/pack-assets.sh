#!/usr/bin/env bash
# THE APP'S CARGO (O-347, Howell 2026-12-08: "I am now willing to let the
# Android app be a wrapper"). The Android app is the public door, carried in
# the phone: the same engine and the same cleared corpus that
# scripts/mirror-room.sh sends to the Bible's public address, staged into a
# folder the app serves to its own page with no network at all.
#
# Nothing here reaches a server. What it stages is exactly what the public
# door already serves, through the same gates: the cleared filter for the
# two scripture volumes, the notes scrub for the Catholic calendar, the
# public door's own head on the page. The encyclopedia draft is not packed:
# it leaves by the screening room's door and no other (O-346).
#
#     android/pack-assets.sh            → android/build/assets/www
#     android/pack-assets.sh <folder>   → <folder>
#
# The precompressed .gz twins stay behind: the package compresses its own
# contents, and the app serves the plain files.
set -euo pipefail
cd "$(dirname "$0")/.."

OUT="${1:-android/build/assets/www}"

if [[ ! -f dist/app.js || dist/app.js -ot src/main.js ]]; then
  echo "pack-assets: dist/app.js is missing or older than src/main.js — run npm run build first" >&2
  exit 1
fi

CHURCH_VOLUME_VERSION="$(sed -n "s/^const CHURCH_VOLUME_VERSION = '\([^']*\)';$/\1/p" src/volume-roots.js)"
[[ -n "$CHURCH_VOLUME_VERSION" ]] || { echo "pack-assets: src/volume-roots.js declares no CHURCH_VOLUME_VERSION" >&2; exit 1; }

rm -rf "$OUT"
mkdir -p "$OUT/data"

# The engine, by the mirror's own exclusions, and nothing a page never asks
# for: no tests, scripts, schemas or working papers (package.json stays: the
# page reads its version from it).
rsync -a \
  --exclude='.git' --exclude='.gitignore' --exclude='.claude/' --exclude='node_modules' \
  --exclude='.DS_Store' --exclude='*.swp' --exclude='*.log' \
  --exclude='docs/' --exclude='art/' --exclude='src/' --exclude='*.map' \
  --exclude='sync-to-server.sh' --exclude='sync-data-to-server.sh' --exclude='bump-version.sh' --exclude='bump-data-version.sh' \
  --exclude='CHANGELOG.md' --exclude='README.md' --exclude='scripts/' \
  --exclude='data/' --exclude='crops' \
  --exclude='android/' --exclude='test/' --exclude='tests/' --exclude='test_logs/' --exclude='schemas/' \
  --exclude='package-lock.json' --exclude='*.local.md' \
  --exclude='CLAUDE.md' --exclude='WORKFLOW.md' --exclude='CITATION.cff' \
  --exclude='telemetry.php' --exclude='robots.txt' --exclude='404.html' --exclude='proofread-*.html' \
  --exclude='info:' --exclude='*.gz' \
  ./ "$OUT/"

# The cleared gates, as the public door has them.
node scripts/deploy-pd-filter.mjs data/gutenberg "$OUT/data/gutenberg"
node scripts/deploy-pd-filter.mjs data/catechism "$OUT/data/catechism" "$CHURCH_VOLUME_VERSION"
node scripts/scrub-notes.mjs data/calendarium "$OUT/data/calendarium"
find "$OUT" -name '*.gz' -delete

# The page with the public door's own head.
node scripts/stamp-door-head.mjs public index.html "$OUT/index.html"

echo "pack-assets: $(find "$OUT" -type f | wc -l) files, $(du -sh "$OUT" | cut -f1) → $OUT"
