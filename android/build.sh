#!/usr/bin/env bash
# THE APP'S BUILD (O-347), by the SDK's own tools run in order, with no
# Gradle: the laptop has 3.6 GB of memory, and one Java file and one page do
# not need a build system.
#
#     android/build.sh          pack the cargo, then build a test package
#     android/build.sh --keep   build from the cargo already staged
#
# Out: android/build/biblia-catholica-debug.apk, signed with a throwaway
# test key made here. The key that signs for Google Play is Howell's, kept
# outside both repositories, and is no part of this script yet.
#
# The SDK lives outside the repository, on the workspace disk (the root disk
# is small): ANDROID_HOME, default ../.tools/android-sdk.
set -euo pipefail
cd "$(dirname "$0")/.."

SDK="${ANDROID_HOME:-}"
# a stale ANDROID_HOME in the shell (this laptop has one) falls back to the workspace copy
[[ -x "$SDK/build-tools/${ANDROID_BUILD_TOOLS:-35.0.0}/aapt2" ]] || SDK="$(cd .. && pwd)/.tools/android-sdk"
BT="$SDK/build-tools/${ANDROID_BUILD_TOOLS:-35.0.0}"
JAR="$SDK/platforms/${ANDROID_PLATFORM:-android-35}/android.jar"
[[ -x "$BT/aapt2" && -f "$JAR" ]] || { echo "build: no Android build tools at $SDK" >&2; exit 1; }

B=android/build
export TMPDIR="${TMPDIR:-$(pwd)/$B/tmp}"; mkdir -p "$TMPDIR"
export JAVA_TOOL_OPTIONS="-Xmx512m -Djava.io.tmpdir=$TMPDIR"

if [[ "${1:-}" != --keep || ! -f "$B/assets/www/index.html" ]]; then
  android/pack-assets.sh "$B/assets/www"
fi

# The launcher's icon is the volume's own, taken from the cargo just staged.
VERSION_DIR="$(sed -n 's/.*"src": "\(data\/gutenberg\/[^"]*\)\/assets\/icon-512\.png".*/\1/p' manifest.webmanifest | head -n1)"
ICON="$B/assets/www/$VERSION_DIR/assets/icon-512.png"
[[ -f "$ICON" ]] || { echo "build: the staged cargo has no icon at $ICON" >&2; exit 1; }
rm -rf "$B/res" "$B/gen" "$B/classes" "$B/dex"
mkdir -p "$B/res/mipmap-xxxhdpi" "$B/gen" "$B/classes" "$B/dex"
cp "$ICON" "$B/res/mipmap-xxxhdpi/icon.png"

# The app's version is the engine's.
VERSION="$(sed -n 's/^  "version": "\([^"]*\)",$/\1/p' package.json)"
IFS=. read -r MA MI PA <<<"$VERSION"
CODE=$(( MA * 1000000 + MI * 1000 + PA ))

echo "== resources"
"$BT/aapt2" compile --dir "$B/res" -o "$B/res.zip"
"$BT/aapt2" link -o "$B/unsigned.apk" -I "$JAR" --manifest android/AndroidManifest.xml \
  --version-code "$CODE" --version-name "$VERSION" \
  -A "$B/assets" --java "$B/gen" "$B/res.zip"

echo "== code"
javac -nowarn --release 11 -cp "$JAR" -d "$B/classes" $(find android/src "$B/gen" -name '*.java')
"$BT/d8" --release --min-api 24 --lib "$JAR" --output "$B/dex" $(find "$B/classes" -name '*.class')
( cd "$B/dex" && zip -q -j ../unsigned.apk classes.dex )

echo "== align and sign (test key)"
KEY="$B/test.keystore"
[[ -f "$KEY" ]] || keytool -genkeypair -keystore "$KEY" -storepass android -keypass android -alias test \
  -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Biblia Catholica test" >/dev/null 2>&1
rm -f "$B/aligned.apk"
"$BT/zipalign" -p 4 "$B/unsigned.apk" "$B/aligned.apk"
"$BT/apksigner" sign --ks "$KEY" --ks-pass pass:android --key-pass pass:android \
  --out "$B/biblia-catholica-debug.apk" "$B/aligned.apk"
rm -f "$B/unsigned.apk" "$B/aligned.apk" "$B/res.zip"

echo "build: $VERSION ($CODE), $(du -h "$B/biblia-catholica-debug.apk" | cut -f1) → $B/biblia-catholica-debug.apk"
