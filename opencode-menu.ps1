# OpenCode Context Menu Installer

# ---------- CONFIG ----------
$RegPaths = @(
    "HKCU:\Software\Classes\Directory\shell\OpenCode",
    "HKCU:\Software\Classes\Directory\Background\shell\OpenCode",
    "HKCU:\Software\Classes\DesktopBackground\shell\OpenCode"
)

$MenuText = "Open with OpenCode"

# ---------- HELPERS ----------

function Refresh-Shell {
    Write-Host "Refreshing icon cache..." -ForegroundColor Cyan
    $code = @'
        using System;
        using System.Runtime.InteropServices;

        namespace Win32 {
            public class Shell32 {
                [DllImport("shell32.dll", CharSet = CharSet.Auto, SetLastError = true)]
                public static extern void SHChangeNotify(uint wEventId, uint uFlags, IntPtr dwItem1, IntPtr dwItem2);
            }
        }
'@
    Add-Type -TypeDefinition $code -ErrorAction SilentlyContinue
    [Win32.Shell32]::SHChangeNotify(0x08000000, 0x0000, [IntPtr]::Zero, [IntPtr]::Zero) # SHCNE_ASSOCCHANGED
}

function Rebuild-IconCache {
    Write-Host "Rebuilding icon cache (Deep Refresh)..." -ForegroundColor Yellow
    Write-Host "Warning: This will restart File Explorer." -ForegroundColor DarkYellow
    
    Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 1
    
    $cachePath = "$env:LocalAppData\IconCache.db"
    $explorerCachePath = "$env:LocalAppData\Microsoft\Windows\Explorer"
    
    if (Test-Path $cachePath) { Remove-Item $cachePath -Force }
    Get-ChildItem -Path $explorerCachePath -Filter "iconcache*" | Remove-Item -Force -ErrorAction SilentlyContinue
    
    Start-Process explorer.exe
    Write-Host "Explorer restarted and cache cleared." -ForegroundColor Green
}

function OpenCode-Exists {
    return [bool](Get-Command opencode -ErrorAction SilentlyContinue)
}

function WT-Exists {
    return [bool](Get-Command wt -ErrorAction SilentlyContinue)
}

function Is-Installed {
    foreach ($path in $RegPaths) {
        if (Test-Path $path) { return $true }
    }
    return $false
}

function Get-IsLightTheme {
    $path = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
    if (Test-Path $path) {
        $val = Get-ItemProperty -Path $path -Name "AppsUseLightTheme" -ErrorAction SilentlyContinue
        if ($val -and $val.AppsUseLightTheme -eq 1) {
            return $true
        }
    }
    return $false
}

function Prepare-Icon {
    $darkIco = Join-Path $PSScriptRoot "icon-dark.ico"
    $lightIco = Join-Path $PSScriptRoot "icon-light.ico"
    $iconTxt = Join-Path $PSScriptRoot "icon.txt"
    $genIco = Join-Path $PSScriptRoot "opencode.ico"

    $isLight = Get-IsLightTheme

    if ($isLight -and (Test-Path $lightIco)) {
        return $lightIco
    } elseif (!$isLight -and (Test-Path $darkIco)) {
        return $darkIco
    } elseif (Test-Path $iconTxt) {
        try {
            $base64 = Get-Content $iconTxt -Raw
            $bytes = [System.Convert]::FromBase64String($base64.Trim())
            [System.IO.File]::WriteAllBytes($genIco, $bytes)
            return $genIco
        } catch {
            Write-Host "Warning: Failed to decode icon.txt" -ForegroundColor Yellow
        }
    }
    
    # Fallback to whatever exists if theme match failed
    if (Test-Path $darkIco) { return $darkIco }
    if (Test-Path $lightIco) { return $lightIco }
    
    return $null
}

# ---------- INSTALL ----------
function Install-ContextMenu {

    if (!(WT-Exists)) {
        Write-Host "ERROR: Windows Terminal (wt.exe) not found." -ForegroundColor Red
        Write-Host "Please install it from the Microsoft Store or via 'winget install Microsoft.WindowsTerminal'"
        return
    }

    if (!(OpenCode-Exists)) {
        Write-Host "ERROR: 'opencode' command not found in PATH." -ForegroundColor Red
        Write-Host "Make sure OpenCode is installed and its folder is in your System Environment Variables."
        return
    }

    if (Is-Installed) {
        $ans = Read-Host "Already installed. Reinstall? (y/N)"
        if ($ans.ToLower() -ne "y") { return }
    }

    $iconPath = Prepare-Icon

    foreach ($path in $RegPaths) {
        # Create key
        New-Item -Path $path -Force | Out-Null
        
        # Set Default value (The Menu Text)
        Set-Item -Path $path -Value $MenuText -Force | Out-Null

        # Set Icon if available
        if ($iconPath) {
            New-ItemProperty -Path $path -Name "Icon" -Value $iconPath -PropertyType String -Force | Out-Null
        }

        # Create command subkey
        $cmdKey = Join-Path $path "command"
        New-Item -Path $cmdKey -Force | Out-Null

        if ($path -like "*Directory\shell*") {
            $cmd = 'wt.exe -d "%1" opencode'
        } else {
            $cmd = 'wt.exe -d "%V" opencode'
        }

        # Set Default value for command
        Set-Item -Path $cmdKey -Value $cmd -Force | Out-Null
    }

    Refresh-Shell
    Write-Host "Installed successfully." -ForegroundColor Green
}

# ---------- UNINSTALL ----------
function Uninstall-ContextMenu {

    if (!(Is-Installed)) {
        Write-Host "Not installed." -ForegroundColor Yellow
        return
    }

    foreach ($path in $RegPaths) {
        if (Test-Path $path) {
            Remove-Item $path -Recurse -Force
        }
    }

    $genIco = Join-Path $PSScriptRoot "opencode.ico"
    if (Test-Path $genIco) {
        Remove-Item $genIco -Force
    }

    Refresh-Shell
    Write-Host "Uninstalled successfully." -ForegroundColor Green
}

# ---------- MENU ----------
Clear-Host
Write-Host "========================================"
Write-Host "   OpenCode Context Menu Setup"
Write-Host "========================================"
Write-Host ""
Write-Host "Status: " -NoNewline
if (Is-Installed) {
    Write-Host "Installed" -ForegroundColor Green
} else {
    Write-Host "Not Installed" -ForegroundColor Red
}

Write-Host ""
Write-Host "1. Install Context Menu"
Write-Host "2. Uninstall Context Menu"
Write-Host "3. Rebuild Icon Cache"
Write-Host "4. Exit"
Write-Host ""

$choice = Read-Host "Select option (1-4)"

switch ($choice) {
    "1" { Install-ContextMenu }
    "2" { Uninstall-ContextMenu }
    "3" { Rebuild-IconCache }
    "4" { exit }
    default {
        Write-Host "Invalid option." -ForegroundColor Red
    }
}