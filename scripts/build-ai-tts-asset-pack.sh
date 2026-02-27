#!/bin/bash
#
# build-ai-tts-asset-pack.sh [ABI]
#
# Downloads sherpa-onnx native libraries and KittenTTS Nano v0.2 model files,
# then packages them into a single ZIP for upload to GitHub Releases.
#
# Usage:
#   ./build-ai-tts-asset-pack.sh              # builds arm64-v8a (default)
#   ./build-ai-tts-asset-pack.sh arm64-v8a    # 64-bit ARM (most modern devices)
#   ./build-ai-tts-asset-pack.sh armeabi-v7a  # 32-bit ARM (older devices)
#   ./build-ai-tts-asset-pack.sh x86_64       # 64-bit x86 (emulators)
#   ./build-ai-tts-asset-pack.sh x86          # 32-bit x86 (older emulators)
#
# Output:
#   ai-tts-asset-pack.zip              (for arm64-v8a)
#   ai-tts-asset-pack-armeabi-v7a.zip  (for armeabi-v7a)
#   ai-tts-asset-pack-x86_64.zip       (for x86_64)
#   ai-tts-asset-pack-x86.zip          (for x86)
#

set -euo pipefail

TARGET_ABI="${1:-arm64-v8a}"

# Validate ABI
case "${TARGET_ABI}" in
    arm64-v8a|armeabi-v7a|x86_64|x86)
        ;;
    *)
        echo "ERROR: Unsupported ABI '${TARGET_ABI}'. Supported: arm64-v8a, armeabi-v7a, x86_64, x86"
        exit 1
        ;;
esac

SHERPA_VERSION="1.12.26"
MODEL_NAME="kitten-nano-en-v0_2-fp16"

SHERPA_ANDROID_URL="https://github.com/k2-fsa/sherpa-onnx/releases/download/v${SHERPA_VERSION}/sherpa-onnx-v${SHERPA_VERSION}-android.tar.bz2"
MODEL_URL="https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/${MODEL_NAME}.tar.bz2"

WORK_DIR="$(mktemp -d)"
OUTPUT_DIR="$(pwd)"

if [ "${TARGET_ABI}" = "arm64-v8a" ]; then
    OUTPUT_FILE="ai-tts-asset-pack.zip"
else
    OUTPUT_FILE="ai-tts-asset-pack-${TARGET_ABI}.zip"
fi

echo "=== AI TTS Asset Pack Builder ==="
echo "Sherpa-ONNX version: v${SHERPA_VERSION}"
echo "Model: ${MODEL_NAME}"
echo "Target ABI: ${TARGET_ABI}"
echo "Output file: ${OUTPUT_FILE}"
echo "Working directory: ${WORK_DIR}"
echo ""

cleanup() {
    echo "Cleaning up temp directory..."
    rm -rf "${WORK_DIR}"
}
trap cleanup EXIT

# --- Download sherpa-onnx Android native libraries ---
echo "[1/4] Downloading sherpa-onnx Android native libraries..."
curl -L -o "${WORK_DIR}/sherpa-android.tar.bz2" "${SHERPA_ANDROID_URL}"
echo "  Extracting..."
tar xjf "${WORK_DIR}/sherpa-android.tar.bz2" -C "${WORK_DIR}"

# --- Download KittenTTS Nano model ---
echo "[2/4] Downloading KittenTTS Nano v0.2 model..."
curl -L -o "${WORK_DIR}/model.tar.bz2" "${MODEL_URL}"
echo "  Extracting..."
tar xjf "${WORK_DIR}/model.tar.bz2" -C "${WORK_DIR}"

# --- Assemble the asset pack structure ---
echo "[3/4] Assembling asset pack for ${TARGET_ABI}..."
PACK_DIR="${WORK_DIR}/ai-tts-asset-pack"
mkdir -p "${PACK_DIR}/ai_tts_libs/${TARGET_ABI}"
mkdir -p "${PACK_DIR}/ai_tts_models/kitten_nano"

# Copy native libs for the target ABI
# The android tar extracts to a jniLibs/ directory with ABI subdirectories
LIBS_DIR=""
if [ -d "${WORK_DIR}/jniLibs/${TARGET_ABI}" ]; then
    LIBS_DIR="${WORK_DIR}/jniLibs/${TARGET_ABI}"
else
    # Fallback: search for the .so files in the target ABI directory
    LIBS_DIR=$(find "${WORK_DIR}" -path "*/${TARGET_ABI}" -type d | head -1)
fi

if [ -z "${LIBS_DIR}" ] || [ ! -f "${LIBS_DIR}/libonnxruntime.so" ]; then
    echo "ERROR: Could not find libonnxruntime.so for ABI ${TARGET_ABI}"
    echo "Available ABIs in extracted archive:"
    find "${WORK_DIR}/jniLibs" -mindepth 1 -maxdepth 1 -type d 2>/dev/null || echo "  (jniLibs not found)"
    find "${WORK_DIR}" -name "*.so" -ls
    exit 1
fi

cp "${LIBS_DIR}/libonnxruntime.so" "${PACK_DIR}/ai_tts_libs/${TARGET_ABI}/"
cp "${LIBS_DIR}/libsherpa-onnx-jni.so" "${PACK_DIR}/ai_tts_libs/${TARGET_ABI}/"

# Copy model files
MODEL_DIR="${WORK_DIR}/${MODEL_NAME}"
if [ ! -d "${MODEL_DIR}" ]; then
    MODEL_DIR=$(find "${WORK_DIR}" -maxdepth 1 -type d -name "${MODEL_NAME}*" | head -1)
fi

if [ -z "${MODEL_DIR}" ] || [ ! -f "${MODEL_DIR}/model.fp16.onnx" ]; then
    echo "ERROR: Could not find model files in extracted archive"
    echo "Contents of work dir:"
    ls -la "${WORK_DIR}"
    exit 1
fi

cp "${MODEL_DIR}/model.fp16.onnx" "${PACK_DIR}/ai_tts_models/kitten_nano/"
cp "${MODEL_DIR}/voices.bin" "${PACK_DIR}/ai_tts_models/kitten_nano/"
cp "${MODEL_DIR}/tokens.txt" "${PACK_DIR}/ai_tts_models/kitten_nano/"
cp -r "${MODEL_DIR}/espeak-ng-data" "${PACK_DIR}/ai_tts_models/kitten_nano/"

# --- Create ZIP ---
echo "[4/4] Creating ${OUTPUT_FILE}..."
cd "${PACK_DIR}"
zip -r "${OUTPUT_DIR}/${OUTPUT_FILE}" ai_tts_libs ai_tts_models

echo ""
echo "=== Done ==="
echo "Output: ${OUTPUT_DIR}/${OUTPUT_FILE}"
echo "ABI: ${TARGET_ABI}"
echo ""
echo "Contents:"
unzip -l "${OUTPUT_DIR}/${OUTPUT_FILE}" | tail -1
echo ""
ls -lh "${OUTPUT_DIR}/${OUTPUT_FILE}"
echo ""
echo "Next steps:"
echo "  1. Upload ${OUTPUT_FILE} to your GitHub repo as a Release asset"
echo "  2. Copy the download URL and update the design doc"