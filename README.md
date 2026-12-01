# SkyPop: Cloud Islands — Godot 4 Android Project

- **App Name:** `SkyPop: Cloud Islands`
- **Package Name:** `com.ngpdroid.skypop`
- **Android Target SDK:** `37` (Android 17, `.aab` Android App Bundle, `app_category = Game`)
- **Localization:** Auto-detects device language (`OS.get_locale_language()`) between English (`res://localization/en.po`) and Vietnamese (`res://localization/vi.po`).
- **100% Original Assets:** All SFX + 16s looping BGM synthesized in `scripts/audio/ProceduralAudioSynth.gd` (`AudioStreamWAV`); all graphics/effects rendered via Godot shaders & `_draw()`.

## 1. Performance & Memory Architecture
- **BubblePool (`scripts/core/BubblePool.gd`):** Pre-allocates 160 `Bubble` nodes and recycles them via `finished_lifecycle` signal (zero GC hitches during gameplay).
- **Zero uncached node lookups:** 100% `@onready` cached references across all scenes; preloaded `Shader` constants; zero per-frame array `.duplicate()` allocations in `_process()`.
- **Throttled 2D map redraw:** `StageMapView.gd` redraws animated hard chests at 20Hz instead of 60Hz.

## 2. Extensible Godot Architecture
- **Data-only Resources (`scripts/resources/`):** `LevelConfig`, `PowerUpConfig`, `BiomeConfig`.
- **Strategy Pattern (`scripts/powerups/`):** `PowerUpRegistry` + `BombStrategy`, `LightningStrategy`, `RainbowStrategy` (add new power-ups without editing `GameScene.gd`).
- **Signal Decoupling:** `EventBus` routes audio, vibration, settings, inventory, and VFX events cleanly.

## 3. Running Unit Tests
- **In Godot Editor:** Open `res://tests/TestRunnerUI.tscn` and press **F6**.
- **From CLI (CI/CD):** `godot --headless -s res://tests/TestRunner.gd` (returns exit code `0` when all assertions pass).

## 4. Firebase Crashlytics & Google Play Release Setup
1. Create a Firebase project and register Android app `com.ngpdroid.skypop`, then download `google-services.json`.
2. In Godot Editor, run **Project → Install Android Build Template** and place `google-services.json` inside `android/build/`.
3. Install **GodotX Firebase** (`https://github.com/godot-x/firebase`) and **Poing Studios AdMob Plugin** in `addons/`.
4. Merge `android/android_dependencies_2026.gradle` (`firebase-bom:35.0.0`, `firebase-crashlytics-gradle:3.0.8`, `play-services-ads:25.5.0`, `user-messaging-platform:3.2.0` — no Play Billing) into `android/build/build.gradle`.
5. Replace the 3 test IDs in `autoload/AdManager.gd` with live AdMob IDs and export `.aab` via `Android (Google Play AAB - API 37)`.

## 5. Multi-Density Android Launcher Icons
- `assets/icons/` contains `icon_512.png` (Google Play Store), `launcher_192.png`, `adaptive_foreground_432.png`, and `adaptive_background_432.png` (wired into `export_presets.cfg`).
- `android/res/` contains pre-scaled density buckets (`mipmap-mdpi`, `mipmap-hdpi`, `mipmap-xhdpi`, `mipmap-xxhdpi`, `mipmap-xxxhdpi`), `mipmap-anydpi-v26/ic_launcher.xml`, and `drawable/ic_launcher_monochrome.xml` (Android 13–17 themed icons). Copy `android/res/*` into `android/build/res/` after installing the Godot Android Build Template.
