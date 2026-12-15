@echo off
setlocal EnableExtensions DisableDelayedExpansion

rem Claude Desktop Multi-Instance - Installer
rem Pemakaian: INSTALL.cmd [jumlah instance 1-9, default 2]
rem
rem EXPECTED_HASH = SHA-256 scripts\install.ps1 (akhir baris LF). Perbarui setiap
rem kali install.ps1 diubah. Ini mendeteksi file yang rusak atau berubah sendiri,
rem bukan bukti keaslian: siapa pun yang bisa mengubah repo bisa mengubah keduanya.
set "EXPECTED_HASH=66540D4BB7B576B728026B0AC9289E5EE2D39A3D029561CC53C08E630D3B4205"
set "TARGET_SCRIPT=%~dp0scripts\install.ps1"
set "SCRIPT_PATH=%~f0"

rem Path lengkap, supaya program palsu di folder ini tidak ikut dijalankan.
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
set "PSModulePath=%SystemRoot%\System32\WindowsPowerShell\v1.0\Modules"

rem 1. Jumlah instance hanya boleh satu angka, 1 sampai 9
set "ARG=%~1"
if not defined ARG set "ARG=2"
set "INSTANCES="
for %%N in (1 2 3 4 5 6 7 8 9) do if "%ARG%"=="%%N" set "INSTANCES=%%N"
if not defined INSTANCES (
    echo [ERROR] Jumlah instance harus angka 1 sampai 9.
    pause
    exit /b 1
)

rem 2. Minta hak Administrator bila belum ada
"%SystemRoot%\System32\fltmc.exe" >nul 2>&1
if not errorlevel 1 goto :admin
echo Meminta izin Administrator...
"%PS%" -NoProfile -Command "$q=[char]34; Start-Process -Verb RunAs -FilePath ($env:SystemRoot + '\System32\cmd.exe') -ArgumentList ('/d /s /c ' + $q + $q + $env:SCRIPT_PATH + $q + ' ' + $env:INSTANCES + $q)"
if errorlevel 1 (
    echo [ERROR] Izin Administrator tidak diberikan.
    pause
    exit /b 1
)
exit /b 0

:admin
if not exist "%TARGET_SCRIPT%" (
    echo [ERROR] File tidak ditemukan: "%TARGET_SCRIPT%"
    pause
    exit /b 1
)

rem 3. Verifikasi hash sebelum eksekusi
echo Memverifikasi scripts\install.ps1...
"%PS%" -NoProfile -Command "$a=(Get-FileHash -LiteralPath $env:TARGET_SCRIPT -Algorithm SHA256).Hash; if ($a -ne $env:EXPECTED_HASH) { Write-Host '[DIBLOKIR] Hash SHA-256 tidak cocok. File berubah atau rusak.' -ForegroundColor Red; Write-Host ('Seharusnya: ' + $env:EXPECTED_HASH); Write-Host ('Ditemukan : ' + $a); exit 1 }"
if errorlevel 1 (
    echo Instalasi dibatalkan. Unduh ulang repo ini lalu coba lagi.
    pause
    exit /b 1
)

rem 4. Jalankan installer
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%TARGET_SCRIPT%" -Instances %INSTANCES%
set "RC=%errorlevel%"
pause
exit /b %RC%
