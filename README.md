# Device Connect

Device Connect merupakan aplikasi Android berbasis Flutter
yang dikembangkan untuk Praktikum Pemrograman Basis Mobile
Pertemuan 13, Informatika 2023.

Aplikasi menyediakan akses langsung terhadap fitur kamera
dan Bluetooth melalui antarmuka yang terintegrasi.

## Fitur Utama

### Kamera

- Live Camera Preview.
- Kamera depan dan belakang.
- Pengambilan foto.
- Perekaman video dengan audio.
- Mode Photo, Square, dan Video.
- Rasio foto 4:3, 16:9, dan 1:1.
- Flash dan torch.
- Zoom dan pinch to zoom.
- Tap to focus.
- Exposure adjustment.
- Timer pengambilan foto.
- Grid kamera.
- Penyimpanan foto dan video ke galeri.

### Bluetooth

- Mengaktifkan Bluetooth langsung dari aplikasi.
- Menonaktifkan Bluetooth langsung dari aplikasi.
- Bluetooth Classic discovery.
- Bluetooth Low Energy scanning.
- Informasi perangkat Bluetooth.
- Pairing perangkat.
- Koneksi Bluetooth GATT.
- Koneksi Bluetooth Classic SPP.
- Pemutusan koneksi milik aplikasi.
- Sinkronisasi status Bluetooth dengan sistem Android.

### Antarmuka

- Material 3 Expressive.
- Android Monet Dynamic Color.
- System Mode.
- Light Mode.
- Dark Mode.
- Translucent interface.
- Custom launcher icon.
- Identitas Universitas Katolik Musi Charitas.

## Teknologi

| Teknologi | Versi atau Implementasi |
| --- | --- |
| Framework | Flutter 3.50.1 |
| Programming Language | Dart 3.14.0 |
| Android Native | Kotlin |
| Android Gradle Plugin | 9.3.1 |
| Gradle | 9.5.0 |
| Gradle Runtime | JDK 21 |
| JVM Target | Java 17 |
| Minimum SDK | API 24 |
| Target SDK | API 32 |
| Camera | CameraX |
| Bluetooth | Android Native Bluetooth API |
| Native Integration | Flutter MethodChannel |
| Design System | Material 3 Expressive |
| Dynamic Color | Android Monet |

## Struktur Project

    device-connect-inf23/
    ├── android/
    ├── assets/
    │   └── images/
    ├── lib/
    │   ├── models/
    │   ├── screens/
    │   ├── services/
    │   ├── theme/
    │   ├── widgets/
    │   └── main.dart
    ├── analysis_options.yaml
    ├── pubspec.yaml
    ├── pubspec.lock
    └── README.md

## Instalasi APK

1. Buka bagian Releases pada repository GitHub.
2. Unduh Device-Connect-INF23-v0.2.0-R3.apk.
3. Buka file APK pada perangkat Android.
4. Izinkan instalasi dari sumber tersebut jika diperlukan.
5. Instal dan jalankan Device Connect.
6. Berikan permission kamera, mikrofon, dan perangkat
   sekitar sesuai fitur yang digunakan.

## Menjalankan Project

Pastikan Flutter SDK, Android SDK, dan JDK 21
tersedia pada lingkungan pengembangan.

    flutter pub get
    flutter analyze
    flutter devices
    flutter run

## Build APK Release

Gunakan JDK 21 sebagai Gradle Runtime.

Contoh pada CachyOS atau Arch Linux:

    env GRADLE_OPTS="-Dorg.gradle.java.home=/usr/lib/jvm/java-21-openjdk" flutter build apk --release

Sesuaikan lokasi JDK 21 apabila menggunakan sistem operasi
atau direktori instalasi yang berbeda.

Hasil build tersedia pada:

    build/app/outputs/flutter-apk/app-release.apk

## Hasil Pengujian

Release Acceptance Test dilakukan menggunakan Motorola
Moto G86 Power 5G dengan Android 16 (API 36).

| Pengujian | Hasil |
| --- | --- |
| Identitas dan antarmuka | 5/5 PASS |
| Kamera internal | 3/3 PASS |
| Bluetooth internal | 6/6 PASS |
| Stabilitas | 1/1 PASS |
| Total | 15/15 PASS |

## Informasi Release

- Version Name: 0.2.0
- Version Code: 2
- Revision: 3
- Application ID: com.inf23.device_connect
- APK Size: 52.5 MB
- Build Mode: Release

SHA-256:

    f38ef4c1b2dfd5e7e196f86ecf8095094a7a063bcd442a76329f1a5bb1a8d262

## Kompatibilitas dan Batasan

Project menggunakan target SDK 32 untuk mendukung kontrol
langsung adapter Bluetooth melalui mekanisme kompatibilitas
Android.

Pemeriksaan Android Lint ExpiredTargetSdkVersion
dikecualikan secara spesifik untuk distribusi APK praktikum.
Pemeriksaan lint lainnya tetap aktif.

Koneksi Bluetooth bergantung pada dukungan protokol
perangkat tujuan. Koneksi audio dan HID yang dikelola sistem
Android memiliki batasan akses melalui API publik.

APK release menggunakan debug signing key dan ditujukan
untuk distribusi praktikum, bukan publikasi Google Play.

## Copyright

© 2026-INF23

Universitas Katolik Musi Charitas.
