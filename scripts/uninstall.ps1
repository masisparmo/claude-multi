#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Menghapus salinan Claude, shortcut-nya, dan (jika disetujui) data instance.
    Claude Desktop biasa tidak disentuh.

.PARAMETER KeepProfiles
    Simpan semua data instance tanpa bertanya.
#>
[CmdletBinding()]
param(
    [string]$PortableDir = (Join-Path $env:ProgramFiles "ClaudePortable"),
    [switch]$KeepProfiles
)
$ErrorActionPreference = "Stop"

$LegacyDir = "C:\ClaudePortable"
function Stop-Uninstall($msg) { Write-Host "`n[GAGAL] $msg" -ForegroundColor Red; exit 1 }
# rd tidak mengikuti junction, jadi isi folder di luar target tetap aman.
function Remove-Tree($path) {
    $env:CLAUDE_MULTI_TARGET = $path
    & "$env:SystemRoot\System32\cmd.exe" /d /s /c 'rd /s /q "%CLAUDE_MULTI_TARGET%"'
    if (Test-Path -LiteralPath $path) { Stop-Uninstall "Tidak bisa menghapus seluruh isi $path. Tutup Claude lalu coba lagi." }
    Write-Host "Folder dihapus: $path" -ForegroundColor Green
}

Write-Host "=== Hapus Claude Multi-Instance ===" -ForegroundColor Cyan

# Hanya folder yang dibuat install.ps1 (ada penandanya) yang boleh dihapus.
$PortableDir = [IO.Path]::GetFullPath($PortableDir).TrimEnd('\')
if ([IO.Path]::GetDirectoryName($PortableDir) -ne $env:ProgramFiles.TrimEnd('\')) {
    Stop-Uninstall "PortableDir harus berada langsung di dalam $env:ProgramFiles."
}
if ([IO.Path]::GetFileName($PortableDir) -notmatch '^[A-Za-z0-9 _.-]+$') { Stop-Uninstall "Nama folder tidak valid." }
$dirExists = Test-Path -LiteralPath $PortableDir
if ($dirExists) {
    $target = Get-Item -LiteralPath $PortableDir -Force
    if (($target.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
        -not (Test-Path -LiteralPath (Join-Path $PortableDir ".claude-multi"))) {
        Stop-Uninstall "$PortableDir tidak dibuat oleh skrip ini, jadi tidak dihapus."
    }
}

Write-Host "Instance tambahan yang sedang berjalan akan ditutup, lalu salinan Claude dan shortcut-nya dihapus."
if ((Read-Host "Lanjutkan? (y/N)") -ne "y") { Write-Host "Dibatalkan."; exit 0 }

Get-CimInstance Win32_Process -Filter "Name='Claude.exe'" |
    Where-Object { $_.ExecutablePath -and $_.ExecutablePath.StartsWith("$PortableDir\", [StringComparison]::OrdinalIgnoreCase) } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 2

# Hanya "Claude <angka>.lnk" yang mengarah ke folder ini (atau ke lokasi lama).
$shell = New-Object -ComObject WScript.Shell
Get-ChildItem -LiteralPath ([Environment]::GetFolderPath("Desktop")) -Filter "Claude *.lnk" |
    Where-Object { $_.Name -match '^Claude \d+\.lnk$' } |
    ForEach-Object {
        $to = [string]$shell.CreateShortcut($_.FullName).TargetPath
        if ($to.StartsWith("$PortableDir\", [StringComparison]::OrdinalIgnoreCase) -or $to -eq (Join-Path $LegacyDir "Claude.exe")) {
            Remove-Item -LiteralPath $_.FullName -Force
            Write-Host "Shortcut dihapus: $($_.Name)" -ForegroundColor Green
        }
    }

# Data instance: folder Data (mode portabel) dan profil di AppData.
$dataDir = Join-Path $PortableDir "Data"
$dataDirs = @()
if ($dirExists -and (Test-Path -LiteralPath $dataDir)) { $dataDirs += $dataDir }
$dataDirs += @(Get-ChildItem -LiteralPath $env:APPDATA -Directory |
    Where-Object { $_.Name -match '^Claude-Instance\d+$' } | ForEach-Object { $_.FullName })
$deleteData = $false
if ($dataDirs.Count -gt 0 -and -not $KeepProfiles) {
    Write-Host "`nFolder berikut berisi login, sesi Cowork dan Claude Code, serta pengaturan:" -ForegroundColor Yellow
    $dataDirs | ForEach-Object { Write-Host "  $_" }
    $deleteData = (Read-Host "Ketik HAPUS untuk menghapusnya permanen, atau Enter untuk menyimpannya") -ceq "HAPUS"
}
if ($deleteData) { $dataDirs | ForEach-Object { Remove-Tree $_ } }

if ($dirExists) {
    if (Test-Path -LiteralPath $dataDir) {
        # Data disimpan: hapus semua kecuali Data dan penanda.
        Get-ChildItem -LiteralPath $PortableDir -Force |
            Where-Object { @("Data", ".claude-multi") -notcontains $_.Name } |
            Remove-Item -Recurse -Force
        Write-Host "Program dihapus. Data tetap ada di $dataDir" -ForegroundColor Yellow
    } else {
        Remove-Tree $PortableDir
    }
}
if ($dataDirs.Count -gt 0 -and -not $deleteData) { Write-Host "Data instance disimpan." -ForegroundColor Yellow }
if (Test-Path -LiteralPath $LegacyDir) {
    Write-Host "Folder versi lama masih ada: $LegacyDir. Hapus manual jika tidak dipakai." -ForegroundColor Yellow
}

Write-Host "`nSelesai. Claude Desktop biasa tidak disentuh." -ForegroundColor Cyan
exit 0
