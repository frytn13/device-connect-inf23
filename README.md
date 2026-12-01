
<div align="center">

<img src="assets/images/app_icon.png" width="120" alt="Device Connect Logo">

# Device Connect

Flutter-based Android Camera & Bluetooth Utility

![Flutter](https://img.shields.io/badge/Flutter-3.50.1-02569B?style=flat-square&logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.14.0-0175C2?style=flat-square&logo=dart)
![Android](https://img.shields.io/badge/Android-API%2024%2B-3DDC84?style=flat-square&logo=android)
![Release](https://img.shields.io/badge/Release-v0.2.0-blue?style=flat-square)
![Testing](https://img.shields.io/badge/Testing-15%2F15%20PASS-success?style=flat-square)

Praktikum Pemrograman Basis Mobile — Pertemuan 13

Informatika 2023  
Universitas Katolik Musi Charitas

[Download APK](https://github.com/frytn13/device-connect-inf23/releases/download/v0.2.0/Device-Connect-INF23-v0.2.0-R3.apk)
•
[Release Notes](https://github.com/frytn13/device-connect-inf23/releases/tag/v0.2.0)
•
[Documentation](docs/screenshots/)

</div>

---

## Tentang Aplikasi

Device Connect merupakan aplikasi Android berbasis Flutter
yang dikembangkan untuk Praktikum Pemrograman Basis Mobile
Pertemuan 13.

Aplikasi menyediakan akses terhadap fitur kamera dan Bluetooth
melalui antarmuka internal tanpa harus membuka aplikasi kamera
bawaan atau pengaturan Bluetooth untuk operasi yang didukung.

Device Connect menggunakan Material 3 Expressive dan Android
Monet Dynamic Color untuk menyesuaikan tampilan dengan tema
perangkat pengguna.

## Application Screenshots

<div align="center">

<table>
  <tr>
    <th>Home Screen</th>
    <th>Camera</th>
    <th>Bluetooth</th>
  </tr>
  <tr>
    <td align="center">
      <img src="docs/screenshots/02-Home-Screen-System-Mode.png"
           width="230"
           alt="Device Connect Home Screen">
    </td>
    <td align="center">
      <img src="docs/screenshots/05-Camera-Photo-Mode.png"
           width="230"
           alt="Device Connect Camera">
    </td>
    <td align="center">
      <img src="docs/screenshots/15-Bluetooth-Connected.png"
           width="230"
           alt="Device Connect Bluetooth">
    </td>
  </tr>
  <tr>
    <td align="center">Material 3 Expressive</td>
    <td align="center">Internal Camera</td>
    <td align="center">Bluetooth Connection</td>
  </tr>
</table>

[View All Documentation Screenshots](docs/screenshots/)

</div>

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
    ├── docs/
    │   └── screenshots/
    ├── lib/
    │   ├── models/
    │   ├── screens/
    │   ├── services/
    │   ├── theme/
    │   ├── widgets/
    │   └── main.dart
    ├── .gitignore
    ├── analysis_options.yaml
    ├── pubspec.yaml
    ├── pubspec.lock
    └── README.md

## Instalasi APK

Unduh APK melalui GitHub Releases.

[![Download APK](https://img.shields.io/badge/Download-APK%20v0.2.0-2EA44F?style=for-the-badge&logo=android&logoColor=white)](https://github.com/frytn13/device-connect-inf23/releases/download/v0.2.0/Device-Connect-INF23-v0.2.0-R3.apk)

1. Unduh Device-Connect-INF23-v0.2.0-R3.apk.
2. Buka file APK pada perangkat Android.
3. Izinkan instalasi dari sumber tersebut jika diperlukan.
4. Instal dan jalankan Device Connect.
5. Berikan permission kamera, mikrofon, dan perangkat
   sekitar sesuai fitur yang digunakan.

## Menjalankan Project

Pastikan Flutter SDK, Android SDK, dan JDK 21
tersedia pada lingkungan pengembangan.

Clone repository:

```bash
git clone https://github.com/frytn13/device-connect-inf23.git
cd device-connect-inf23
```

Instal dependensi:

```bash
flutter pub get
```

Jalankan pemeriksaan source code:

```bash
flutter analyze
```

Hubungkan perangkat Android dan jalankan aplikasi:

```bash
flutter devices
flutter run
```

## Build APK Release

Gunakan JDK 21 sebagai Gradle Runtime.

Contoh pada CachyOS atau Arch Linux:

```bash
env GRADLE_OPTS="-Dorg.gradle.java.home=/usr/lib/jvm/java-21-openjdk" flutter build apk --release
```

Sesuaikan lokasi JDK 21 apabila menggunakan sistem operasi
atau direktori instalasi yang berbeda.

Hasil build tersedia pada:

    build/app/outputs/flutter-apk/app-release.apk

## Hasil Pengujian

Release Acceptance Test dilakukan menggunakan perangkat:

| Parameter | Spesifikasi |
| --- | --- |
| Perangkat | Motorola Moto G86 Power 5G |
| Sistem Operasi | Android 16 |
| Android API | 36 |
| Build Mode | Release |

### Release Acceptance Test

| No. | Pengujian | Hasil |
| --- | --- | --- |
| R01 | Membuka aplikasi melalui launcher | PASS |
| R02 | Launcher icon dan logo UKMC | PASS |
| R03 | Material 3 Expressive dan Android Monet | PASS |
| R04 | System, Light, dan Dark Mode | PASS |
| R05 | Navigasi dan copyright | PASS |
| R06 | Live preview dan pergantian kamera | PASS |
| R07 | Pengambilan dan penyimpanan foto | PASS |
| R08 | Perekaman video beserta audio | PASS |
| R09 | Mengaktifkan Bluetooth langsung | PASS |
| R10 | Menonaktifkan Bluetooth langsung | PASS |
| R11 | Pemindaian perangkat Bluetooth | PASS |
| R12 | Menghubungkan perangkat kompatibel | PASS |
| R13 | Memutus koneksi perangkat | PASS |
| R14 | Sinkronisasi status Bluetooth | PASS |
| R15 | Stabilitas aplikasi | PASS |

**Total: 15/15 PASS**

## Dokumentasi Pengujian

Seluruh bukti screenshot pengujian tersedia dalam folder
[docs/screenshots](docs/screenshots/).

| No. | Dokumentasi | Bukti |
| --- | --- | --- |
| 01 | Launcher Icon | [View](docs/screenshots/01-Launcher-Icon.png) |
| 02 | Home Screen - System Mode | [View](docs/screenshots/02-Home-Screen-System-Mode.png) |
| 03 | Home Screen - Light Mode | [View](docs/screenshots/03-Home-Screen-Light-Mode.png) |
| 04 | Home Screen - Dark Mode | [View](docs/screenshots/04-Home-Screen-Dark-Mode.png) |
| 05 | Camera - Photo Mode | [View](docs/screenshots/05-Camera-Photo-Mode.png) |
| 06 | Camera - Front Camera | [View](docs/screenshots/06-Camera-Front-Camera.png) |
| 07 | Camera - Square Mode | [View](docs/screenshots/07-Camera-Square-Mode.png) |
| 08 | Camera - Video Mode | [View](docs/screenshots/08-Camera-Video-Mode.png) |
| 09 | Camera - Recording | [View](docs/screenshots/09-Camera-Recording.png) |
| 10 | Camera - Gallery | [View](docs/screenshots/10-Camera-Gallery.png) |
| 11 | Bluetooth - OFF | [View](docs/screenshots/11-Bluetooth-OFF.png) |
| 12 | Bluetooth - ON | [View](docs/screenshots/12-Bluetooth-ON.png) |
| 13 | Bluetooth - Device Discovery | [View](docs/screenshots/13-Bluetooth-Device-Discovery.png) |
| 14 | Bluetooth - Paired Device | [View](docs/screenshots/14-Bluetooth-Paired-Device.png) |
| 15 | Bluetooth - Connected | [View](docs/screenshots/15-Bluetooth-Connected.png) |
| 16 | Bluetooth - Disconnected | [View](docs/screenshots/16-Bluetooth-Disconnected.png) |
| 17 | GitHub Repository | [View](docs/screenshots/17-GitHub-Repository.png) |
| 18 | GitHub README | [View](docs/screenshots/18-GitHub-README.png) |
| 19 | GitHub Release | [View](docs/screenshots/19-GitHub-Release.png) |

## Informasi Release

| Parameter | Value |
| --- | --- |
| Version Name | 0.2.0 |
| Version Code | 2 |
| Revision | 3 |
| Application ID | com.inf23.device_connect |
| APK Size | 52.5 MB |
| Build Mode | Release |
| Debuggable | False |
| Acceptance Test | 15/15 PASS |
| APK Integrity | SHA-256 Verified |

### SHA-256 Checksum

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

---

<div align="center">

<img src="assets/images/ukmc_logo.png"
     width="70"
     alt="Universitas Katolik Musi Charitas">

**Universitas Katolik Musi Charitas**

Informatika 2023

© 2026-INF23

</div>
