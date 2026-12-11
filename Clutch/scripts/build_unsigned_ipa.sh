#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
BUILD_DIR="${PROJECT_DIR}/build"
DERIVED_DATA_DIR="${BUILD_DIR}/DerivedData"
PAYLOAD_DIR="${BUILD_DIR}/Payload"
IPA_PATH="${BUILD_DIR}/Clutch.ipa"

cd "${PROJECT_DIR}"

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "Error: xcodegen is not installed. Install it with: brew install xcodegen" >&2
  exit 1
fi

echo "==> Generating Clutch.xcodeproj via XcodeGen..."
xcodegen generate --spec "${PROJECT_DIR}/project.yml"

echo "==> Cleaning previous build artifacts..."
rm -rf "${BUILD_DIR}"
mkdir -p "${BUILD_DIR}"

echo "==> Building Release Clutch.app for generic/platform=iOS (unsigned)..."
xcodebuild \
  -project "${PROJECT_DIR}/Clutch.xcodeproj" \
  -scheme "Clutch" \
  -configuration Release \
  -sdk iphoneos \
  -destination "generic/platform=iOS" \
  -derivedDataPath "${DERIVED_DATA_DIR}" \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO \
  DEVELOPMENT_TEAM="" \
  build

APP_PATH="${DERIVED_DATA_DIR}/Build/Products/Release-iphoneos/Clutch.app"

if [[ ! -d "${APP_PATH}" ]]; then
  echo "Error: Expected app bundle not found at ${APP_PATH}" >&2
  exit 1
fi

if [[ ! -f "${APP_PATH}/Clutch" || ! -f "${APP_PATH}/Info.plist" ]]; then
  echo "Error: Built Clutch.app is missing executable or Info.plist" >&2
  exit 1
fi

echo "==> Packaging Payload/Clutch.app into ${IPA_PATH}..."
mkdir -p "${PAYLOAD_DIR}"
cp -R "${APP_PATH}" "${PAYLOAD_DIR}/Clutch.app"
rm -rf "${PAYLOAD_DIR}/Clutch.app/_CodeSignature"

(
  cd "${BUILD_DIR}"
  zip -qr "${IPA_PATH}" Payload
)

rm -rf "${PAYLOAD_DIR}"

if [[ ! -s "${IPA_PATH}" ]]; then
  echo "Error: Failed to create ${IPA_PATH}" >&2
  exit 1
fi

echo "==> Success! Unsigned IPA created at:"
echo "    ${IPA_PATH}"
ls -lh "${IPA_PATH}"
