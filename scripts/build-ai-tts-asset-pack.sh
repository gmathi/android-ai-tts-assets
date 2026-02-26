#!/bin/bash
#
# build-ai-tts-asset-pack.sh
#
# Downloads sherpa-onnx native libraries and KittenTTS Nano v0.2 model files,
# then packages them into a single ZIP for upload to GitHub Releases.
#
# Output: ai-tts-asset-pack.zip (~44MB)
#
# Structure inside the ZIP:
#   ai_tts_libs/arm64-v8a/libonnxruntime.so
#   ai_tts_libs/arm64-v8a/libsherpa-onnx-jni.so
#   ai_tts_models/kitten_nano/model.fp16.onnx
#   ai_tts_models/kitten_nano/voices.bin
#   ai_tts_models/kitten_nano/tokens.txt
#   ai_tts_models/kitten_nano/espeak-ng-data/
#

set -euo pipefail

SHERPA_VERSION="1.12.26"
MODEL_NAME="kitten-nano-en-v0_2-fp16"

SHERPA_ANDROID_URL="https://github.com/k2-fsa/sherpa-onnx/releases/download/v${SHERPA_VERSION}/sherpa-onnx-v${SHERPA_VERSION}-android.tar.bz2"
MODEL_URL="https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/${MODEL_NAME}.tar.bz2"

WORK_DIR="$(mktemp -d)"
OUTPUT_DIR="$(pwd)"
OUTPUT_FILE="ai-tts-asset-pack.zip"

echo "=== AI TTS Asset Pack Builder ==="
echo "Sherpa-ONNX version: v${SHERPA_VERSION}"
echo "Model: ${MODEL_NAME}"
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
echo "[3/4] Assembling asset pack..."
PACK_DIR="${WORK_DIR}/ai-tts-asset-pack"
mkdir -p "${PACK_DIR}/ai_tts_libs/arm64-v8a"
mkdir -p "${PACK_DIR}/ai_tts_models/kitten_nano"

# Copy native libs (arm64-v8a only)
# The android tar extracts to a jniLibs/ directory directly
LIBS_DIR=""
if [ -d "${WORK_DIR}/jniLibs/arm64-v8a" ]; then
    LIBS_DIR="${WORK_DIR}/jniLibs/arm64-v8a"
else
    # Fallback: search for the .so files anywhere in the work dir
    LIBS_DIR=$(find "${WORK_DIR}" -name "libonnxruntime.so" -exec dirname {} \; | head -1)
fi

if [ -z "${LIBS_DIR}" ] || [ ! -f "${LIBS_DIR}/libonnxruntime.so" ]; then
    echo "ERROR: Could not find libonnxruntime.so in extracted archive"
    echo "Contents of work dir:"
    find "${WORK_DIR}" -name "*.so" -ls
    exit 1
fi

cp "${LIBS_DIR}/libonnxruntime.so" "${PACK_DIR}/ai_tts_libs/arm64-v8a/"
cp "${LIBS_DIR}/libsherpa-onnx-jni.so" "${PACK_DIR}/ai_tts_libs/arm64-v8a/"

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
echo ""
echo "Contents:"
unzip -l "${OUTPUT_DIR}/${OUTPUT_FILE}" | tail -1
echo ""
ls -lh "${OUTPUT_DIR}/${OUTPUT_FILE}"
echo ""
echo "Next steps:"
echo "  1. Upload ${OUTPUT_FILE} to your GitHub repo as a Release asset"
echo "  2. Copy the download URL and update the design doc"
