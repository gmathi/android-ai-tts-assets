# android-ai-tts-assets

Pre-packaged [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx) native libraries and [KittenTTS Nano](https://huggingface.co/KittenML/kitten-tts-nano-0.2) model files for on-device AI text-to-speech on Android (arm64-v8a).

## What's Inside

The asset pack ZIP contains everything an Android app needs to run neural TTS locally:

```
ai_tts_libs/
└── arm64-v8a/
    ├── libonnxruntime.so          (~15MB)
    └── libsherpa-onnx-jni.so     (~4MB)

ai_tts_models/
└── kitten_nano/
    ├── model.fp16.onnx            (~20MB)
    ├── voices.bin                 (~3MB)
    ├── tokens.txt                 (~50KB)
    └── espeak-ng-data/            (~2MB)
```

**Total size:** ~44MB

## Quick Start

### 1. Download the asset pack

Grab `ai-tts-asset-pack.zip` from the [Releases](../../releases) page.

### 2. Build it yourself

```bash
./scripts/build-ai-tts-asset-pack.sh
```

This downloads the latest sherpa-onnx Android native libraries (v1.12.26) and KittenTTS Nano v0.2 model, then packages them into a single ZIP.

### 3. Use in your Android app

Load the native libraries at runtime:

```kotlin
System.load("${modelDir}/../ai_tts_libs/arm64-v8a/libonnxruntime.so")
System.load("${modelDir}/../ai_tts_libs/arm64-v8a/libsherpa-onnx-jni.so")
```

Initialize and generate speech:

```kotlin
val config = OfflineTtsConfig(
    model = OfflineTtsModelConfig(
        kitten = OfflineTtsKittenModelConfig(
            model = "$modelDir/model.fp16.onnx",
            voices = "$modelDir/voices.bin",
            tokens = "$modelDir/tokens.txt",
            dataDir = "$modelDir/espeak-ng-data",
        ),
        numThreads = 2,
    ),
)

val tts = OfflineTts(config)
val audio = tts.generate(text = "Hello world", sid = 0, speed = 1.0f)
// audio.samples is a FloatArray at 24kHz
```

## Voice Presets

KittenTTS Nano v0.2 provides 8 speaker voices (sid 0–7):

| SID | Name            | Gender |
|-----|-----------------|--------|
| 0   | expr-voice-2-m  | Male   |
| 1   | expr-voice-2-f  | Female |
| 2   | expr-voice-3-m  | Male   |
| 3   | expr-voice-3-f  | Female |
| 4   | expr-voice-4-m  | Male   |
| 5   | expr-voice-4-f  | Female |
| 6   | expr-voice-5-m  | Male   |
| 7   | expr-voice-5-f  | Female |

## Requirements

- Android arm64-v8a device
- `curl`, `tar`, `zip` (for building the asset pack)

## Versions

| Component        | Version |
|------------------|---------|
| sherpa-onnx      | v1.12.26 |
| KittenTTS Nano   | v0.2 (fp16) |
| ONNX Runtime     | bundled with sherpa-onnx |

## License

This repository is licensed under [GPL-3.0](LICENSE).

The bundled components have their own licenses — see [THIRD_PARTY_NOTICES](THIRD_PARTY_NOTICES) for details.
