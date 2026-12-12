# Tcha - Random Screenshots
# Requires Windows PowerShell 5.1 or PowerShell 7 on Windows.
# Captures only the active target game's client area, not the desktop.
param(
    [string]$WindowTitle = "Hydnum",
    [ValidateRange(1,1000)][int]$Count = 10,
    [ValidateRange(1,86400)][int]$MinSeconds = 10,
    [ValidateRange(1,86400)][int]$MaxSeconds = 40,
    [string]$OutputFolder = (Join-Path $PSScriptRoot "screenshots"),
    [switch]$NoGallery
)

if ($MinSeconds -gt $MaxSeconds) {
    throw "MinSeconds must be less than or equal to MaxSeconds."
}

if (-not ('Tcha.Native' -as [type])) {
    Add-Type -ReferencedAssemblies @("System.Drawing", "System.Windows.Forms") -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;

namespace Tcha {
    public static class Native {
        [StructLayout(LayoutKind.Sequential)]
        public struct RECT { public int Left, Top, Right, Bottom; }

        [DllImport("user32.dll")]
        public static extern IntPtr GetForegroundWindow();

        [DllImport("user32.dll", SetLastError = true)]
        public static extern bool GetClientRect(IntPtr hwnd, out RECT rect);

        [DllImport("user32.dll", SetLastError = true)]
        public static extern bool ClientToScreen(IntPtr hwnd, ref POINT point);

        [StructLayout(LayoutKind.Sequential)]
        public struct POINT { public int X, Y; }

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        public static extern int GetWindowText(IntPtr hwnd, StringBuilder text, int maxCount);

        public static string ForegroundWindowTitle(IntPtr hwnd) {
            StringBuilder text = new StringBuilder(1024);
            GetWindowText(hwnd, text, text.Capacity);
            return text.ToString();
        }
    }
}
'@
}
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms

$folder = Join-Path $OutputFolder ("session-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
New-Item -ItemType Directory -Path $folder -Force | Out-Null
$random = [Random]::new()
$captured = 0
$remainingActiveSeconds = $random.Next($MinSeconds, $MaxSeconds + 1)
$lastTick = [Diagnostics.Stopwatch]::StartNew()

Write-Host "Tcha: Looking for a foreground window containing '$WindowTitle'." -ForegroundColor Cyan
Write-Host "Capture count: $Count | Random active time: $MinSeconds-$MaxSeconds seconds" 
Write-Host "Output: $folder"
Write-Host "Focus the game. Minimize this PowerShell window. Press Ctrl+C here to stop."

try {
    while ($captured -lt $Count) {
        Start-Sleep -Milliseconds 200
        $delta = $lastTick.Elapsed.TotalSeconds
        $lastTick.Restart()

        $hwnd = [Tcha.Native]::GetForegroundWindow()
        if ($hwnd -eq [IntPtr]::Zero) { continue }
        $title = [Tcha.Native]::ForegroundWindowTitle($hwnd)
        if ($title.IndexOf($WindowTitle, [StringComparison]::OrdinalIgnoreCase) -lt 0) { continue }

        # Countdown is active only when the target window has focus.
        $remainingActiveSeconds -= $delta
        if ($remainingActiveSeconds -gt 0) { continue }

        $rect = [Tcha.Native+RECT]::new()
        $origin = [Tcha.Native+POINT]::new()
        if (-not [Tcha.Native]::GetClientRect($hwnd, [ref]$rect)) { continue }
        if (-not [Tcha.Native]::ClientToScreen($hwnd, [ref]$origin)) { continue }
        $width = $rect.Right - $rect.Left
        $height = $rect.Bottom - $rect.Top
        if ($width -lt 32 -or $height -lt 32) { continue }

        $bitmap = [Drawing.Bitmap]::new($width, $height)
        $graphics = [Drawing.Graphics]::FromImage($bitmap)
        try {
            $graphics.CopyFromScreen($origin.X, $origin.Y, 0, 0,
                ([Drawing.Size]::new($width, $height)), [Drawing.CopyPixelOperation]::SourceCopy)
            $path = Join-Path $folder ("tcha-{0:D2}.png" -f ($captured + 1))
            $bitmap.Save($path, [Drawing.Imaging.ImageFormat]::Png)
            $captured++
            Write-Host ("Captured {0}/{1}: {2}" -f $captured, $Count, $path) -ForegroundColor Green
            $remainingActiveSeconds = $random.Next($MinSeconds, $MaxSeconds + 1)
        }
        catch {
            Write-Warning "Screenshot failed: $($_.Exception.Message)"
            $remainingActiveSeconds = 2
        }
        finally {
            $graphics.Dispose()
            $bitmap.Dispose()
        }
    }
}
finally {
    Write-Host "Tcha finished. Screenshots in: $folder"
}

# Local HTML contact sheet with real captured files (no uploads).
if ($captured -gt 0 -and -not $NoGallery) {
    $htmlPath = Join-Path $folder "gallery.html"
    $tiles = foreach ($i in 1..$captured) {
        $name = "tcha-{0:D2}.png" -f $i
        "<figure><a href='$name' target='_blank'><img src='$name' alt='Screenshot $i'></a><figcaption>Capture $i</figcaption></figure>"
    }
    $html = @"
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Tcha / Random Screenshot Test</title>
<style>
*{box-sizing:border-box}body{background:#111916;color:#e4ebdf;font:16px system-ui;margin:0;padding:28px}
h1{margin:0 0 8px}p{color:#aab9ad;margin:0 0 24px}
main{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,360px),1fr));gap:20px}
figure{margin:0;background:#1c2720;border:1px solid #344539;border-radius:8px;overflow:hidden}
img{display:block;width:100%;height:auto;image-rendering:auto}figcaption{padding:12px 16px}
</style></head><body><h1>Tcha</h1><p>Unedited, randomly captured frames. Click any image for its full-resolution PNG.</p>
<main>$($tiles -join "`n")</main></body></html>
"@
    [IO.File]::WriteAllText($htmlPath, $html, [Text.UTF8Encoding]::new($false))
    Start-Process $htmlPath
}
