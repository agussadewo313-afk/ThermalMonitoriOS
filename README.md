# Thermal Monitor iOS (Build `.ipa` dari Windows)

Aplikasi SwiftUI native untuk iPhone/iPad (iOS 16+) yang membaca status termal, baterai, penyimpanan, dan info perangkat menggunakan **API resmi Apple**—tanpa iklan, tanpa pelacakan, dan otomatis menjeda timer saat masuk latar belakang.

## Fitur Utama
- **Status Panas Real-Time:** Membaca `ProcessInfo.thermalState` (`Nominal`, `Fair`, `Serious`, `Critical`) + status `Low Power Mode`.
- **Monitor Baterai & Penyimpanan:** Menampilkan persentase baterai, status pengisian daya, sisa ruang kosong (`GB` & `%`), dan peringatan otomatis bila ruang kosong di bawah **15%**.
- **Info Sistem:** Uptime sejak restart, jumlah inti prosesor, RAM fisik, dan versi iOS.
- **Diagnostik & Checklist:** Panduan interaktif untuk pendinginan cepat, pelacakan panas saat tidak dipakai, dan penanganan baterai & storage penuh.
- **Riwayat & Notifikasi Peringatan:** Mencatat hingga 50 perubahan status suhu dan mengirim notifikasi lokal saat suhu masuk level `Serious` atau `Critical` (jeda anti-spam 5 menit).

## Cara Build Menjadi File `.ipa` (Tanpa Mac)
Proyek ini sudah dilengkapi workflow GitHub Actions (`.github/workflows/build-ipa.yml`) yang menjalankan Xcode di server macOS cloud (`macos-15`) menggunakan **XcodeGen**.

1. Buat repository baru (bisa *Private* atau *Public*) di GitHub dengan nama `ThermalMonitoriOS`.
2. Dari folder proyek ini (`C:\Users\bayua\Documents\ThermalMonitoriOS`), jalankan di PowerShell (ganti `<URL_REPO_GITHUB>` dengan URL repo yang baru dibuat):
   ```powershell
   git init
   git add .
   git commit -m "Initial commit: Thermal Monitor iOS"
   git branch -M main
   git remote add origin <URL_REPO_GITHUB>
   git push -u origin main
   ```
   *(Alternatif tanpa command line: upload seluruh isi folder ke GitHub via browser, pastikan folder `.github/workflows` ikut ter-upload.)*
3. Buka repository Anda di GitHub → tab **Actions** → pilih workflow **Build Unsigned iOS IPA** (akan berjalan otomatis saat *push*, atau klik **Run workflow**).
4. Tunggu sekitar 3–5 menit hingga centang hijau muncul.
5. Scroll ke bagian **Artifacts** di halaman hasil workflow, lalu unduh **ThermalMonitor-IPA** (berisi `ThermalMonitor.ipa`).

## Cara Instal `.ipa` ke iPhone
File `.ipa` hasil GitHub Actions bersifat *unsigned* (tanpa sertifikat Apple Developer berbayar). Pasang ke iPhone menggunakan aplikasi *sideloading* di Windows seperti **EasySideload**, **Sideloadly**, atau **AltStore** dengan Apple ID Anda.

> Catatan: Dengan Apple ID gratis, aplikasi hasil *sideloading* perlu di-refresh/tanda tangani ulang setiap 7 hari (kecuali memakai akun Apple Developer berbayar atau metode permanen yang kompatibel).

## Batasan Teknis iOS Sandbox
Karena aturan keamanan Apple:
- Aplikasi pihak ketiga **tidak bisa** membaca angka suhu sensor internal (°C) secara langsung.
- Aplikasi **tidak bisa** menutup paksa aplikasi lain, mengatur kecepatan CPU/GPU, atau membersihkan RAM global.
- Semua status di aplikasi ini berasal dari API resmi iOS yang legal dan stabil.
