# તાજા શાકભાજીવાળા

Hands-free Gujarati voice app for daily vegetable prices.

## Project layout

```
pubspec.yaml
assets/icon.png                      <- launcher icon source (1024x1024)
lib/main.dart                        <- UI, voice flow, WhatsApp share
android/app/src/main/AndroidManifest.xml
android/app/src/main/kotlin/com/taja/taja_shakbhaji_wala/MainActivity.kt
.github/workflows/build.yml          <- builds APK on every push to main
```

## Build

1. Push this folder to a GitHub repository, on the `main` branch.
2. The **Build Android APK** workflow runs automatically. It:
   - creates the missing Gradle files,
   - generates launcher icons from `assets/icon.png`,
   - builds `app-release.apk`,
   - publishes it under the **Releases** page as `build-N`.
3. Download the APK on the phone and install it. Allow installs from that browser or file manager.

## Local build (optional)

```
flutter pub get
dart run flutter_launcher_icons
flutter build apk --release
```

## Notes

- The WhatsApp step opens WhatsApp with the message ready. The user taps the group and presses Send.
- The male voice is best-effort: most Android TTS engines expose only one Gujarati voice, so the lowered pitch (0.88) does most of the work.
- Gujarati speech recognition and TTS need the Google Gujarati voice data installed on the phone.
