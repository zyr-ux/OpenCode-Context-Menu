# OpenCode Context Menu

A streamlined PowerShell installer to add "Open with OpenCode" to your Windows context menu (Right-click menu). It automatically integrates with Windows Terminal and supports dynamic theme detection for icons.

## Features

- **Windows Terminal Integration**: Opens the directory directly in Windows Terminal using the `opencode` command.
- **Theme-Aware Icons**: Automatically detects if Windows is in Dark or Light mode and applies the matching icon (`icon-dark.ico` or `icon-light.ico`).
- **Background Support**: Works when right-clicking on folders, inside folders (background), and on the desktop background.

## Installation

1. Clone or download this repository.
2. Open a terminal in the project folder.
3. Run the installer script:
   ```powershell
   .\opencode-menu.ps1
   ```
4. Select **1** to Install or **2** to Uninstall.

> [!NOTE]
> The icon is chosen based on your current Windows theme at the time of installation. The installer automatically triggers a shell refresh (`SHChangeNotify`) so your new icons should appear immediately without requiring a restart or logoff.

## Customizing Icons

If you want to create your own icons from SVG files, we recommend using ImageMagick with the following command to ensure proper transparency and scaling:

```bash
magick icon.svg -background none -alpha on -resize 205x205 -gravity center -extent 256x256 -filter point -resize 16x16 -alpha on icon.ico
```

## Dependencies

- **Windows Terminal**: Must be installed (`wt.exe` in PATH).
- **OpenCode**: The `opencode` command must be available in your System Environment Variables.
## Troubleshooting

### Icons Not Appearing
Windows heavily caches context menu icons. If the icon doesn't appear immediately after installation:
1. Run the installer again: `.\opencode-menu.ps1`.
2. Select **3. Rebuild Icon Cache**.
   - *Note: This will temporarily restart File Explorer to clear the cache databases.*

Alternatively, you can manually rebuild the cache by deleting `%LocalAppData%\IconCache.db` and the contents of `%LocalAppData%\Microsoft\Windows\Explorer`, then restarting `explorer.exe`.
