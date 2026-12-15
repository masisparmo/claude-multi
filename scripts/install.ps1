#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Menyiapkan beberapa instance Claude Desktop yang terpisah di Windows.

.DESCRIPTION
    Menyalin Claude Desktop (paket MSIX resmi) ke folder di dalam Program Files,
    lalu membuat shortcut di Desktop. Setiap instance memakai --user-data-dir
    sendiri, sehingga akun dan pengaturannya terpisah.

.PARAMETER Instances
    Jumlah instance tambahan, 1 sampai 9 (default 2). Claude biasa adalah
    instance 1; skrip ini membuat Claude 2 dan seterusnya.

.PARAMETER DataMode
    Portable: data instance disimpan di folder Data di dalam PortableDir.
              Cowork lokal tidak berfungsi di instance ini.
    AppData : data instance disimpan di %APPDATA%\Claude-InstanceN.
    Jika kosong, dipakai pilihan dari instalasi sebelumnya, atau ditanyakan.

.PARAMETER PortableDir
    Folder tujuan salinan. Harus berada langsung di dalam Program Files, supaya
    program biasa tanpa hak admin tidak bisa mengganti isinya.

.EXAMPLE
    INSTALL.cmd 3 portable
#>
[CmdletBinding()]
param(
    [ValidateRange(1, 9)]
    [int]$Instances = 2,
    [ValidateSet("Portable", "AppData")]
    [string]$DataMode,
    [string]$PortableDir = (Join-Path $env:ProgramFiles "ClaudePortable")
)
$ErrorActionPreference = "Stop"

$MarkerName = ".claude-multi"
$LegacyDir  = "C:\ClaudePortable"
# Identitas paket resmi Anthropic: unduhan langsung dan Microsoft Store.
$OfficialFamilies = @("Claude_pzs8sxrjxfjjc", "AnthropicPBC.Claude_fnn82j28hfe8t")

function Write-Step($msg) { Write-Host "`n>> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "   $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "   $msg" -ForegroundColor Yellow }
function Stop-Install($msg) { Write-Host "`n[GAGAL] $msg" -ForegroundColor Red; exit 1 }

Write-Host "=== Claude Desktop Multi-Instance (Windows) ===" -ForegroundColor Cyan

# --- 1. Periksa folder tujuan ------------------------------------------------
# robocopy /MIR menghapus isi lain di folder tujuan, jadi tujuan dibatasi ketat.
$PortableDir = [IO.Path]::GetFullPath($PortableDir).TrimEnd('\')
if ([IO.Path]::GetDirectoryName($PortableDir) -ne $env:ProgramFiles.TrimEnd('\')) {
    Stop-Install "PortableDir harus berada langsung di dalam $env:ProgramFiles."
}
if ([IO.Path]::GetFileName($PortableDir) -notmatch '^[A-Za-z0-9 _.-]+$') {
    Stop-Install "Nama folder hanya boleh berisi huruf, angka, spasi, titik, _ dan -."
}
$marker  = Join-Path $PortableDir $MarkerName
$appDir  = Join-Path $PortableDir "App"
$dataDir = Join-Path $PortableDir "Data"
if (Test-Path -LiteralPath $PortableDir) {
    $target = Get-Item -LiteralPath $PortableDir -Force
    if (-not $target.PSIsContainer -or ($target.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        Stop-Install "$PortableDir bukan folder biasa."
    }
    $hasContent = [bool](Get-ChildItem -LiteralPath $PortableDir -Force | Select-Object -First 1)
    if ($hasContent -and -not (Test-Path -LiteralPath $marker)) {
        Stop-Install "$PortableDir sudah berisi file lain yang tidak dibuat oleh skrip ini."
    }
}

# --- 2. Tentukan lokasi data -------------------------------------------------
if (-not $DataMode -and (Test-Path -LiteralPath $marker)) {
    $saved = Get-Content -LiteralPath $marker | Where-Object { $_ -match '^mode=(Portable|AppData)$' } | Select-Object -First 1
    if ($saved) { $DataMode = $saved.Substring(5); Write-Ok "Memakai mode sebelumnya: $DataMode" }
}
while (-not $DataMode) {
    Write-Host "`nSimpan data instance di mana?"
    Write-Host "  1. Portabel: program dan data di satu folder ($PortableDir)."
    Write-Host "     Cowork lokal TIDAK berfungsi di instance tambahan."
    Write-Host "  2. AppData: data di $env:APPDATA. Pilih ini jika memakai Cowork lokal."
    switch (Read-Host "Pilih 1 atau 2") { "1" { $DataMode = "Portable" } "2" { $DataMode = "AppData" } }
}
$portable = $DataMode -eq "Portable"

# Jika UAC memakai akun admin lain, shortcut dan profil masuk ke akun itu.
$me = [Security.Principal.WindowsIdentity]::GetCurrent().Name
$loggedOn = (Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue).UserName
if ($loggedOn -and $loggedOn -ne $me) {
    Write-Warn "Skrip berjalan sebagai $me, sedangkan yang login adalah $loggedOn."
    if ($portable) { Stop-Install "Mode portabel harus dipasang dari akun Windows yang akan memakainya." }
    Write-Warn "Shortcut dan profil akan dibuat untuk $me."
}

# --- 3. Cari paket resmi Claude ----------------------------------------------
Write-Step "Mencari Claude Desktop resmi..."
function Select-Official($packages) {
    $packages | Where-Object { $OfficialFamilies -contains $_.PackageFamilyName } |
        Sort-Object { [version]$_.Version } -Descending | Select-Object -First 1
}
$pkg = Select-Official (Get-AppxPackage -Name "*Claude*")
if (-not $pkg) { $pkg = Select-Official (Get-AppxPackage -AllUsers -Name "*Claude*") }
if (-not $pkg) {
    Stop-Install "Paket resmi Claude Desktop dari Anthropic tidak ditemukan. Pasang dulu dari claude.com/download."
}
Write-Ok "Paket: $($pkg.PackageFullName)"

$srcApp = Join-Path $pkg.InstallLocation "app"
$srcExe = Join-Path $srcApp "Claude.exe"
if (-not (Test-Path -LiteralPath $srcExe)) { Stop-Install "File tidak ditemukan: $srcExe" }

# Identitas paket sudah dijamin Windows. Tanda tangan file adalah lapisan kedua.
$sig = Get-AuthenticodeSignature -LiteralPath $srcExe
if ("$($sig.Status)" -eq "HashMismatch") {
    Stop-Install "Tanda tangan digital Claude.exe rusak: file telah berubah. Pasang ulang Claude Desktop."
} elseif ("$($sig.Status)" -eq "Valid" -and $sig.SignerCertificate.Subject -match 'O="?Anthropic, PBC"?') {
    Write-Ok "Tanda tangan digital: Anthropic, PBC (valid)"
} else {
    Write-Warn "Tanda tangan Anthropic pada Claude.exe tidak terbaca (status: $($sig.Status))."
    Write-Warn "Dilanjutkan karena identitas paketnya resmi."
}

# --- 4. Salin program --------------------------------------------------------
$exe = Join-Path $appDir "Claude.exe"
$prefix = "$PortableDir\"
$running = @(Get-CimInstance Win32_Process -Filter "Name='Claude.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.ExecutablePath -and $_.ExecutablePath.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) })
if ($running.Count -gt 0) {
    Write-Warn "Instance tambahan Claude sedang berjalan dan harus ditutup."
    if ((Read-Host "   Tutup sekarang? (y/N)") -ne "y") { Stop-Install "Dibatalkan. Tidak ada yang diubah." }
    $running | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Start-Sleep -Seconds 2
}

Write-Step "Menyalin Claude ke $appDir (bisa beberapa menit)..."
New-Item -ItemType Directory -Path $PortableDir -Force | Out-Null
Set-Content -LiteralPath $marker -Value @("Dibuat oleh claude-multi. Jangan dihapus.", "mode=$DataMode") -Encoding ASCII
# /MIR hanya untuk folder App, supaya folder Data tidak pernah tersentuh.
# /R dan /W: tanpa ini robocopy mengulang sampai sejuta kali dan tampak macet.
& "$env:SystemRoot\System32\robocopy.exe" $srcApp $appDir /MIR /XJ /R:2 /W:2 /NFL /NDL /NJH /NJS /NC /NS /NP
if ($LASTEXITCODE -ge 8) { Stop-Install "Penyalinan gagal (kode robocopy $LASTEXITCODE). Jalankan INSTALL.cmd lagi." }

if (-not (Test-Path -LiteralPath $exe) -or
    (Get-FileHash -LiteralPath $exe).Hash -ne (Get-FileHash -LiteralPath $srcExe).Hash) {
    Stop-Install "Salinan Claude.exe tidak sama dengan aslinya."
}
Write-Ok "Tersalin. Versi: $($pkg.Version)"

# Versi skrip sebelumnya menaruh program langsung di PortableDir.
if (Test-Path -LiteralPath (Join-Path $PortableDir "Claude.exe")) {
    Get-ChildItem -LiteralPath $PortableDir -Force |
        Where-Object { @("App", "Data", $MarkerName) -notcontains $_.Name } |
        Remove-Item -Recurse -Force
}

# --- 5. Siapkan folder data --------------------------------------------------
if ($portable) {
    Write-Step "Menyiapkan folder data $dataDir..."
    New-Item -ItemType Directory -Path $dataDir -Force | Out-Null
    # Hanya pengguna ini, Administrators, dan SYSTEM yang boleh membuka data.
    $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    & "$env:SystemRoot\System32\icacls.exe" $dataDir /inheritance:r /grant:r "*${sid}:(OI)(CI)M" "*S-1-5-32-544:(OI)(CI)F" "*S-1-5-18:(OI)(CI)F" | Out-Null
    if ($LASTEXITCODE -ne 0) { Stop-Install "Izin folder $dataDir gagal diatur." }
    for ($i = 2; $i -le ($Instances + 1); $i++) {
        $instDir = Join-Path $dataDir "Claude-$i"
        $desktopData = Join-Path $instDir "desktop"
        New-Item -ItemType Directory -Path $instDir -Force | Out-Null
        if ((Get-Item -LiteralPath $instDir -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) {
            Stop-Install "$instDir bukan folder biasa."
        }
        New-Item -ItemType Directory -Path (Join-Path $instDir "claude-code") -Force | Out-Null
        if (Test-Path -LiteralPath $desktopData) { continue }
        # Bawa profil lama dari AppData. Aslinya tidak diubah.
        $old = Join-Path $env:APPDATA "Claude-Instance$i"
        if ((Test-Path -LiteralPath $old) -and (Get-ChildItem -LiteralPath $old -Force | Select-Object -First 1)) {
            Write-Host "   Menyalin profil lama Claude $i dari $old..."
            & "$env:SystemRoot\System32\robocopy.exe" $old $desktopData /E /XJ /XD vm_bundles /R:2 /W:2 /NFL /NDL /NJH /NJS /NC /NS /NP
            if ($LASTEXITCODE -ge 8) {
                Remove-Item -LiteralPath $desktopData -Recurse -Force -ErrorAction SilentlyContinue
                Stop-Install "Profil lama Claude $i gagal disalin. Profil aslinya tidak berubah."
            }
            Write-Ok "Profil lama disalin (tanpa vm_bundles). Aslinya masih ada di AppData."
        }
        New-Item -ItemType Directory -Path $desktopData -Force | Out-Null
    }
}

# --- 6. Buat shortcut --------------------------------------------------------
Write-Step "Membuat $Instances shortcut di Desktop..."
$shell = New-Object -ComObject WScript.Shell
$desktop = [Environment]::GetFolderPath("Desktop")
for ($i = 2; $i -le ($Instances + 1); $i++) {
    $sc = $shell.CreateShortcut((Join-Path $desktop "Claude $i.lnk"))
    if ($portable) {
        # Peluncur memakai path relatif dan mengarahkan Claude Code ke folder Data.
        $dir = Join-Path $dataDir "Claude-$i"
        $launcher = Join-Path $PortableDir "Claude $i.cmd"
        Set-Content -LiteralPath $launcher -Encoding ASCII -Value @(
            '@echo off'
            'setlocal DisableDelayedExpansion'
            "set `"CLAUDE_CONFIG_DIR=%~dp0Data\Claude-$i\claude-code`""
            "start `"`" /d `"%~dp0App`" `"%~dp0App\Claude.exe`" --user-data-dir=`"%~dp0Data\Claude-$i\desktop`""
        )
        $sc.TargetPath = $launcher
        $sc.Arguments = ""
        $sc.WindowStyle = 7
    } else {
        $dir = Join-Path $env:APPDATA "Claude-Instance$i"
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
        $sc.TargetPath = $exe
        $sc.Arguments = "--user-data-dir=`"$dir`""
        $sc.WindowStyle = 1
    }
    $sc.WorkingDirectory = $appDir
    $sc.IconLocation = "$exe,0"
    $sc.Description = "Claude Desktop - Instance $i (profil terpisah)"
    $sc.Save()
    Write-Ok "Claude $i  (data: $dir)"
}

Write-Host "`n=== Selesai ===" -ForegroundColor Green
Write-Host @"

 PENTING saat login pertama:
 Buka satu instance baru saja, dengan semua jendela Claude lain DITUTUP.
 Selesaikan login, baru buka instance berikutnya.

 Setelah Claude Desktop diperbarui, jalankan INSTALL.cmd lagi.
"@
if (Test-Path -LiteralPath (Join-Path $LegacyDir "Claude.exe")) {
    Write-Warn "Salinan lama masih ada di $LegacyDir dan tidak lagi dipakai shortcut di atas."
    Write-Warn "Tutup Claude dari salinan itu, lalu hapus foldernya secara manual."
}
exit 0
