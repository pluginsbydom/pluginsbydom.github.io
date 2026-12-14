# Launches each plugin's built standalone app and saves a PNG of its window to media/<id>.png.
# Optional -Video records a few seconds of the window to media/<id>.mp4 with ffmpeg.
# Run from the website folder:  powershell -ExecutionPolicy Bypass -File scripts\capture.ps1 [-Only cratedig] [-Video]
param(
    [string[]]$Only,
    [switch]$Video,
    [int]$VideoSeconds = 8
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$workspace = Split-Path $root -Parent
$media = Join-Path $root 'media'

$apps = @(
    # trim: pixels cut from the top. JUCE draws the standalone title bar (and ToneShelf its muted-input banner) inside the client area.
    # wait: seconds after the window appears, so folder scans finish before the shot.
    @{ id = 'stemforge'; exe = 'stemforge\build-ninja\StemForge_artefacts\Release\Standalone\StemForge.exe'; trim = 28; wait = 3 }
    @{ id = 'tracklens'; exe = 'tracklens\build-ninja\TrackLens_artefacts\Release\Standalone\TrackLens.exe'; trim = 28; wait = 3 }
    @{ id = 'toneshelf'; exe = 'toneshelf\build-ninja\ToneShelf_artefacts\Release\Standalone\ToneShelf.exe'; trim = 58; wait = 3 }
    # Zoetrope is left out. media/zoetrope.png is keys-held.png from zoetrope's ZoetropeSnapshot tool, which renders a richer state.
    @{ id = 'cratedig';  exe = 'cratedig\build-ninja\Cratedig_artefacts\Release\Standalone\Cratedig.exe';    trim = 28; wait = 25 }
)

Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class Win {
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hwnd, IntPtr hdc, uint flags);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hwnd, out RECT rect);
    [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr hwnd, out RECT rect);
    [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr hwnd, ref POINT p);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
}
'@
[Win]::SetProcessDPIAware() | Out-Null

function Save-Window([IntPtr]$hwnd, [string]$path, [int]$trim) {
    $r = New-Object Win+RECT
    [Win]::GetWindowRect($hwnd, [ref]$r) | Out-Null
    $w = $r.Right - $r.Left; $h = $r.Bottom - $r.Top
    $bmp = New-Object System.Drawing.Bitmap $w, $h
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $hdc = $g.GetHdc()
    [Win]::PrintWindow($hwnd, $hdc, 2) | Out-Null   # PW_RENDERFULLCONTENT, needed for Direct2D windows
    $g.ReleaseHdc($hdc); $g.Dispose()

    # Crop the title bar and borders down to the client area.
    $c = New-Object Win+RECT
    [Win]::GetClientRect($hwnd, [ref]$c) | Out-Null
    $p = New-Object Win+POINT
    [Win]::ClientToScreen($hwnd, [ref]$p) | Out-Null
    $crop = New-Object System.Drawing.Rectangle ($p.X - $r.Left), ($p.Y - $r.Top + $trim), $c.Right, ($c.Bottom - $trim)
    $client = $bmp.Clone($crop, $bmp.PixelFormat)
    $client.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $client.Dispose(); $bmp.Dispose()
    return "$($c.Right)x$($c.Bottom - $trim)"
}

foreach ($app in $apps) {
    if ($Only -and $Only -notcontains $app.id) { continue }
    $exe = Join-Path $workspace $app.exe
    if (-not (Test-Path $exe)) { Write-Warning "$($app.id): not built ($exe)"; continue }

    try { $proc = Start-Process $exe -PassThru }
    catch { Write-Warning "$($app.id): could not start ($($_.Exception.Message))"; continue }
    try {
        $deadline = (Get-Date).AddSeconds(20)
        do { Start-Sleep -Milliseconds 300; $proc.Refresh() } until ($proc.MainWindowHandle -ne 0 -or (Get-Date) -gt $deadline)
        if ($proc.MainWindowHandle -eq 0) { Write-Warning "$($app.id): no window"; continue }
        Start-Sleep -Seconds $app.wait
        $hwnd = $proc.MainWindowHandle
        [Win]::SetForegroundWindow($hwnd) | Out-Null

        $png = Join-Path $media "$($app.id).png"
        $size = Save-Window $hwnd $png $app.trim
        Write-Host "$($app.id): $png ($size)"

        if ($Video) {
            $mp4 = Join-Path $media "$($app.id).mp4"
            & ffmpeg -y -loglevel error -f gdigrab -framerate 30 -t $VideoSeconds -i "title=$($proc.MainWindowTitle)" `
                -vf "scale=trunc(iw/2)*2:trunc(ih/2)*2" -c:v libx264 -pix_fmt yuv420p -crf 26 -movflags +faststart $mp4
            Write-Host "$($app.id): $mp4"
        }
    }
    finally {
        if (-not $proc.HasExited) { $proc.CloseMainWindow() | Out-Null; if (-not $proc.WaitForExit(5000)) { $proc.Kill() } }
    }
}
