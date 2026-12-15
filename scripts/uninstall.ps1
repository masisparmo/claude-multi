#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Menghapus salinan Claude, shortcut-nya, dan (jika disetujui) profil instance.
    Claude Desktop biasa tidak disentuh.

.PARAMETER KeepProfiles
    Simpan semua profil instance tanpa bertanya.
#>
[CmdletBinding()]
param(
    [string]$PortableDir = (Join-Path $env:ProgramFiles "ClaudePortable"),
    [switch]$KeepProfiles
)
$ErrorActionPreference = "Stop"

$LegacyDir = "C:\ClaudePortable"
function Stop-Uninstall($msg) { Write-Host "`n[GAGAL] $msg" -ForegroundColor Red; exit 1 }

Write-Host "=== Hapus Claude Multi-Instance ===" -ForegroundColor Cyan

# Hanya folder yang dibuat install.ps1 (ada penandanya) yang boleh dihapus.
$PortableDir = [IO.Path]::GetFullPath($PortableDir).TrimEnd('\')
if ([IO.Path]::GetDirectoryName($PortableDir) -ne $env:ProgramFiles.TrimEnd('\')) {
    Stop-Uninstall "PortableDir harus berada langsung di dalam $env:ProgramFiles."
}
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

# Hanya "Claude <angka>.lnk" yang mengarah ke salinan ini (atau ke lokasi lama).
$shell = New-Object -ComObject WScript.Shell
$ours = @((Join-Path $PortableDir "Claude.exe"), (Join-Path $LegacyDir "Claude.exe"))
Get-ChildItem -LiteralPath ([Environment]::GetFolderPath("Desktop")) -Filter "Claude *.lnk" |
    Where-Object { $_.Name -match '^Claude \d+\.lnk$' -and $ours -contains $shell.CreateShortcut($_.FullName).TargetPath } |
    ForEach-Object {
        Remove-Item -LiteralPath $_.FullName -Force
        Write-Host "Shortcut dihapus: $($_.Name)" -ForegroundColor Green
    }

if ($dirExists) {
    Remove-Item -LiteralPath $PortableDir -Recurse -Force
    Write-Host "Folder dihapus: $PortableDir" -ForegroundColor Green
}
if (Test-Path -LiteralPath $LegacyDir) {
    Write-Host "Folder versi lama masih ada: $LegacyDir. Hapus manual jika tidak dipakai." -ForegroundColor Yellow
}

$profiles = @(Get-ChildItem -LiteralPath $env:APPDATA -Directory | Where-Object { $_.Name -match '^Claude-Instance\d+$' })
if ($profiles.Count -gt 0) {
    $answer = ""
    if (-not $KeepProfiles) {
        Write-Host "`nProfil berikut berisi login dan pengaturan instance:" -ForegroundColor Yellow
        $profiles | ForEach-Object { Write-Host "  $($_.FullName)" }
        $answer = Read-Host "Ketik HAPUS untuk menghapusnya permanen, atau Enter untuk menyimpannya"
    }
    if ($answer -ceq "HAPUS") {
        $profiles | ForEach-Object {
            Remove-Item -LiteralPath $_.FullName -Recurse -Force
            Write-Host "Profil dihapus: $($_.Name)" -ForegroundColor Green
        }
    } else {
        Write-Host "Profil instance disimpan." -ForegroundColor Yellow
    }
}

Write-Host "`nSelesai. Claude Desktop biasa tidak disentuh." -ForegroundColor Cyan
exit 0
