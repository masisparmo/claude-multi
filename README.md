# Claude Desktop Multi-Instance (Windows)

Jalankan beberapa Claude Desktop sekaligus di Windows. Setiap instance punya
login, server MCP, dan pengaturan sendiri.

Repo ini adalah fork dari
[sypnose-cloud/claude-desktop-multi](https://github.com/sypnose-cloud/claude-desktop-multi)
dengan skrip instalasi yang diperketat. Tidak berafiliasi dengan Anthropic.

> **Status:** logika skrip sudah diuji dengan perintah Windows tiruan, tetapi
> belum diuji menyeluruh di Windows dengan Claude Desktop sungguhan.

## Cara pasang

1. Pasang Claude Desktop resmi dari [claude.com/download](https://claude.com/download)
   atau Microsoft Store.
2. Unduh repo ini (tombol **Code** → **Download ZIP**, lalu ekstrak), atau:
   ```
   git clone https://github.com/masisparmo/claude-multi
   ```
3. Klik dua kali **`INSTALL.cmd`** dan setujui permintaan Administrator.
4. Shortcut **Claude 2** dan **Claude 3** muncul di Desktop.

Untuk jumlah lain (1 sampai 9), jalankan dari Command Prompt di folder repo:

```
INSTALL.cmd 4
```

Gunakan selalu `INSTALL.cmd`. Menjalankan `scripts\install.ps1` langsung akan
melewati pemeriksaan hash.

## Login ke akun berbeda

Lakukan login pertama **satu per satu**, dengan jendela Claude lain ditutup.
Login kembali ke aplikasi lewat tautan `claude://`, dan tautan itu bisa masuk ke
instance yang salah jika beberapa instance sedang terbuka.

1. Tutup semua Claude, termasuk ikon di dekat jam.
2. Buka **Claude 2** saja, lalu selesaikan login.
3. Tutup, buka **Claude 3**, lalu login dengan akun lain.

Setelah itu semua instance bisa dibuka bersamaan.

## Memperbarui

Salinan tidak ikut diperbarui otomatis. Setelah Claude Desktop diperbarui,
jalankan `INSTALL.cmd` lagi. Login dan pengaturan instance tetap ada.

## Menghapus

Buka PowerShell **sebagai Administrator**, masuk ke folder repo, lalu jalankan:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1
```

Skrip bertanya sebelum menghapus. Profil instance hanya dihapus jika Anda
mengetik `HAPUS`. Tambahkan `-KeepProfiles` untuk menyimpannya tanpa ditanya.

## Pindah dari versi lama

Versi lama menyalin Claude ke `C:\ClaudePortable`. Folder itu umumnya bisa
diubah program tanpa hak admin. Jalankan `INSTALL.cmd` versi ini: shortcut
diarahkan ke lokasi baru dan profil lama tetap dipakai. Setelah itu hapus
`C:\ClaudePortable` secara manual.

## Yang dibuat di komputer

| Lokasi | Isi |
|---|---|
| `C:\Program Files\ClaudePortable\` | Salinan Claude Desktop |
| `%APPDATA%\Claude-Instance2`, `3`, ... | Profil tiap instance |
| `Desktop\Claude 2.lnk`, `Claude 3.lnk`, ... | Shortcut |

## Pengamanan

- Salinan berada di Program Files, sehingga program tanpa hak admin tidak bisa
  mengganti `Claude.exe`.
- Hanya paket dengan identitas resmi Anthropic yang disalin:
  `Claude_pzs8sxrjxfjjc` (unduhan langsung) dan
  `AnthropicPBC.Claude_fnn82j28hfe8t` (Microsoft Store).
- Tanda tangan digital `Claude.exe` diperiksa. Tanda tangan rusak menghentikan
  instalasi.
- Skrip hanya menimpa atau menghapus folder yang dibuatnya sendiri.
- `INSTALL.cmd` memeriksa SHA-256 `install.ps1` sebelum menjalankannya. Ini
  mendeteksi file yang rusak atau berubah sendiri. Ini **bukan** bukti keaslian,
  karena orang yang bisa mengubah repo bisa mengubah skrip dan hash sekaligus.

### Jika Anda mengubah `install.ps1`

Simpan dengan akhir baris LF, lalu masukkan hash baru ke `EXPECTED_HASH` di
`INSTALL.cmd`:

```powershell
(Get-FileHash .\scripts\install.ps1 -Algorithm SHA256).Hash
```

## Keterbatasan

- Instance berbagi folder konfigurasi Claude Code (`%USERPROFILE%\.claude`).
- Fitur yang bergantung pada identitas paket MSIX bisa gagal di salinan ini,
  misalnya penulisan file di subfolder yang terhubung.
- Pada Claude Desktop versi Microsoft Store, login instance tambahan bisa kembali
  ke Claude utama atau tidak selesai, terutama lewat Google.
- Jika UAC meminta akun admin lain, shortcut dan profil dibuat untuk akun itu.
- Setiap instance adalah aplikasi penuh dan memakai RAM sendiri.

## Lisensi

MIT. Hak cipta asli milik radelqui, lihat [LICENSE](LICENSE).
