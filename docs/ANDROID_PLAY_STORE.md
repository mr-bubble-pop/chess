# Publishing to the Google Play Store (Android AAB + GPLv3 Compliance)

This project builds both a sideloadable **Android APK** (`arm64-v8a`) and a **Google Play Store App Bundle (`.aab`)** with official **Stockfish 19** (`sf_19`) bundled as `lib/arm64-v8a/libstockfish.so`.

## How Stockfish Runs Safely on Android 10–16

Android 10+ blocks executing binaries copied into app data storage (`W^X`). To comply with Android security policies:
1. The export presets (`Android (APK)` and `Android (Play Store AAB)`) set `gradle_build/use_gradle_build=true` and `gradle_build/compress_native_libraries=true` (which tells AGP to set `extractNativeLibs="true"`).
2. Official `stockfish-android-arm64-universal` is packaged into `libs/release/arm64-v8a/libstockfish.so`.
3. At runtime, `StockfishClient` locates Android's `libstockfish.so` via `BaseDexClassLoader.findLibrary("stockfish")` (with `ApplicationInfo.nativeLibraryDir` and `/proc/self/maps` as fallbacks) and launches it via `OS.execute_with_pipe()`.

## 1. Create a Google Play Upload Keystore (Once)

```bash
keytool -genkeypair -v -keystore chess-upload.keystore \
  -alias chess-upload -keyalg RSA -keysize 2048 -validity 10000
```

Keep `chess-upload.keystore` safe and **never commit it to git**.

## 2. Enable Automated Signed AAB Builds in GitHub Actions

In your GitHub repository under **Settings → Secrets and variables → Actions**, add:

| Secret Name | Value |
| :--- | :--- |
| `ANDROID_KEYSTORE_BASE64` | Output of `base64 -w 0 chess-upload.keystore` |
| `ANDROID_KEYSTORE_PASS` | Your keystore password |
| `ANDROID_KEY_ALIAS` | `chess-upload` |

Verify `package/unique_name` in `game/export_presets.cfg` (currently `net.xenify.chess`) before your first Google Play upload, and increment `version/code` for each Play Store release.

## 3. Google Play Store GPLv3 Compliance Checklist

Because the Android app bundles Stockfish 19 under **GNU GPLv3**:

- [x] **Full GPLv3 text (`LICENSE`)** is included in the public GitHub repository and release packages.
- [x] **In-app About & Licenses screen** is accessible from the Title Screen, crediting Stockfish 19 (GPLv3), Godot Engine (MIT), FreeType, ENet, MbedTLS, and Mozilla CA certificates.
- [ ] **Google Play Store listing description**: Include a sentence with a direct link to this public GitHub repository so users can access the complete corresponding source code (required by GPLv3 Section 6), e.g.:
  > *Open-source software licensed under GNU GPLv3, powered by Stockfish 19. Complete source code: https://github.com/mr-bubble-pop/chess*
- [ ] **Do not add restrictive EULA/DRM terms** that conflict with GPLv3. (Note: GPLv3 is completely allowed on the Google Play Store; it is only the Apple App Store whose DRM terms conflict with GPLv3.)
