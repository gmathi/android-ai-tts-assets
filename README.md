# android-ai-tts-assets

Pre-packaged [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx) native libraries and [KittenTTS Nano](https://huggingface.co/KittenML/kitten-tts-nano-0.2) model files for on-device AI text-to-speech on Android.

**Supported ABIs:** arm64-v8a, armeabi-v7a, x86_64, x86

## What's Inside

The asset pack ZIP contains everything an Android app needs to run neural TTS locally. Separate asset packs are provided per ABI:

**arm64-v8a** (modern 64-bit ARM devices):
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

**armeabi-v7a** (older 32-bit ARM devices):
```
ai_tts_libs/
└── armeabi-v7a/
    ├── libonnxruntime.so          (~11MB)
    └── libsherpa-onnx-jni.so     (~3MB)

ai_tts_models/
└── kitten_nano/
    ├── model.fp16.onnx            (~20MB)
    ├── voices.bin                 (~3MB)
    ├── tokens.txt                 (~50KB)
    └── espeak-ng-data/            (~2MB)
```

**x86_64** (64-bit x86 emulators):
```
ai_tts_libs/
└── x86_64/
    ├── libonnxruntime.so          (~18MB)
    └── libsherpa-onnx-jni.so     (~17MB)

ai_tts_models/
└── kitten_nano/
    ├── model.fp16.onnx            (~20MB)
    ├── voices.bin                 (~3MB)
    ├── tokens.txt                 (~50KB)
    └── espeak-ng-data/            (~2MB)
```

**x86** (32-bit x86 emulators):
```
ai_tts_libs/
└── x86/
    ├── libonnxruntime.so          (~16MB)
    └── libsherpa-onnx-jni.so     (~14MB)

ai_tts_models/
└── kitten_nano/
    ├── model.fp16.onnx            (~20MB)
    ├── voices.bin                 (~3MB)
    ├── tokens.txt                 (~50KB)
    └── espeak-ng-data/            (~2MB)
```

**Total sizes:** ~44MB (arm64-v8a), ~39MB (armeabi-v7a), ~63MB (x86_64), ~55MB (x86)

## Quick Start

### 1. Download the asset pack

Grab the appropriate asset pack for your target ABI from the [Releases](../../releases) page:
- `ai-tts-asset-pack.zip` — arm64-v8a (modern 64-bit ARM devices)
- `ai-tts-asset-pack-armeabi-v7a.zip` — armeabi-v7a (older 32-bit ARM devices)
- `ai-tts-asset-pack-x86_64.zip` — x86_64 (64-bit x86 emulators)
- `ai-tts-asset-pack-x86.zip` — x86 (32-bit x86 emulators)

### 2. Build it yourself

```bash
# Build for arm64-v8a (default, modern devices)
./scripts/build-ai-tts-asset-pack.sh

# Build for armeabi-v7a (older 32-bit ARM devices)
./scripts/build-ai-tts-asset-pack.sh armeabi-v7a

# Build for x86_64 (64-bit emulators)
./scripts/build-ai-tts-asset-pack.sh x86_64

# Build for x86 (32-bit emulators)
./scripts/build-ai-tts-asset-pack.sh x86
```

This downloads the latest sherpa-onnx Android native libraries (v1.12.26) and KittenTTS Nano v0.2 model, then packages them into a single ZIP for the specified ABI.

### 3. Use in your Android app

Detect the device ABI and load the appropriate native libraries at runtime:

```kotlin
import android.os.Build

// Detect device ABI (supports arm64-v8a, armeabi-v7a, x86_64, x86)
val deviceAbi = Build.SUPPORTED_ABIS.firstOrNull { 
    it in listOf("arm64-v8a", "armeabi-v7a", "x86_64", "x86")
} ?: throw UnsupportedOperationException("Unsupported ABI: ${Build.SUPPORTED_ABIS.joinToString()}")

System.load("${modelDir}/../ai_tts_libs/${deviceAbi}/libonnxruntime.so")
System.load("${modelDir}/../ai_tts_libs/${deviceAbi}/libsherpa-onnx-jni.so")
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

- Android device with arm64-v8a, armeabi-v7a, x86_64, or x86 ABI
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
