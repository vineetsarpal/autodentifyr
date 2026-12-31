# 🚗🔍 AutoDentifyr: Damage Decoded

AutoDentifyr is a high-performance mobile application designed to automatically detect and estimate repair costs for vehicle damage using on-device computer vision, making it an essential tool for instant vehicle inspection and insurance estimation.

---

## 🌟 Features

- **Live Camera Inference**: Instant damage detection using your device's camera.
- **Photo Upload Analysis**: Analyze existing photos from your gallery for precise damage assessment.
- **Instant Price estimation**: Real-time overlays of estimated repair costs directly on detected areas. *(Note: Current estimates use static placeholder values per damage type)*
- **Unified Sharing Mechanism**: Share comprehensive "What You See Is What You Get" reports, including stats and annotated images, using a high-fidelity screenshot system.
- **Privacy First (On-Device)**: AI inference runs locally. No images are uploaded to external servers, ensuring data privacy and offline capability.
- **Dynamic Calibration**: Adjust confidence thresholds in real-time to fine-tune detection sensitivity.

---

## 🏗️ Project Structure

```text
lib/
├── core/                   # Core configurations
│   └── theme/              # Design System (AppPallete, AppTheme)
├── models/                 # Data structures and Enums
├── presentation/           # UI Layer (Feature-First structure)
│   ├── bloc/               # State Management (Auth BLoC)
│   ├── controllers/        # Business Logic (Camera Inference Controller)
│   ├── screens/            # Main Screens (Live Mode, Upload Mode, Login)
│   └── widgets/            # Reusable Components (Overlays, Sliders, Controls)
├── services/               # External Services (Firebase Auth, Model Manager)
└── main.dart               # Entry point
```

---

## 🚀 Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.47 or newer (stable)
- Android builds: JDK 17, Android SDK 36, and NDK 28.2.13676358
- Physical Android or iOS device (Camera required for Live Mode)

### Installation

1.  **Clone the repository**:
    ```bash
    git clone https://github.com/your-repo/autodentifyr
    cd autodentifyr
    ```

2.  **Install dependencies**:
    ```bash
    flutter pub get
    ```

3.  **Firebase Configuration**:
    This project requires Firebase for authentication. You must provide your own configuration files:
    - **Android**: Place `google-services.json` in `android/app/`.
    - **iOS**: Enable Google sign-in in Firebase Authentication, then download a fresh `GoogleService-Info.plist` for the iOS app and place it in `ios/Runner/`. Check that it contains `CLIENT_ID` and `REVERSED_CLIENT_ID`. Xcode registers the callback URL scheme automatically at build time.
    - **Dart**: Create `lib/firebase_options.dart` (see `lib/firebase_options.example.dart` for reference).

4.  **Model Setup**:
    > **Important**: The ML models are not included in this repository. You can find the base fine-tuned model used in this project at [huggingface.co/vineetsarpal/yolov11n-car-damage](https://huggingface.co/vineetsarpal/yolov11n-car-damage).

    To set up the app, download the model, rename it to `best`, and place it in the appropriate directory:

    - **Android**: Place your `best.tflite` model in `android/app/src/main/assets`.
    - **iOS**: Copy the complete Core ML package to `ios/Runner/best.mlpackage`. The Runner target already references it and Xcode compiles it into `best.mlmodelc`. The iOS build fails if the package is missing. No manual Xcode setup is needed for the model.

    Both platforms use local models. The app does not download missing models.

5.  **Run the app**:
    ```bash
    flutter run
    ```

### Android release inference check

After changing Android dependencies or R8 settings, run the packaged model through
the native inference runtime on a connected device:

```bash
flutter run --release -t tool/check_model_inference.dart -d DEVICE_ID
```

The check uses a generated image, requires no login, and displays
`Model inference: PASS` when prediction succeeds. Run `flutter run --release`
afterward to reinstall the normal app. Android models remain bundled in native
assets; the app copies them to private storage because LiteRT requires an absolute
file path.

### Android release artifacts

For direct APK distribution, build a separate release APK for each supported
architecture:

```bash
scripts/build_android_release.sh
```

This creates `armeabi-v7a`, `arm64-v8a`, and `x86_64` APKs under
`build/app/outputs/flutter-apk/`. Distribute the APK matching the device's ABI;
retain all three artifacts for the full supported device range. See the
[direct Android distribution guide](docs/release/android-direct-distribution.md)
for artifact selection, signing checks, and the explicit universal APK option.

For Google Play, build the signed App Bundle:

```bash
scripts/build_android_release.sh appbundle
```

Follow the [Google Play release runbook](docs/release/google-play-release-runbook.md)
for versioning, release validation, signed App Bundle creation, Internal testing,
closed testing, and staged production rollout.

## 🗺️ Roadmap & Future Work

We are actively working to improve the accuracy and utility of AutoDentifyr. Future updates will focus on:

-   **Context-Aware Pricing**: Moving beyond static estimates to dynamic pricing models.
-   **Make & Model Capture**: Capturing vehicle make and model to tailor repair costs to specific manufacturers and models.
-   **Severity Reasoning**: Analyzing the damage to provide nuanced severity-based cost adjustments.

## 🤝 Contributing

We welcome contributions to AutoDentifyr!

-   🐛 **Bug Reports**: Found an issue? Create an issue with details.
-   💡 **Feature Requests**: Have ideas for improvements? We'd love to hear them.
-   🔧 **Pull Requests**: Ready to contribute code? Submit a pull request.

---
*Disclaimer: Price estimates provided by the app are static placeholders for demonstration purposes and should be verified by a certified automotive professional.*
