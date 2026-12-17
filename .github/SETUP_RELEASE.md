# Panduan Release APK & Auto-Update (GitHub + Shorebird + Laravel)

## 1. Push Pertama ke GitHub (Langsung Jalan untuk Presentasi)

1. Buat repository baru di GitHub — **pilih Public** agar link download APK di website Laravel dan fitur cek update di HP bisa diakses tanpa login.
2. Buka **Settings → Actions → General → Workflow permissions**, pilih **Read and write permissions**, lalu klik **Save**.
3. Push dari folder `c:\laragon\www\griyasoft_absensi`:

```powershell
git init
git branch -M main
git add .
git commit -m "Initial release Griyasoft PKL"
git remote add origin https://github.com/fanajalh/absensimobile.git
git push -u origin main
```

Setelah push, buka tab **Actions** di GitHub:
- **Build & Release Android APK** akan otomatis berjalan dan merilis `griyasoft-pkl.apk` + `version.json` ke **Releases (Latest)** *(meski secret keystore & Shorebird belum diisi, build tetap sukses dalam mode prototype)*.
- **Shorebird OTA Patch** otomatis **skip dengan aman (tidak merah)** selama Shorebird belum diaktifkan.

---

## 2. (Opsional, Sangat Disarankan) Pasang Release Keystore Tetap

Agar update APK berikutnya bisa **menimpa APK lama tanpa uninstall**, buat 1 keystore permanen di PC:

```powershell
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias griyasoft
```

Encode ke Base64 lalu salin ke clipboard:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks")) | Set-Clipboard
```

*(Simpan file `upload-keystore.jks` di tempat aman; JANGAN di-commit ke GitHub — sudah otomatis di-ignore di `.gitignore`.)*

Tambahkan 4 secret di GitHub **Settings → Secrets and variables → Actions → Secrets**:

| Nama Secret | Isi |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | Hasil Base64 dari clipboard di atas |
| `ANDROID_KEY_ALIAS` | `griyasoft` (sesuai `-alias` di atas) |
| `ANDROID_KEY_PASSWORD` | Password key |
| `ANDROID_STORE_PASSWORD` | Password keystore |

*(Opsional)* Di tab **Variables** (sebelah Secrets), tambahkan:
- `API_BASE_URL` = URL API Laravel online/tunnel kamu (contoh: `https://api.domainkamu.com/api/v1`) supaya APK otomatis mengarah ke server tersebut.

---

## 3. (Opsional) Aktifkan Shorebird OTA (Update Tanpa Halaman Keamanan)

1. Install & login Shorebird di PC, lalu init di folder proyek ini:
   ```powershell
   shorebird init
   shorebird login:ci
   ```
2. Simpan token hasil `shorebird login:ci` ke GitHub Secret bernama **`SHOREBIRD_TOKEN`**.
3. Commit & push `shorebird.yaml` dan `pubspec.yaml` yang dibuat oleh `shorebird init`.
4. Mulai saat itu:
   - Push yang mengubah `pubspec.yaml` / `android/` (atau tag `v*`) → **Build & Release Android APK** membangun APK dasar Shorebird baru.
   - Push yang hanya mengubah `lib/` → **Shorebird OTA Patch** otomatis mengirim patch ke HP (user cukup tutup & buka ulang app, tanpa download APK & tanpa halaman izin Android).

---

## 4. Tombol Download APK di Website Laravel (Blade)

Link download tetap (selalu mengarah ke versi terbaru otomatis):
- **APK:** `https://github.com/fanajalh/absensimobile/releases/latest/download/griyasoft-pkl.apk`
- **Info Versi JSON:** `https://github.com/fanajalh/absensimobile/releases/latest/download/version.json`

Contoh Blade Laravel (`https://github.com/fanajalh/absensiBE`):

```blade
@php
  $repo = 'fanajalh/absensimobile';
  $apkUrl = "https://github.com/{$repo}/releases/latest/download/griyasoft-pkl.apk";
  $appMeta = cache()->remember('griyasoft_apk_meta', now()->addMinutes(10), function () use ($repo) {
      $res = \Illuminate\Support\Facades\Http::timeout(5)
          ->get("https://github.com/{$repo}/releases/latest/download/version.json");
      return $res->successful() ? $res->json() : null;
  });
@endphp

<a href="{{ $apkUrl }}" class="btn btn-primary" download>
  Download APK Android
  @if($appMeta)
    (v{{ $appMeta['version'] }} · {{ $appMeta['apk_size_mb'] }} MB)
  @endif
</a>
```

---

## 5. Daftar Kode Error GitHub Actions

| Kode | Lokasi | Arti & Solusi |
|---|---|---|
| `ERR-ENV-01` | `pubspec.yaml` | File tidak ada di root repo. |
| `ERR-ENV-02` | `pubspec.yaml` | Format `version:` salah (harus `X.Y.Z+N`, mis. `1.0.0+1`). |
| `ERR-PUB-01` | `flutter pub get` | Dependency/SDK mismatch di `pubspec.yaml`. |
| `ERR-LINT-01` | `flutter analyze` | Ada error/warning kode Dart di `lib/`. |
| `ERR-SIGN-01` | GitHub Secrets | 4 secret keystore hanya terisi sebagian. |
| `ERR-SIGN-02` | `ANDROID_KEYSTORE_BASE64` | Base64 keystore rusak / kosong. |
| `ERR-SIGN-03` | `keytool -list` | Password keystore atau key alias salah. |
| `ERR-SIGN-04` | `build.gradle.kts` | Konfigurasi signing Gradle gagal. |
| `ERR-GRADLE-01..03` | `android/key.properties` | Field `storeFile` / file `.jks` / alias / password kosong. |
| `ERR-BUILD-01` | `flutter build apk` | Error compile Dart / Kotlin / Gradle (lihat ringkasan log). |
| `ERR-BUILD-02` | `shorebird release` | Error build APK via Shorebird. |
| `ERR-BUILD-03` | `gradle.properties` | Gradle kehabisan memori (OOM). |
| `ERR-BUILD-04` | `proguard-rules.pro` | Class hilang saat minify R8 (isi `missing_rules.txt` otomatis dicetak). |
| `ERR-BUILD-05` | Workflow JDK / AGP / Lint | Android Lint crash atau versi JDK tidak cocok dengan AGP (AGP 9.3+ butuh JDK 21). |
| `ERR-OUT-01` | `app-release.apk` | File APK hasil build tidak ditemukan. |
| `ERR-REL-01` | GitHub Releases | Gagal membuat/edit release (aktifkan *Read and write permissions*). |
| `ERR-REL-02` | GitHub Releases | Gagal upload file APK/JSON ke release. |
| `ERR-SB-01` | `SHOREBIRD_TOKEN` | Secret token Shorebird belum diisi. |
| `ERR-SB-02` | `shorebird.yaml` | File belum ada / masih placeholder / belum masuk `assets:`. |
| `ERR-SB-03` | `SHOREBIRD_TOKEN` | Token Shorebird tidak valid / expired (`shorebird login:ci`). |
| `ERR-SB-04` | Shorebird Release | Release dasar versi target belum ada di Shorebird. |
| `ERR-SB-05` | Native diff | Ada perubahan `android/` atau plugin → wajib build APK baru. |
| `ERR-SB-06` | Asset diff | Ada perubahan `assets/` → centang `allow_asset_diffs` saat Run workflow. |
| `ERR-SB-07` | `shorebird patch` | Patch OTA gagal compile. |
| `ERR-SB-08` | `FLUTTER_VERSION` | Versi Flutter belum didukung Shorebird. |
| `ERR-SB-09` | `pubspec.yaml` | Versi release Shorebird sudah ada → naikkan build number `+1`. |
| `ERR-CI-99` | Runner step | Error di step setup (cek tabel status step di Summary). |
