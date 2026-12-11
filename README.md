# Drilling Activity Tracker (`test_app`)

Aplikasi mobile berbasis Flutter untuk mencatat, menyimpan secara lokal menggunakan SQLite (`sqflite`), dan mengelola aktivitas *drilling* dengan pemisahan alur data **Offline** (`draft`) dan **Online** (`submitted` yang diperlakukan sebagai data dari API).

## Versi Flutter & Dependensi Utama
* **Flutter SDK:** `^3.47.6^`
* **Dart SDK Constraint:** `^3.13.5`
* **State Management:** `provider` (`^6.1.5+1`)
* **Local Database & Storage:** `sqflite` (`^2.4.6`), `path` (`^1.9.1`), `path_provider` (`^2.1.6`)
* **Device Sensors & Media:** `sensors_plus` (`^7.1.1`), `image_picker` (`^1.2.4`), `flutter_image_compress` (`^2.5.1`)
* **Formatting:** `intl` (`^0.20.3`)

## Struktur Project & Arsitektur
Project ini disusun dengan pendekatan **MVVM + Service Layer** yang memisahkan model data, akses database/sensor/media, *state management* (`Provider`), dan komponen UI:

```text
lib/
├── main.dart                          # Entry point aplikasi dan inisialisasi Provider
├── app.dart                           # Konfigurasi MaterialApp dan root halaman
├── app_theme.dart                     # Pengaturan tema dan gaya visual aplikasi
├── models/
│   └── drilling_activity.dart         # Model data aktivitas drilling & serialisasi SQLite
├── providers/
│   └── drilling_provider.dart        # Manajemen state daftar draft/submitted & aksi CRUD
├── services/
│   ├── database_helper.dart           # Inisialisasi dan operasi tabel SQLite (sqflite)
│   ├── sensor_service.dart            # Pembacaan nilai X, Y, Z accelerometer & gyroscope
│   └── media_service.dart             # Pengambilan gambar (kamera/galeri) & kompresi < 100 KB
├── screens/
│   ├── home_screen.dart               # Halaman Beranda dengan Tab Offline/Online & FAB
│   └── drilling_form_screen.dart      # Halaman form pengisian/edit aktivitas drilling
└── widgets/
    ├── offline_tab_view.dart          # Daftar aktivitas berstatus draft
    ├── online_tab_view.dart           # Daftar aktivitas berstatus submitted (simulasi API)
    ├── drilling_activity_card.dart    # Kartu ringkasan item aktivitas drilling
    ├── drilling_activity_preview.dart # Tampilan preview detail aktivitas
    ├── activity_empty_state.dart      # Tampilan kosong saat daftar belum memiliki data
    ├── sensor_reading_box.dart        # Komponen tombol & pembacaan nilai sensor X, Y, Z
    ├── sensor_values.dart             # Komponen tampilan nilai koordinat sensor
    └── full_screen_image_viewer.dart  # Penampil gambar layar penuh
```

## Alur Aplikasi Saat Dijalankan
* **Halaman Beranda (`HomeScreen`)** menampilkan *tab layout* **Offline** dan **Online** serta tombol *Floating Action Button* untuk menambah aktivitas baru:
  * **Tab Offline** memuat data dari *local database* berstatus `draft` dan memungkinkan pengguna membuka kembali *draft* untuk diedit maupun di-*submit*.
  * **Tab Online** memuat data dari *local database* berstatus `submitted` yang diperlakukan sebagai data dari API.
* **Halaman Aktivitas Drilling (`DrillingFormScreen`)** menyediakan form vertikal yang terdiri dari:
  * **Date**: pemilih tanggal (tanggal, bulan, tahun).
  * **Hole ID**: *text field* bebas untuk huruf maupun angka.
  * **Accelerometer**: tombol untuk mengambil nilai `X`, `Y`, dan `Z` dari sensor perangkat serta menampilkannya di form.
  * **Gyroscope**: tombol untuk mengambil nilai `X`, `Y`, dan `Z` dari sensor perangkat serta menampilkannya di form.
  * **Take a Picture**: pengambilan gambar dari kamera atau galeri dengan kompresi/penjagaan ukuran file di bawah **100 KB**.
  * **Status**: *dropdown* pilihan `Complete` atau `Not Complete`.
  * **Save as Draft**: menyimpan data ke *local database* dengan status `draft` (dapat dilengkapi kembali di kemudian hari).
  * **Submit**: menyimpan/memperbarui data ke *local database* dengan status `submitted` sehingga tampil pada tab **Online**.

## Catatan Tambahan
* `flutter_image_compress_common` di-*override* ke direktori lokal `third_party/flutter_image_compress_common` pada `pubspec.yaml` untuk menjaga kompatibilitas *build* Android.
* Pengujian sensor perangkat (*accelerometer* dan *gyroscope*) serta kamera disarankan pada perangkat fisik Android karena simulasi sensor pada *emulator* dapat terbatas.
* Pastikan project dapat dijalankan tanpa *error* serta *repository* dan *file* APK siap dikumpulkan sesuai ketentuan.
