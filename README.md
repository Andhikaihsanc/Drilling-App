# Drilling Activity Tracker (`test_app`)

Aplikasi mobile berbasis Flutter untuk mencatat, menyimpan secara lokal menggunakan SQLite (`sqflite`), dan mengelola aktivitas *drilling* dengan pemisahan alur data **Offline** (`draft`) dan **Online** (`submitted` yang diperlakukan sebagai data dari API), lengkap dengan simulasi antrean sinkronisasi, kalibrasi sensor, pencarian/filter, manajemen tema, dan pembersihan cache lokal.

## Versi Flutter & Dependensi Utama
* **Flutter SDK:** `^3.47.6`
* **Dart SDK Constraint:** `^3.13.5`
* **State Management:** `provider` (`^6.1.5+1`)
* **Local Database & Storage:** `sqflite` (`^2.4.6`), `path` (`^1.9.1`), `path_provider` (`^2.1.6`)
* **Device Sensors & Media:** `sensors_plus` (`^7.1.1`), `image_picker` (`^1.2.4`), `flutter_image_compress` (`^2.5.1`)
* **Formatting:** `intl` (`^0.20.3`)

## Struktur Project & Arsitektur
Project ini disusun dengan pendekatan **MVVM + Service Layer** yang memisahkan model data, akses database/sensor/media/cache/sync, *state management* (`Provider`), komponen UI, serta pengujian otomatis:

```text
lib/
├── main.dart                          # Entry point aplikasi dan inisialisasi Provider
├── app.dart                           # Konfigurasi MaterialApp dan root halaman
├── app_theme.dart                     # Pengaturan tema aplikasi (Light/Dark/System)
├── models/
│   └── drilling_activity.dart         # Model data aktivitas drilling & serialisasi SQLite
├── providers/
│   ├── drilling_provider.dart         # Manajemen state draft/submitted, filter, validasi & sync
│   └── theme_settings_provider.dart   # Manajemen state & persistensi pengaturan tema
├── services/
│   ├── database_helper.dart           # Inisialisasi dan operasi tabel SQLite (sqflite)
│   ├── sensor_service.dart            # Pembacaan & sampling nilai X, Y, Z accelerometer & gyroscope
│   ├── media_service.dart             # Pengambilan gambar (kamera/galeri) & kompresi < 100 KB
│   ├── sync_service.dart              # Simulasi sync queue, retry, dan idempotency key
│   └── cache_service.dart             # Pemindaian dan pembersihan file gambar orphan di cache lokal
├── screens/
│   ├── home_screen.dart               # Halaman Beranda dengan Tab Offline/Online, Search, Filter & FAB
│   ├── drilling_form_screen.dart      # Halaman form pengisian/edit aktivitas drilling
│   └── settings_screen.dart           # Halaman pengaturan tema dan pembersihan cache lokal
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

## Fitur & Alur Aplikasi Saat Dijalankan
1. **Halaman Beranda (`HomeScreen`)**
   * Menampilkan *tab layout* **Offline** dan **Online**, tombol aksi menuju **Settings**, serta *Floating Action Button* untuk menambah aktivitas baru.
   * **Tab Offline** memuat data dari *local database* berstatus `draft` dan memungkinkan pengguna membuka kembali *draft* untuk diedit, dilengkapi, maupun di-*submit*.
   * **Tab Online** memuat data dari *local database* berstatus `submitted` yang diperlakukan sebagai data dari API.
   * **Pencarian & Filter**: Mendukung pencarian berdasarkan `Hole ID` serta penyaringan daftar aktivitas berdasarkan status (`Complete` / `Not Complete`) dan kriteria data.
2. **Halaman Aktivitas Drilling (`DrillingFormScreen`)**
   * **Date**: pemilih tanggal (tanggal, bulan, tahun).
   * **Hole ID**: *text field* bebas untuk huruf maupun angka.
   * **Accelerometer & Gyroscope**: pengambilan nilai `X`, `Y`, dan `Z` dari sensor perangkat melalui `SensorService` (dengan dukungan kalibrasi/multi-sampling untuk hasil lebih stabil).
   * **Take a Picture**: pengambilan gambar dari kamera atau galeri melalui `MediaService` dengan kompresi otomatis (termasuk dukungan *native* Android & Objective-C iOS) dan validasi ukuran file di bawah **100 KB**.
   * **Status**: *dropdown* pilihan `Complete` atau `Not Complete`.
   * **Save as Draft**: menyimpan data ke *local database* dengan status `draft` tanpa memblokir *field* yang masih kosong.
   * **Submit**: memvalidasi seluruh *field* wajib dan menyimpan/memperbarui data ke *local database* dengan status `submitted` sehingga tampil pada tab **Online**.
3. **Sinkronisasi, Pengaturan & Cache (`SyncService`, `SettingsScreen`, `CacheService`)**
   * **Simulasi Sync Queue & Retry**: Mendukung antrean sinkronisasi, percobaan ulang (*retry*), dan *idempotency key* untuk mencegah duplikasi data.
   * **Pengaturan Tema (`ThemeSettingsProvider`)**: Mendukung pemilihan tema aplikasi dengan penyimpanan preferensi lokal.
   * **Pembersihan Cache Lokal (`CacheService`)**: Memindai direktori penyimpanan lokal dan menghapus file gambar *orphan* yang tidak lagi direferensikan oleh data di SQLite.

## Pengujian (`flutter test`)
Project dilengkapi unit test, widget test, responsive test, dan stress test pada direktori `test/` yang mencakup:
* Serialisasi *roundtrip* model `DrillingActivity`.
* Logika *filtering*, validasi, dan sinkronisasi pada `DrillingProvider` serta `SyncService` (*retry* & *idempotency key*).
* Persistensi dan perilaku *default* `ThemeSettingsProvider` serta UI `SettingsScreen`.
* Pemindaian dan penghapusan file gambar *orphan* pada `CacheService`.
* Pengujian UI, *responsive layout*, dan penanganan *text overflow* pada `HomeScreen`, `DrillingFormScreen`, `DrillingActivityCard`, dan `SensorReadingBox`.

## Catatan Tambahan
* `flutter_image_compress_common` di-*override* ke direktori lokal `third_party/flutter_image_compress_common` pada `pubspec.yaml` (mencakup implementasi *native* Android dan iOS Objective-C) untuk menjaga kompatibilitas *build*.
* Pengujian sensor perangkat (*accelerometer* dan *gyroscope*) serta kamera disarankan pada perangkat fisik karena simulasi sensor pada *emulator* dapat terbatas.
* Pastikan seluruh *dependency* terpasang (`flutter pub get`), pengujian berjalan normal (`flutter test`), serta *repository* dan *file* APK siap dikumpulkan sesuai ketentuan.
