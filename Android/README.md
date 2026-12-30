# BgGuard — Pengatur Kinerja Latar Belakang Android

Aplikasi Android native (Kotlin + Jetpack Compose + Material 3) yang **ringan & jujur** (tanpa "RAM booster" palsu):
- Pantau **RAM real-time** (terpakai, tersedia, status *low memory*)
- Urutkan aplikasi **paling aktif 24 jam terakhir** via `UsageStatsManager`
- Tombol cepat **Atur** → langsung membuka *Info Aplikasi* Android untuk setel **Baterai → Dibatasi (Restricted)** atau **Paksa Berhenti**
- Pintasan langsung ke **Optimasi Baterai** dan **Opsi Pengembang** (*Running Services*)

## Cara Compile Jadi `.apk` Gratis (Tanpa Install Android Studio)

1. Buat repository baru di **GitHub** (misalnya `BgGuard`).
2. Ekstrak semua file dari `BgGuard-Android.zip` lalu **upload/push** ke repository tersebut (termasuk folder `.github/workflows/build-apk.yml`).
3. Buka tab **Actions** di GitHub → tunggu sekitar **2–4 menit** sampai centang hijau.
4. Klik run yang selesai → di bagian **Artifacts**, unduh **`BgGuard-debug-apk`** → ekstrak → salin `app-debug.apk` ke HP Android lalu install.
