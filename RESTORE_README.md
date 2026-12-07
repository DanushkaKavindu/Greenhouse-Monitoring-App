# Verdant Smart Greenhouse — Full Project Recovery Guide

This recovery package contains your **100% latest Flutter source code** (`lib/`, all 31 files including `firebase_options.dart`, Firebase RTDB sync, `firebase_ai` Gemini Vision/Chat, Cloudinary `g7dm9yce`/`verdant_cam`, Controls Save button, Live Chart, and real Google Calendar OAuth), `pubspec.yaml`, botanical image assets (`assets/images/`), Android Gradle config (`recovery_configs/build.gradle.kts`), and both ESP32/ESP32-CAM Arduino firmware files (`firmware/`).

## Quick Restore Steps (Windows PowerShell — ~2 Minutes)

### 1. Extract the folder
Unzip this archive so your project lives at:
`C:\Users\Kavin\Desktop\verdant_smart_greenhouse`

Open PowerShell inside that folder (`cd C:\Users\Kavin\Desktop\verdant_smart_greenhouse`).

### 2. Regenerate the Flutter Android scaffolding
```powershell
flutter create . --project-name verdant_smart_greenhouse --platforms android
```
*(This creates the `android/` folder without touching your `lib/`, `pubspec.yaml`, or `assets/`.)*

### 3. Reconnect Firebase (`smart-greenhouse-63c5f`)
```powershell
dart pub global run flutterfire_cli:flutterfire configure
```
* Select Firebase project: **`smart-greenhouse-63c5f`**
* Select platform: **`android`**
* This automatically downloads `android/app/google-services.json` and wires the Google Services plugin into Gradle.

### 4. Apply `minSdk = 24` and Internet Permission
1. Copy `recovery_configs\build.gradle.kts` over `android\app\build.gradle.kts`:
   ```powershell
   Copy-Item recovery_configs\build.gradle.kts android\app\build.gradle.kts -Force
   ```
2. Open `android\app\src\main\AndroidManifest.xml` and make sure this line is right above `<application`:
   ```xml
   <uses-permission android:name="android.permission.INTERNET" />
   ```

### 5. Install dependencies and run!
```powershell
flutter pub get
flutter run
```

### 6. Build Release APK (when ready)
```powershell
flutter clean
flutter pub get
flutter build apk --release
```
Your installable APK will be at:
`build\app\outputs\flutter-apk\app-release.apk`
