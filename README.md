# Claude Desktop Multi-Instance (Windows)

[![Read in English](https://img.shields.io/badge/Read%20in-English-1f6feb?style=for-the-badge)](#english)
[![Baca dalam Bahasa Indonesia](https://img.shields.io/badge/Baca%20dalam-Bahasa%20Indonesia-d1242f?style=for-the-badge)](#bahasa-indonesia)

## English

Run several Claude Desktop instances side by side on Windows. Each instance has
its own login, local MCP servers, and settings. Your original Claude Desktop is
left as it is.

This is a fork of
[sypnose-cloud/claude-desktop-multi](https://github.com/sypnose-cloud/claude-desktop-multi)
with hardened install scripts and a portable mode. Not affiliated with Anthropic.

> **Status:** the script logic has been tested with simulated Windows commands,
> but not yet end to end on Windows with a real Claude Desktop.

### Install

1. Install the official Claude Desktop from
   [claude.com/download](https://claude.com/download) or the Microsoft Store.
2. Download this repo (**Code** → **Download ZIP**, then extract), or run:
   ```
   git clone https://github.com/masisparmo/claude-multi
   ```
3. Double-click **`INSTALL.cmd`** and approve the Administrator prompt.
4. Choose where to store the data: **1** for Portable or **2** for AppData.
5. **Claude 2** and **Claude 3** shortcuts appear on your Desktop.

The installer's messages are in Indonesian. The ones that need an answer are:

| Prompt | Meaning |
|---|---|
| `Pilih 1 atau 2` | Choose 1 (Portable) or 2 (AppData) |
| `Tutup sekarang? (y/N)` | Close the running extra instances now? |

### Number of instances

Run `INSTALL.cmd` from a Command Prompt in the repo folder. The number counts
**extra** instances, on top of your original Claude:

| Command | Creates |
|---|---|
| `INSTALL.cmd 1 portable` | Claude 2 |
| `INSTALL.cmd 2 portable` | Claude 2 and 3 |
| `INSTALL.cmd 3 portable` | Claude 2, 3, and 4 |

The limit is 9. Use `appdata` instead of `portable` for the other mode. Adding
instances later keeps the existing data.

Always use `INSTALL.cmd`. Running `scripts\install.ps1` directly skips the hash
check.

### Portable or AppData mode

| | Portable | AppData |
|---|---|---|
| App data (login, local MCP, settings) | `ClaudePortable\Data\Claude-N\desktop` | `%APPDATA%\Claude-InstanceN` |
| Claude Code data | `ClaudePortable\Data\Claude-N\claude-code` | `%USERPROFILE%\.claude`, shared |
| Local Cowork in extra instances | **Does not work** | Should work, one instance at a time |

In portable mode the program and all instance data live in one folder:

```
C:\Program Files\ClaudePortable\
├─ App\              Claude program, shared by all instances
├─ Claude 2.cmd      launcher
├─ Claude 3.cmd
└─ Data\
   ├─ Claude-2\      desktop\ and claude-code\
   └─ Claude-3\      desktop\ and claude-code\
```

Local Cowork does not work in portable mode because its virtual machine service
only looks for data directly under the AppData folders and refuses junctions
([#98613](https://github.com/anthropics/claude-code/issues/98613)).

Your choice is remembered for the next update. To change it, run `INSTALL.cmd`
with `portable` or `appdata`. The first time you switch to portable, profiles of
the **extra** instances in AppData are copied (without `vm_bundles`) and the
originals are kept. Claude Code history in `%USERPROFILE%\.claude` is not copied.
Switching from portable to AppData does not copy any data.

### What is not stored in the portable folder

- **Regular chats, plus account skills, plugins, and connectors.** They are stored
  in your Claude account. If you sign in to the same account in two instances, both
  show the same chats, and deleting one deletes it in both. Use a different account
  per instance.
- **Some Claude Code data.** Claude Desktop may still read the global `CLAUDE.md`
  and the recent folders list from `%USERPROFILE%\.claude`
  ([#115910](https://github.com/anthropics/claude-code/issues/115910)).
- **Project folders and MCP server programs** that you keep elsewhere.

### Your original Claude Desktop

The scripts only read its program files to make the copy. Its settings, local MCP
servers, and `.claude` folder are not changed, moved, or deleted, including on
uninstall.

### Signing in to different accounts

Do the first sign-in **one instance at a time**, with every other Claude window
closed. Sign-in returns to the app through a `claude://` link, which can land in
the wrong instance when several are open.

1. Close every Claude, including the icon near the clock.
2. Open **Claude 2** only and finish signing in.
3. Close it, open **Claude 3**, and sign in with another account.

After that, all instances can run at the same time.

### Updating

The copy does not update itself. After Claude Desktop updates, run `INSTALL.cmd`
again. Instance logins and settings are kept.

### Backup and moving to another PC (portable mode)

Close every Claude, then copy `C:\Program Files\ClaudePortable\Data`. On the new
PC, run `INSTALL.cmd 2 portable` first, then copy the contents into its `Data`
folder. You will probably need to sign in again, because Windows ties login tokens
to the original Windows account. The folder holds login data, so do not share it.

### Uninstall

Open PowerShell **as Administrator**, go to the repo folder, then run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1
```

Answer `y` to `Lanjutkan?` (Continue?). Instance data is deleted only if you then
type `HAPUS` (delete); press Enter to keep it. Add `-KeepProfiles` to keep it
without being asked.

### Moving from the older version

The older version copied Claude to `C:\ClaudePortable`, a folder that programs
without admin rights can usually modify. Run this version's `INSTALL.cmd`: the
shortcuts are pointed at the new location. In AppData mode the old profiles are
used as they are; in portable mode they are copied. Then delete `C:\ClaudePortable`
yourself.

### What gets created

| Location | Contents |
|---|---|
| `C:\Program Files\ClaudePortable\App` | Copy of Claude Desktop |
| `C:\Program Files\ClaudePortable\Claude 2.cmd`, ... | Launchers (portable mode) |
| `C:\Program Files\ClaudePortable\Data` | Data of each instance (portable mode) |
| `%APPDATA%\Claude-Instance2`, `3`, ... | Data of each instance (AppData mode) |
| `Desktop\Claude 2.lnk`, `Claude 3.lnk`, ... | Shortcuts |

### Security

- The copy lives in Program Files, so programs without admin rights cannot replace
  `Claude.exe`.
- The `Data` folder can only be opened by the user who installed it,
  Administrators, and SYSTEM.
- Only packages with Anthropic's official identity are copied:
  `Claude_pzs8sxrjxfjjc` (direct download) and
  `AnthropicPBC.Claude_fnn82j28hfe8t` (Microsoft Store).
- The digital signature of `Claude.exe` is checked. A broken signature stops the
  installation.
- The scripts only overwrite or delete folders they created.
- `INSTALL.cmd` checks the SHA-256 of `install.ps1` before running it. This detects
  a damaged or accidentally changed file. It is **not** proof of authenticity:
  anyone who can change the repo can change both the script and the hash.

If you edit `install.ps1`, save it with LF line endings and put the new hash in
`EXPECTED_HASH` in `INSTALL.cmd`:

```powershell
(Get-FileHash .\scripts\install.ps1 -Algorithm SHA256).Hash
```

### Limitations

- In AppData mode, instances share the Claude Code folder (`%USERPROFILE%\.claude`).
- Features that depend on the MSIX package identity can fail in the copy, such as
  writing files in subfolders of connected folders.
- With the Microsoft Store version of Claude Desktop, sign-in for an extra instance
  may return to the original Claude or never finish, especially with Google.
- Portable mode must be installed from the Windows account that will use it. In
  AppData mode, if UAC asks for another admin account, the shortcuts and profiles
  are created for that account.
- Every instance is a full app and uses its own RAM.

### License

MIT. Original copyright by radelqui, see [LICENSE](LICENSE).

---

## Bahasa Indonesia

[![Read in English](https://img.shields.io/badge/Read%20in-English-1f6feb?style=for-the-badge)](#english)

Jalankan beberapa Claude Desktop sekaligus di Windows. Setiap instance punya
login, server MCP lokal, dan pengaturan sendiri. Claude Desktop asli Anda dibiarkan
apa adanya.

Repo ini adalah fork dari
[sypnose-cloud/claude-desktop-multi](https://github.com/sypnose-cloud/claude-desktop-multi)
dengan skrip instalasi yang diperketat dan mode portabel. Tidak berafiliasi dengan
Anthropic.

> **Status:** logika skrip sudah diuji dengan perintah Windows tiruan, tetapi
> belum diuji menyeluruh di Windows dengan Claude Desktop sungguhan.

### Cara pasang

1. Pasang Claude Desktop resmi dari [claude.com/download](https://claude.com/download)
   atau Microsoft Store.
2. Unduh repo ini (tombol **Code** → **Download ZIP**, lalu ekstrak), atau jalankan:
   ```
   git clone https://github.com/masisparmo/claude-multi
   ```
3. Klik dua kali **`INSTALL.cmd`** dan setujui permintaan Administrator.
4. Pilih tempat menyimpan data: **1** untuk Portabel atau **2** untuk AppData.
5. Shortcut **Claude 2** dan **Claude 3** muncul di Desktop.

### Jumlah instance

Jalankan `INSTALL.cmd` dari Command Prompt di folder repo. Angkanya adalah jumlah
instance **tambahan**, di luar Claude asli:

| Perintah | Hasil |
|---|---|
| `INSTALL.cmd 1 portable` | Claude 2 |
| `INSTALL.cmd 2 portable` | Claude 2 dan 3 |
| `INSTALL.cmd 3 portable` | Claude 2, 3, dan 4 |

Maksimalnya 9. Ganti `portable` dengan `appdata` untuk mode yang lain. Menambah
instance di kemudian hari tidak menghapus data yang sudah ada.

Gunakan selalu `INSTALL.cmd`. Menjalankan `scripts\install.ps1` langsung akan
melewati pemeriksaan hash.

### Mode portabel atau AppData

| | Portabel | AppData |
|---|---|---|
| Data aplikasi (login, MCP lokal, pengaturan) | `ClaudePortable\Data\Claude-N\desktop` | `%APPDATA%\Claude-InstanceN` |
| Data Claude Code | `ClaudePortable\Data\Claude-N\claude-code` | `%USERPROFILE%\.claude`, dipakai bersama |
| Cowork lokal di instance tambahan | **Tidak berfungsi** | Seharusnya bisa, satu instance pada satu waktu |

Di mode portabel, program dan semua data instance berada di satu folder:

```
C:\Program Files\ClaudePortable\
├─ App\              program Claude, dipakai bersama
├─ Claude 2.cmd      peluncur
├─ Claude 3.cmd
└─ Data\
   ├─ Claude-2\      desktop\ dan claude-code\
   └─ Claude-3\      desktop\ dan claude-code\
```

Cowork lokal tidak berfungsi di mode portabel karena layanan mesin virtualnya
hanya mencari data langsung di bawah folder AppData dan menolak junction
([#98613](https://github.com/anthropics/claude-code/issues/98613)).

Pilihan mode diingat untuk pembaruan berikutnya. Untuk menggantinya, jalankan
`INSTALL.cmd` dengan `portable` atau `appdata`. Saat pertama kali pindah ke mode
portabel, profil instance **tambahan** di AppData disalin (tanpa `vm_bundles`) dan
aslinya dibiarkan. Riwayat Claude Code di `%USERPROFILE%\.claude` tidak ikut
disalin. Pindah dari portabel ke AppData tidak menyalin data.

### Yang tidak tersimpan di folder portabel

- **Chat biasa, serta skill, plugin, dan connector akun.** Semuanya tersimpan di
  akun Claude. Jika Anda login dengan akun yang sama di dua instance, keduanya
  menampilkan chat yang sama, dan chat yang dihapus di satu instance hilang di
  keduanya. Gunakan akun berbeda untuk tiap instance.
- **Sebagian data Claude Code.** Claude Desktop masih bisa membaca `CLAUDE.md`
  global dan daftar folder terakhir dari `%USERPROFILE%\.claude`
  ([#115910](https://github.com/anthropics/claude-code/issues/115910)).
- **Folder kerja dan program server MCP** yang Anda simpan di tempat lain.

### Claude Desktop asli

Skrip hanya membaca file programnya untuk disalin. Pengaturan, MCP lokal, dan
folder `.claude` tidak diubah, dipindah, atau dihapus, termasuk saat uninstall.

### Login ke akun berbeda

Lakukan login pertama **satu per satu**, dengan semua jendela Claude lain ditutup.
Login kembali ke aplikasi lewat tautan `claude://`, dan tautan itu bisa masuk ke
instance yang salah jika beberapa instance sedang terbuka.

1. Tutup semua Claude, termasuk ikon di dekat jam.
2. Buka **Claude 2** saja, lalu selesaikan login.
3. Tutup, buka **Claude 3**, lalu login dengan akun lain.

Setelah itu semua instance bisa dibuka bersamaan.

### Memperbarui

Salinan tidak ikut diperbarui otomatis. Setelah Claude Desktop diperbarui,
jalankan `INSTALL.cmd` lagi. Login dan pengaturan instance tetap ada.

### Cadangan dan pindah PC (mode portabel)

Tutup semua Claude, lalu salin `C:\Program Files\ClaudePortable\Data`. Di PC baru,
jalankan dulu `INSTALL.cmd 2 portable`, lalu salin isinya ke folder `Data` di sana.
Anda kemungkinan harus login ulang, karena Windows mengunci token login ke akun
Windows asal. Folder ini berisi data login, jadi jangan dibagikan.

### Menghapus

Buka PowerShell **sebagai Administrator**, masuk ke folder repo, lalu jalankan:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1
```

Jawab `y` untuk melanjutkan. Data instance hanya dihapus jika Anda kemudian
mengetik `HAPUS`; tekan Enter untuk menyimpannya. Tambahkan `-KeepProfiles` untuk
menyimpannya tanpa ditanya.

### Pindah dari versi lama

Versi lama menyalin Claude ke `C:\ClaudePortable`, folder yang umumnya bisa diubah
program tanpa hak admin. Jalankan `INSTALL.cmd` versi ini: shortcut diarahkan ke
lokasi baru. Di mode AppData, profil lama langsung dipakai; di mode portabel,
profil lama disalin. Setelah itu hapus `C:\ClaudePortable` secara manual.

### Yang dibuat di komputer

| Lokasi | Isi |
|---|---|
| `C:\Program Files\ClaudePortable\App` | Salinan Claude Desktop |
| `C:\Program Files\ClaudePortable\Claude 2.cmd`, ... | Peluncur (mode portabel) |
| `C:\Program Files\ClaudePortable\Data` | Data tiap instance (mode portabel) |
| `%APPDATA%\Claude-Instance2`, `3`, ... | Data tiap instance (mode AppData) |
| `Desktop\Claude 2.lnk`, `Claude 3.lnk`, ... | Shortcut |

### Pengamanan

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

Jika Anda mengubah `install.ps1`, simpan dengan akhir baris LF, lalu masukkan hash
baru ke `EXPECTED_HASH` di `INSTALL.cmd`:

```powershell
(Get-FileHash .\scripts\install.ps1 -Algorithm SHA256).Hash
```

### Keterbatasan

- Di mode AppData, instance berbagi folder Claude Code (`%USERPROFILE%\.claude`).
- Fitur yang bergantung pada identitas paket MSIX bisa gagal di salinan ini,
  misalnya penulisan file di subfolder dari folder yang terhubung.
- Pada Claude Desktop versi Microsoft Store, login instance tambahan bisa kembali
  ke Claude asli atau tidak selesai, terutama lewat Google.
- Mode portabel harus dipasang dari akun Windows yang akan memakainya. Di mode
  AppData, jika UAC meminta akun admin lain, shortcut dan profil dibuat untuk akun
  itu.
- Setiap instance adalah aplikasi penuh dan memakai RAM sendiri.

### Lisensi

MIT. Hak cipta asli milik radelqui, lihat [LICENSE](LICENSE).
