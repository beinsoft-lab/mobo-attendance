<div style="font-family: Arial, sans-serif; font-size: 12px; line-height: 1.6; text-align: justify;">

<!-- COVER PAGE -->
<div align="center" style="page-break-after: always; padding: 40px 20px; border-bottom: 2px solid #C03355;">
  <br/><br/>
  <h1 style="font-size: 16px; font-weight: bold; color: #C03355; margin-bottom: 10px; text-transform: uppercase;">
    BUKU MANUAL PANDUAN INSTALASI & PEMBARUAN APLIKASI
  </h1>
  <h2 style="font-size: 15px; font-weight: bold; color: #333333; margin-top: 0; margin-bottom: 30px;">
    MOBO ATTENDANCE
  </h2>
  
  <p style="font-size: 13px; font-weight: bold; color: #555555;">
    Edisi Fitur Terbaru & Integrasi Lisensi
  </p>
  
  <div style="margin: 60px 0;">
    <table align="center" style="font-size: 12px; text-align: left; border-collapse: collapse;">
      <tr>
        <td style="padding: 6px 12px; font-weight: bold;">Nama Aplikasi</td>
        <td style="padding: 6px 12px;">: Mobo Attendance</td>
      </tr>
      <tr>
        <td style="padding: 6px 12px; font-weight: bold;">Versi Rilis</td>
        <td style="padding: 6px 12px;">: 1.1.1+9 (Terbaru)</td>
      </tr>
      <tr>
        <td style="padding: 6px 12px; font-weight: bold;">Platform Target</td>
        <td style="padding: 6px 12px;">: Android (ARM64 / ARMv7 / Universal)</td>
      </tr>
      <tr>
        <td style="padding: 6px 12px; font-weight: bold;">Tanggal Dokumen</td>
        <td style="padding: 6px 12px;">: 10 Agustus 2026</td>
      </tr>
      <tr>
        <td style="padding: 6px 12px; font-weight: bold;">Pengembang</td>
        <td style="padding: 6px 12px;">: Tim Pengembang BeInSoft / Mobo Team</td>
      </tr>
    </table>
  </div>

  <br/><br/>
  <p style="font-size: 11px; color: #888888;">
    © 2026 BeInSoft. Hak Cipta Dilindungi Undang-Undang.
  </p>
</div>

<br/>

<!-- DAFTAR ISI -->
<h2 style="font-size: 15px; font-weight: bold; color: #C03355; border-bottom: 1px solid #CCCCCC; padding-bottom: 5px;">
  DAFTAR ISI
</h2>
<ol style="font-size: 12px; line-height: 1.8;">
  <li><a href="#1-pendahuluan">Pendahuluan & Informasi Rilis</a></li>
  <li><a href="#2-prasyarat-perangkat">Prasyarat Perangkat & Sistem Minimal</a></li>
  <li><a href="#3-kasus-1-update-apk-versi-sebelumnya">Kasus 1: Update APK (Versi Sebelumnya Sudah Terinstall)</a>
    <ul>
      <li><a href="#31-langkah-instalasi-langsung-update">Langkah Instalasi Langsung (Update)</a></li>
      <li><a href="#32-penanganan-jika-terjadi-error-saat-update">Penanganan Jika Terjadi Error saat Update</a></li>
    </ul>
  </li>
  <li><a href="#4-kasus-2-instalasi-pertama-kali-clean-install">Kasus 2: Instalasi Pertama Kali (Clean Install / Belum Ada APK)</a>
    <ul>
      <li><a href="#41-mengaktifkan-izin-install-unknown-apps">Mengaktifkan Izin Install Unknown Apps</a></li>
      <li><a href="#42-langkah-instalasi-awal">Langkah Instalasi Awal</a></li>
    </ul>
  </li>
  <li><a href="#5-troubleshooting--faq">Troubleshooting & Pertanyaan Sering Diajukan (FAQ)</a></li>
  <li><a href="#6-dukungan-teknis">Dukungan Teknis & Kontak Support</a></li>
</ol>

<hr style="border: 0; border-top: 1px solid #EEEEEE; margin: 20px 0;"/>

<!-- BAB 1 -->
<h2 id="1-pendahuluan" style="font-size: 15px; font-weight: bold; color: #C03355;">
  1. Pendahuluan & Informasi Rilis
</h2>
<p style="font-size: 12px; text-align: justify;">
  Buku manual ini disusun sebagai panduan resmi penginstalan dan pembaruan aplikasi <strong>Mobo Attendance</strong> versi <strong>1.1.1+9</strong>. Aplikasi Mobo Attendance merupakan solusi absensi berbasis mobile yang terintegrasi dengan backend Odoo dan BeInSoft License Management System.
</p>
<p style="font-size: 12px; text-align: justify;">
  Pada rilis versi terbaru ini, terdapat beberapa peningkatan dan perbaikan penting, antara lain:
</p>
<ul style="font-size: 12px; line-height: 1.6;">
  <li><strong>Penyempurnaan Alur Otentikasi Login (Login Flow & Revalidation):</strong> Pengelolaan koneksi dan verifikasi kredensial Odoo yang lebih stabil dan aman.</li>
  <li><strong>Pengecekan Lisensi Otomatis (License Bootstrap):** Penanganan lisensi fitur pemindaian barcode/QR secara real-time dan transparan.</li>
  <li><strong>Optimasi Performa & Perbaikan Bug:</strong> Peningkatan efisiensi memori dan waktu muat halaman aplikasi.</li>
</ul>

<!-- BAB 2 -->
<h2 id="2-prasyarat-perangkat" style="font-size: 15px; font-weight: bold; color: #C03355;">
  2. Prasyarat Perangkat & Sistem Minimal
</h2>
<p style="font-size: 12px; text-align: justify;">
  Sebelum melakukan proses instalasi, pastikan perangkat Android Anda telah memenuhi spesifikasi minimal berikut:
</p>
<table style="width: 100%; border-collapse: collapse; font-size: 12px; margin: 10px 0;">
  <tr style="background-color: #F8F8F8; border-bottom: 1px solid #DDD;">
    <th style="padding: 8px; text-align: left; font-size: 13px;">Komponen</th>
    <th style="padding: 8px; text-align: left; font-size: 13px;">Spesifikasi Minimal</th>
  </tr>
  <tr style="border-bottom: 1px solid #EEE;">
    <td style="padding: 8px; font-weight: bold;">Sistem Operasi</td>
    <td style="padding: 8px;">Android 6.0 (Marshmallow / API Level 23) atau lebih baru</td>
  </tr>
  <tr style="border-bottom: 1px solid #EEE;">
    <td style="padding: 8px; font-weight: bold;">Arsitektur CPU</td>
    <td style="padding: 8px;">ARM64 (arm64-v8a) / ARM32 (armeabi-v7a) / Universal APK</td>
  </tr>
  <tr style="border-bottom: 1px solid #EEE;">
    <td style="padding: 8px; font-weight: bold;">Kapasitas Penyimpanan</td>
    <td style="padding: 8px;">Sisa ruang memori internal minimal 100 MB</td>
  </tr>
  <tr style="border-bottom: 1px solid #EEE;">
    <td style="padding: 8px; font-weight: bold;">Koneksi Internet</td>
    <td style="padding: 8px;">Terhubung ke jaringan internet (Wi-Fi / Data Seluler) untuk validasi pertama</td>
  </tr>
  <tr style="border-bottom: 1px solid #EEE;">
    <td style="padding: 8px; font-weight: bold;">Izin Kamera & Lokasi</td>
    <td style="padding: 8px;">Izin akses Kamera (untuk Barcode) dan GPS/Lokasi (untuk Absensi)</td>
  </tr>
</table>

<!-- BAB 3 -->
<h2 id="3-kasus-1-update-apk-versi-sebelumnya" style="font-size: 15px; font-weight: bold; color: #C03355;">
  3. Kasus 1: Update APK (Versi Sebelumnya Sudah Terinstall)
</h2>
<p style="font-size: 12px; text-align: justify;">
  Kasus ini berlaku bagi perangkat yang sudah memiliki aplikasi Mobo Attendance versi lama (misalnya versi 1.1.0+8 atau sebelumnya).
</p>

<h3 id="31-langkah-instalasi-langsung-update" style="font-size: 14px; font-weight: bold; color: #333333;">
  3.1 Langkah Instalasi Langsung (Update)
</h3>
<ol style="font-size: 12px; line-height: 1.8; text-align: justify;">
  <li>Unduh file instalasi APK versi terbaru (<code>mobo_attendance_v1.1.1+9.apk</code>).</li>
  <li>Buka file APK yang telah diunduh melalui aplikasi <strong>File Manager</strong> atau riwayat unduhan browser HP Anda.</li>
  <li>Sistem Android akan secara otomatis mengenali bahwa ini adalah pembaruan aplikasi dan menampilkan dialog konfirmasi:
    <br/><em>"Apakah Anda ingin menginstal pembaruan untuk aplikasi ini? Data Anda yang ada tidak akan hilang."</em>
  </li>
  <li>Tekan tombol <strong>"Update"</strong> (atau <strong>"Perbarui"</strong>).</li>
  <li>Tunggu beberapa detik hingga proses instalasi selesai. Setelah muncul opsi <em>"App Installed"</em>, tekan <strong>"Open"</strong> (atau <strong>"Buka"</strong>).</li>
</ol>

<h3 id="32-penanganan-jika-terjadi-error-saat-update" style="font-size: 14px; font-weight: bold; color: #C03355;">
  3.2 Penanganan Jika Terjadi Error saat Update
</h3>
<p style="font-size: 12px; text-align: justify;">
  Dalam beberapa kasus tertentu, penginstalan langsung di atas APK versi lama dapat mengalami kendala. Berikut adalah jenis error yang mungkin muncul beserta langkah penanganannya:
</p>

<h4 style="font-size: 13px; font-weight: bold; color: #333333;">
  A. Error: "App not installed" / "Package conflicts with an existing package"
</h4>
<p style="font-size: 12px; text-align: justify;">
  <strong>Penyebab:</strong> Terjadi ketidakcocokan kunci penandatanganan (<em>signing key / keystore mismatch</em>). Hal ini biasanya terjadi apabila APK lama di-build dengan mode Debug/Dev, sedangkan APK baru menggunakan kunci Release (atau sebaliknya).
</p>
<p style="font-size: 12px; text-align: justify;"><strong>Langkah Penanganan (Solusi):</strong></p>
<ol style="font-size: 12px; line-height: 1.8; text-align: justify;">
  <li>Hapus (Uninstall) aplikasi Mobo Attendance versi lama dari smartphone Anda:
    <ul>
      <li>Buka <strong>Pengaturan (Settings)</strong> ➔ <strong>Aplikasi (Apps)</strong> ➔ Cari <strong>Mobo Attendance</strong>.</li>
      <li>Tekan tombol <strong>Uninstall (Copot Pemasangan)</strong>.</li>
    </ul>
  </li>
  <li>Buka kembali file APK terbaru (<code>mobo_attendance_v1.1.1+9.apk</code>).</li>
  <li>Jalankan instalasi ulang (*Clean Install*). Instalasi akan berjalan sukses tanpa konflik.</li>
</ol>

<h4 style="font-size: 13px; font-weight: bold; color: #333333;">
  B. Aplikasi Masih Menampilkan Data / Lisensi Lama (Cache Stale)
</h4>
<p style="font-size: 12px; text-align: justify;">
  <strong>Penyebab:</strong> Data lisensi atau sesi lama tersimpan di dalam penyimpanan lokal (<em>SharedPreferences / Local Storage</em>).
</p>
<p style="font-size: 12px; text-align: justify;"><strong>Langkah Penanganan (Solusi):</strong></p>
<ol style="font-size: 12px; line-height: 1.8; text-align: justify;">
  <li>Lakukan <strong>Clear Data / Storage</strong> aplikasi:
    <ul>
      <li>Buka <strong>Pengaturan (Settings)</strong> ➔ <strong>Aplikasi (Apps)</strong> ➔ <strong>Mobo Attendance</strong>.</li>
      <li>Pilih <strong>Penyimpanan (Storage)</strong> ➔ Tekan tombol <strong>Hapus Data (Clear Data)</strong> dan <strong>Hapus Memori Cache (Clear Cache)</strong>.</li>
    </ul>
  </li>
  <li>Buka kembali aplikasi Mobo Attendance dan lakukan login ulang.</li>
</ol>

<!-- BAB 4 -->
<h2 id="4-kasus-2-instalasi-pertama-kali-clean-install" style="font-size: 15px; font-weight: bold; color: #C03355;">
  4. Kasus 2: Instalasi Pertama Kali (Clean Install / Belum Ada APK)
</h2>
<p style="font-size: 12px; text-align: justify;">
  Kasus ini berlaku untuk perangkat baru atau perangkat yang belum pernah menginstall aplikasi Mobo Attendance sebelumnya.
</p>

<h3 id="41-mengaktifkan-izin-install-unknown-apps" style="font-size: 14px; font-weight: bold; color: #333333;">
  4.1 Mengaktifkan Izin Install Unknown Apps (Sumber Tidak Dikenal)
</h3>
<p style="font-size: 12px; text-align: justify;">
  Karena aplikasi diinstal langsung melalui file APK (bukan melalui Google Play Store), Android memerlukan izin khusus untuk menginstal aplikasi dari luar.
</p>
<ol style="font-size: 12px; line-height: 1.8; text-align: justify;">
  <li>Buka <strong>Pengaturan (Settings)</strong> di HP Android Anda.</li>
  <li>Masuk ke menu <strong>Keamanan & Privasi (Security & Privacy)</strong> ➔ <strong>Instal Aplikasi Tidak Dikenal (Install Unknown Apps)</strong>.</li>
  <li>Pilih aplikasi yang Anda gunakan untuk mengunduh/membuka file (contoh: <em>Google Chrome</em> atau <em>File Manager / My Files</em>).</li>
  <li>Aktifkan sakelar <strong>"Izinkan dari sumber ini" (Allow from this source)</strong>.</li>
</ol>

<h3 id="42-langkah-instalasi-awal" style="font-size: 14px; font-weight: bold; color: #333333;">
  4.2 Langkah Instalasi Awal
</h3>
<ol style="font-size: 12px; line-height: 1.8; text-align: justify;">
  <li>Unduh file <code>mobo_attendance_v1.1.1+9.apk</code> ke HP Anda.</li>
  <li>Ketuk file APK yang berhasil diunduh.</li>
  <li>Ketika muncul dialog konfirmasi instalasi, tekan tombol <strong>"Install" (Pasang)</strong>.</li>
  <li>Jika muncul pemberitahuan <em>Google Play Protect</em> ("Unrecognized app"), tekan tombol <strong>"Install Anyway" (Tetap Install)</strong>.</li>
  <li>Tunggu hingga proses penginstalan selesai dan tekan <strong>"Open" (Buka)</strong> untuk menjalankan Mobo Attendance.</li>
  <li>Saat aplikasi pertama kali dibuka, berikan izin yang diminta:
    <ul>
      <li>Izin Akses Kamera (diperlukan untuk scan ID/Barcode).</li>
      <li>Izin Akses Lokasi / GPS (diperlukan untuk verifikasi titik koordinat absensi).</li>
    </ul>
  </li>
</ol>

<!-- BAB 5 -->
<h2 id="5-troubleshooting--faq" style="font-size: 15px; font-weight: bold; color: #C03355;">
  5. Troubleshooting & Pertanyaan Sering Diajukan (FAQ)
</h2>

<table style="width: 100%; border-collapse: collapse; font-size: 12px; margin: 10px 0;">
  <tr style="background-color: #F8F8F8; border-bottom: 1px solid #DDD;">
    <th style="padding: 8px; text-align: left; width: 40%; font-size: 13px;">Masalah / Pertanyaan</th>
    <th style="padding: 8px; text-align: left; font-size: 13px;">Solusi / Penjelasan</th>
  </tr>
  <tr style="border-bottom: 1px solid #EEE;">
    <td style="padding: 8px; font-weight: bold;">Gagal Login / Server Not Responding</td>
    <td style="padding: 8px;">Pastikan alamat URL Server Odoo / Bootstrap diketik dengan benar dan HP Anda terhubung ke jaringan internet yang stabil.</td>
  </tr>
  <tr style="border-bottom: 1px solid #EEE;">
    <td style="padding: 8px; font-weight: bold;">Tampilan Barcode / Kamera Blank Hitam</td>
    <td style="padding: 8px;">Buka Pengaturan HP ➔ Aplikasi ➔ Mobo Attendance ➔ Izin (Permissions) ➔ Pastikan izin Kamera diatur ke <em>"Allow" (Izinkan)</em>.</td>
  </tr>
  <tr style="border-bottom: 1px solid #EEE;">
    <td style="padding: 8px; font-weight: bold;">Lisensi Menampilkan "Trial Expired"</td>
    <td style="padding: 8px;">Hubungi Administrator perusahaan Anda untuk memverifikasi apakah status lisensi perangkat / modul di server backend sudah diaktifkan.</td>
  </tr>
  <tr style="border-bottom: 1px solid #EEE;">
    <td style="padding: 8px; font-weight: bold;">File APK Tidak Bisa Dimbuka ("Can't open file")</td>
    <td style="padding: 8px;">Gunakan aplikasi <em>File Manager</em> bawaan HP atau <em>FX File Explorer / ZArchiver</em> untuk membuka dan mengeksekusi file APK.</td>
  </tr>
</table>

<!-- BAB 6 -->
<h2 id="6-dukungan-teknis" style="font-size: 15px; font-weight: bold; color: #C03355;">
  6. Dukungan Teknis & Kontak Support
</h2>
<p style="font-size: 12px; text-align: justify;">
  Apabila Anda mengalami kendala instalasi yang tidak tercantum dalam panduan ini, silakan hubungi tim dukungan teknis BeInSoft melalui kontak berikut:
</p>
<ul style="font-size: 12px; line-height: 1.8;">
  <li><strong>Email Support:</strong> support@beinsoft.co.id</li>
  <li><strong>Portal Helpdesk:</strong> https://helpdesk.beinsoft.co.id</li>
  <li><strong>Dokumentasi Developer:</strong> Mobo Attendance Integration Docs</li>
</ul>

<br/>
<div align="center" style="border-top: 1px solid #DDDDDD; padding-top: 15px; font-size: 11px; color: #777777;">
  <em>Dokumen Panduan Instalasi Mobo Attendance v1.1.1+9 — BeInSoft Indonesia</em>
</div>

</div>
