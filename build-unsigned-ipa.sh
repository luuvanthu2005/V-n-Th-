#!/bin/zsh
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_FILE="$PROJECT_DIR/KeySecurityLab.xcodeproj"
BUILD_DIR="$PROJECT_DIR/.build-unsigned"
PRODUCT_DIR="$BUILD_DIR/products"
APP_PATH="$PRODUCT_DIR/KeySecurityLab.app"
IPA_PATH="$PROJECT_DIR/KeySecurityLab-unsigned.ipa"

# Guard destructive cleanup so it can only target this project's private build folder.
case "$BUILD_DIR" in
  "$PROJECT_DIR"/.build-unsigned) ;;
  *)
    echo "Refusing unsafe build path: $BUILD_DIR" >&2
    exit 1
    ;;
esac

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "xcodebuild not found. Install/open Xcode first." >&2
  exit 1
fi

rm -rf "$BUILD_DIR"
mkdir -p "$PRODUCT_DIR"

echo "Building unsigned iOS application…"
xcodebuild \
  -project "$PROJECT_FILE" \
  -target KeySecurityLab \
  -configuration Release \
  -sdk iphoneos \
  -destination "generic/platform=iOS" \
  CONFIGURATION_BUILD_DIR="$PRODUCT_DIR" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  clean build

if [[ ! -d "$APP_PATH" ]]; then
  echo "Build completed but app was not found at: $APP_PATH" >&2
  exit 1
fi

STAGE_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGE_DIR"' EXIT
mkdir -p "$STAGE_DIR/Payload"
/usr/bin/ditto "$APP_PATH" "$STAGE_DIR/Payload/KeySecurityLab.app"

rm -f "$IPA_PATH"
(
  cd "$STAGE_DIR"
  /usr/bin/zip -qry "$IPA_PATH" Payload
)

echo
echo "Created unsigned IPA:"
echo "$IPA_PATH"
/usr/bin/shasum -a 256 "$IPA_PATH"


