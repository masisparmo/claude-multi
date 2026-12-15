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
4. Pilih tempat menyimpan data: **1** portabel atau **2** AppData (lihat di bawah).
5. Shortcut **Claude 2** dan **Claude 3** muncul di Desktop.

Jumlah instance (1 sampai 9) dan mode juga bisa ditulis langsung dari Command
Prompt di folder repo:

```
INSTALL.cmd 4 portable
INSTALL.cmd 4 appdata
```

Gunakan selalu `INSTALL.cmd`. Menjalankan `scripts\install.ps1` langsung akan
melewati pemeriksaan hash.

## Mode portabel atau AppData

| | Portabel | AppData |
|---|---|---|
| Data aplikasi (login, MCP lokal, pengaturan) | `ClaudePortable\Data\Claude-N\desktop` | `%APPDATA%\Claude-InstanceN` |
| Data Claude Code | `ClaudePortable\Data\Claude-N\claude-code` | `%USERPROFILE%\.claude`, dipakai bersama |
| Cowork lokal di instance tambahan | **Tidak berfungsi** | Bisa, satu instance pada satu waktu |

Cowork lokal tidak berfungsi di mode portabel karena layanan mesin virtualnya
hanya mencari data langsung di bawah folder AppData dan menolak junction
([#98613](https://github.com/anthropics/claude-code/issues/98613)).

Yang tidak ikut tersimpan di folder portabel:

- **Chat biasa, serta skill dan plugin akun.** Semuanya tersimpan di akun Claude.
- **Sebagian data Claude Code.** Claude Desktop masih bisa membaca `CLAUDE.md`
  global dan daftar folder terakhir dari `%USERPROFILE%\.claude`
  ([#115910](https://github.com/anthropics/claude-code/issues/115910)).
- **Folder kerja dan program server MCP** yang Anda simpan di tempat lain.

Pilihan mode diingat. Untuk menggantinya, jalankan `INSTALL.cmd` dengan `portable`
atau `appdata`. Saat pertama kali pindah ke mode portabel, profil di AppData
disalin (tanpa `vm_bundles`) dan aslinya dibiarkan. Riwayat Claude Code di
`%USERPROFILE%\.claude` tidak ikut disalin. Pindah dari portabel ke AppData tidak
menyalin data.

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

Skrip bertanya sebelum menghapus. Data instance hanya dihapus jika Anda
mengetik `HAPUS`. Tambahkan `-KeepProfiles` untuk menyimpannya tanpa ditanya.

## Cadangan dan pindah PC (mode portabel)

Tutup semua Claude, lalu salin `C:\Program Files\ClaudePortable\Data`. Di PC baru,
pasang dulu dengan `INSTALL.cmd 2 portable`, lalu salin isinya ke folder `Data` di
sana. Anda kemungkinan harus login ulang, karena Windows mengunci token login ke
akun Windows asal. Folder ini berisi data login, jadi jangan dibagikan.

## Pindah dari versi lama

Versi lama menyalin Claude ke `C:\ClaudePortable`. Folder itu umumnya bisa
diubah program tanpa hak admin. Jalankan `INSTALL.cmd` versi ini: shortcut
diarahkan ke lokasi baru dan profil lama tetap dipakai. Setelah itu hapus
`C:\ClaudePortable` secara manual.

## Yang dibuat di komputer

| Lokasi | Isi |
|---|---|
| `C:\Program Files\ClaudePortable\App` | Salinan Claude Desktop |
| `C:\Program Files\ClaudePortable\Claude 2.cmd`, ... | Peluncur (mode portabel) |
| `C:\Program Files\ClaudePortable\Data` | Data tiap instance (mode portabel) |
| `%APPDATA%\Claude-Instance2`, `3`, ... | Data tiap instance (mode AppData) |
| `Desktop\Claude 2.lnk`, `Claude 3.lnk`, ... | Shortcut |

## Pengamanan

- Salinan berada di Program Files, sehingga program tanpa hak admin tidak bisa
  mengganti `Claude.exe`.
- Folder `Data` hanya bisa dibuka oleh pengguna yang memasangnya, Administrators,
  dan SYSTEM.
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

- Di mode AppData, instance berbagi folder Claude Code (`%USERPROFILE%\.claude`).
- Fitur yang bergantung pada identitas paket MSIX bisa gagal di salinan ini,
  misalnya penulisan file di subfolder yang terhubung.
- Pada Claude Desktop versi Microsoft Store, login instance tambahan bisa kembali
  ke Claude utama atau tidak selesai, terutama lewat Google.
- Jika UAC meminta akun admin lain, shortcut dan profil dibuat untuk akun itu.
- Setiap instance adalah aplikasi penuh dan memakai RAM sendiri.

## Lisensi

MIT. Hak cipta asli milik radelqui, lihat [LICENSE](LICENSE).
