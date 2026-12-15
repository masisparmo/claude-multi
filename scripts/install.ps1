#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Menyiapkan beberapa instance Claude Desktop yang terpisah di Windows.

.DESCRIPTION
    Menyalin Claude Desktop (paket MSIX resmi) ke folder di dalam Program Files,
    lalu membuat shortcut di Desktop. Setiap shortcut memakai --user-data-dir
    sendiri, sehingga akun dan pengaturannya terpisah.

.PARAMETER Instances
    Jumlah instance tambahan, 1 sampai 9 (default 2). Claude biasa adalah
    instance 1; skrip ini membuat Claude 2 dan seterusnya.

.PARAMETER PortableDir
    Folder tujuan salinan. Harus berada langsung di dalam Program Files, supaya
    program biasa tanpa hak admin tidak bisa mengganti isinya.

.EXAMPLE
    INSTALL.cmd 3
#>
[CmdletBinding()]
param(
    [ValidateRange(1, 9)]
    [int]$Instances = 2,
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
$marker = Join-Path $PortableDir $MarkerName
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

# Jika UAC memakai akun admin lain, shortcut dan profil masuk ke akun itu.
$me = [Security.Principal.WindowsIdentity]::GetCurrent().Name
$loggedOn = (Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue).UserName
if ($loggedOn -and $loggedOn -ne $me) {
    Write-Warn "Skrip berjalan sebagai $me, sedangkan yang login adalah $loggedOn."
    Write-Warn "Shortcut dan profil akan dibuat untuk $me."
}

# --- 2. Cari paket resmi Claude ----------------------------------------------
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

# --- 3. Salin ke folder tujuan -----------------------------------------------
$exe = Join-Path $PortableDir "Claude.exe"
$prefix = "$PortableDir\"
$running = @(Get-CimInstance Win32_Process -Filter "Name='Claude.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.ExecutablePath -and $_.ExecutablePath.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) })
if ($running.Count -gt 0) {
    Write-Warn "Instance tambahan Claude sedang berjalan dan harus ditutup."
    if ((Read-Host "   Tutup sekarang? (y/N)") -ne "y") { Stop-Install "Dibatalkan. Tidak ada yang diubah." }
    $running | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Start-Sleep -Seconds 2
}

Write-Step "Menyalin Claude ke $PortableDir (bisa beberapa menit)..."
New-Item -ItemType Directory -Path $PortableDir -Force | Out-Null
Set-Content -LiteralPath $marker -Value "Dibuat oleh claude-multi. Jangan dihapus." -Encoding ASCII
# /R dan /W: tanpa ini robocopy mengulang sampai sejuta kali dan tampak macet.
& "$env:SystemRoot\System32\robocopy.exe" $srcApp $PortableDir /MIR /XJ /XF $MarkerName /R:2 /W:2 /NFL /NDL /NJH /NJS /NC /NS /NP
if ($LASTEXITCODE -ge 8) { Stop-Install "Penyalinan gagal (kode robocopy $LASTEXITCODE). Jalankan INSTALL.cmd lagi." }

if (-not (Test-Path -LiteralPath $exe) -or
    (Get-FileHash -LiteralPath $exe).Hash -ne (Get-FileHash -LiteralPath $srcExe).Hash) {
    Stop-Install "Salinan Claude.exe tidak sama dengan aslinya."
}
Write-Ok "Tersalin. Versi: $($pkg.Version)"

# --- 4. Buat shortcut --------------------------------------------------------
Write-Step "Membuat $Instances shortcut di Desktop..."
$shell = New-Object -ComObject WScript.Shell
$desktop = [Environment]::GetFolderPath("Desktop")
for ($i = 2; $i -le ($Instances + 1); $i++) {
    $dir = Join-Path $env:APPDATA "Claude-Instance$i"
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $sc = $shell.CreateShortcut((Join-Path $desktop "Claude $i.lnk"))
    $sc.TargetPath = $exe
    $sc.Arguments = "--user-data-dir=`"$dir`""
    $sc.WorkingDirectory = $PortableDir
    $sc.IconLocation = "$exe,0"
    $sc.Description = "Claude Desktop - Instance $i (profil terpisah)"
    $sc.Save()
    Write-Ok "Claude $i  (profil: $dir)"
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
