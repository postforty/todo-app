<#
.SYNOPSIS
  Zero-dependency Windows PowerShell icon helper for Tauri v2 Windows apps:
  - Extracts high-res PNG from .ico (-ExtractPngOut)
  - Strips solid outer background & trims margins into a full-bleed transparent square PNG (-MakeTransparentFullBleed)
  - Generates 24-bit RGB BMP branding images for NSIS and WiX (-GenerateInstallerBmps)
#>
param(
  [Parameter(Mandatory = $true)]
  [string]$SourceIcon,

  [string]$OutDir = "src-tauri/icons",

  [string]$ExtractPngOut = "",

  [switch]$MakeTransparentFullBleed,

  [string]$OutputPng = "",

  [int]$TargetSize = 1024,

  [switch]$StripAnyBorderColor,

  [switch]$GenerateInstallerBmps
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$csharpHelper = @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class TauriIconHelper {
  public static Bitmap MakeTransparentFullBleed(Bitmap src, int targetSize, bool stripAnyBorderColor) {
    int w = src.Width;
    int h = src.Height;
    Bitmap argb = new Bitmap(w, h, PixelFormat.Format32bppArgb);
    using (Graphics g = Graphics.FromImage(argb)) {
      g.DrawImage(src, 0, 0, w, h);
    }

    Rectangle rect = new Rectangle(0, 0, w, h);
    BitmapData data = argb.LockBits(rect, ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
    int stride = Math.Abs(data.Stride);
    byte[] pixels = new byte[stride * h];
    Marshal.Copy(data.Scan0, pixels, 0, pixels.Length);

    Func<int, int, int> idx = (x, y) => y * stride + x * 4;
    int[] cCoords = new int[] { idx(0, 0), idx(w - 1, 0), idx(0, h - 1), idx(w - 1, h - 1) };

    bool allCornersOpaque = true;
    foreach (int ci in cCoords) {
      if (pixels[ci + 3] < 200) { allCornersOpaque = false; break; }
    }

    if (allCornersOpaque) {
      byte b0 = pixels[cCoords[0]], g0 = pixels[cCoords[0] + 1], r0 = pixels[cCoords[0] + 2];
      bool cornersSimilar = true;
      foreach (int ci in cCoords) {
        if (Math.Abs(pixels[ci] - b0) > 30 || Math.Abs(pixels[ci + 1] - g0) > 30 || Math.Abs(pixels[ci + 2] - r0) > 30) {
          cornersSimilar = false;
          break;
        }
      }

      int maxC = Math.Max(r0, Math.Max(g0, b0));
      int minC = Math.Min(r0, Math.Min(g0, b0));
      bool isLightNeutral = (minC >= 220 && (maxC - minC) <= 25);

      if (cornersSimilar && (isLightNeutral || stripAnyBorderColor)) {
        bool[] visited = new bool[w * h];
        Queue<int> queue = new Queue<int>();

        Action<int, int> tryEnqueue = (x, y) => {
          if (x < 0 || x >= w || y < 0 || y >= h) return;
          int p = y * w + x;
          if (visited[p]) return;
          int pi = idx(x, y);
          int diff = Math.Max(Math.Abs(pixels[pi] - b0), Math.Max(Math.Abs(pixels[pi + 1] - g0), Math.Abs(pixels[pi + 2] - r0)));
          if (diff <= 32) {
            visited[p] = true;
            queue.Enqueue(p);
          }
        };

        for (int x = 0; x < w; x++) { tryEnqueue(x, 0); tryEnqueue(x, h - 1); }
        for (int y = 0; y < h; y++) { tryEnqueue(0, y); tryEnqueue(w - 1, y); }

        while (queue.Count > 0) {
          int cur = queue.Dequeue();
          int cx = cur % w;
          int cy = cur / w;
          pixels[idx(cx, cy) + 3] = 0;
          tryEnqueue(cx + 1, cy);
          tryEnqueue(cx - 1, cy);
          tryEnqueue(cx, cy + 1);
          tryEnqueue(cx, cy - 1);
        }
      }
    }

    int minX = w, minY = h, maxX = -1, maxY = -1;
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        if (pixels[idx(x, y) + 3] > 16) {
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
        }
      }
    }

    Marshal.Copy(pixels, 0, data.Scan0, pixels.Length);
    argb.UnlockBits(data);

    if (maxX < minX || maxY < minY) {
      minX = 0; minY = 0; maxX = w - 1; maxY = h - 1;
    }

    int cropW = maxX - minX + 1;
    int cropH = maxY - minY + 1;
    double scale = (double)targetSize / Math.Max(cropW, cropH);
    int drawW = Math.Max(1, (int)Math.Round(cropW * scale));
    int drawH = Math.Max(1, (int)Math.Round(cropH * scale));
    int destX = (targetSize - drawW) / 2;
    int destY = (targetSize - drawH) / 2;

    Bitmap output = new Bitmap(targetSize, targetSize, PixelFormat.Format32bppArgb);
    using (Graphics g = Graphics.FromImage(output)) {
      g.Clear(Color.Transparent);
      g.InterpolationMode = InterpolationMode.HighQualityBicubic;
      g.SmoothingMode = SmoothingMode.HighQuality;
      g.PixelOffsetMode = PixelOffsetMode.HighQuality;
      g.DrawImage(argb, new Rectangle(destX, destY, drawW, drawH), new Rectangle(minX, minY, cropW, cropH), GraphicsUnit.Pixel);
    }
    argb.Dispose();
    return output;
  }
}
"@

if (-not ("TauriIconHelper" -as [type])) {
  Add-Type -TypeDefinition $csharpHelper -ReferencedAssemblies System.Drawing
}

function Get-BestPngFromIco {
  param([string]$IcoPath, [string]$DestPngPath)

  $bytes = [System.IO.File]::ReadAllBytes((Resolve-Path $IcoPath))
  if ($bytes.Length -lt 6 -or [BitConverter]::ToUInt16($bytes, 2) -ne 1) {
    throw "Invalid ICO file: $IcoPath"
  }

  $count = [BitConverter]::ToUInt16($bytes, 4)
  $bestIndex = -1
  $bestDim = -1
  $bestSize = 0
  $bestOffset = 0

  for ($i = 0; $i -lt $count; $i++) {
    $off = 6 + $i * 16
    $w = [int]$bytes[$off]; if ($w -eq 0) { $w = 256 }
    $h = [int]$bytes[$off + 1]; if ($h -eq 0) { $h = 256 }
    $dim = [Math]::Max($w, $h)
    $size = [BitConverter]::ToUInt32($bytes, $off + 8)
    $dataOffset = [BitConverter]::ToUInt32($bytes, $off + 12)
    if ($dim -gt $bestDim -or ($dim -eq $bestDim -and $size -gt $bestSize)) {
      $bestIndex = $i
      $bestDim = $dim
      $bestSize = $size
      $bestOffset = $dataOffset
    }
  }

  if ($bestIndex -lt 0) {
    throw "No icon entries found in: $IcoPath"
  }

  $slice = New-Object byte[] $bestSize
  [Array]::Copy($bytes, $bestOffset, $slice, 0, $bestSize)

  if ($slice.Length -ge 8 -and $slice[0] -eq 0x89 -and $slice[1] -eq 0x50 -and $slice[2] -eq 0x4E -and $slice[3] -eq 0x47) {
    [System.IO.File]::WriteAllBytes($DestPngPath, $slice)
    return
  }

  $icon = New-Object System.Drawing.Icon((Resolve-Path $IcoPath), $bestDim, $bestDim)
  try {
    $bmp = $icon.ToBitmap()
    try {
      $bmp.Save($DestPngPath, [System.Drawing.Imaging.ImageFormat]::Png)
    } finally {
      $bmp.Dispose()
    }
  } finally {
    $icon.Dispose()
  }
}

function Load-SourceBitmap {
  param([string]$Path)

  $resolved = (Resolve-Path $Path).Path
  $ext = [System.IO.Path]::GetExtension($resolved).ToLowerInvariant()
  if ($ext -eq ".ico") {
    $tempPng = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), "tauri_ico_$([Guid]::NewGuid().ToString('N')).png")
    try {
      Get-BestPngFromIco -IcoPath $resolved -DestPngPath $tempPng
      $bytes = [System.IO.File]::ReadAllBytes($tempPng)
      $ms = New-Object System.IO.MemoryStream(, $bytes)
      return [System.Drawing.Bitmap]::new($ms)
    } finally {
      if (Test-Path $tempPng) { Remove-Item $tempPng -Force -ErrorAction SilentlyContinue }
    }
  }

  $bytes = [System.IO.File]::ReadAllBytes($resolved)
  $ms = New-Object System.IO.MemoryStream(, $bytes)
  return [System.Drawing.Bitmap]::new($ms)
}

function Get-PanelColors {
  param([System.Drawing.Bitmap]$Src)

  $topDefault = [System.Drawing.Color]::FromArgb(25, 38, 60)
  $botDefault = [System.Drawing.Color]::FromArgb(14, 22, 36)

  $topSample = $Src.GetPixel([int]($Src.Width / 2), [Math]::Max(2, [int]($Src.Height / 20)))
  $botSample = $Src.GetPixel([int]($Src.Width / 2), [Math]::Min($Src.Height - 3, $Src.Height - [int]($Src.Height / 20)))
  if ($topSample.A -ge 220 -and $botSample.A -ge 220) {
    $botColor = [System.Drawing.Color]::FromArgb(
      [int]($botSample.R * 0.7),
      [int]($botSample.G * 0.7),
      [int]($botSample.B * 0.7)
    )
    return @($topSample, $botColor)
  }
  return @($topDefault, $botDefault)
}

function New-24BitBitmap {
  param([int]$Width, [int]$Height)
  return New-Object System.Drawing.Bitmap($Width, $Height, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
}

function Draw-HighQualityIcon {
  param(
    [System.Drawing.Graphics]$Graphics,
    [System.Drawing.Bitmap]$IconBmp,
    [int]$X,
    [int]$Y,
    [int]$Size
  )
  $Graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $Graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $Graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $Graphics.DrawImage($IconBmp, $X, $Y, $Size, $Size)
}

function Save-SidebarPanel {
  param(
    [string]$DestPath,
    [int]$TotalWidth,
    [int]$PanelWidth,
    [int]$Height,
    [System.Drawing.Bitmap]$IconBmp,
    [System.Drawing.Color]$TopColor,
    [System.Drawing.Color]$BotColor
  )
  $bmp = New-24BitBitmap -Width $TotalWidth -Height $Height
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  try {
    $g.Clear([System.Drawing.Color]::White)
    $panelRect = New-Object System.Drawing.Rectangle(0, 0, $PanelWidth, $Height)
    $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
      $panelRect,
      $TopColor,
      $BotColor,
      [System.Drawing.Drawing2D.LinearGradientMode]::Vertical
    )
    try {
      $g.FillRectangle($brush, $panelRect)
    } finally {
      $brush.Dispose()
    }
    $iconSize = 108
    Draw-HighQualityIcon -Graphics $g -IconBmp $IconBmp -X ([int](($PanelWidth - $iconSize) / 2)) -Y 48 -Size $iconSize
    $accentBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(214, 158, 68))
    try {
      $g.FillRectangle($accentBrush, 32, 182, 100, 2)
    } finally {
      $accentBrush.Dispose()
    }
    $bmp.Save($DestPath, [System.Drawing.Imaging.ImageFormat]::Bmp)
  } finally {
    $g.Dispose()
    $bmp.Dispose()
  }
}

if ($ExtractPngOut -ne "") {
  $extractParent = Split-Path -Parent $ExtractPngOut
  if ($extractParent -and -not (Test-Path $extractParent)) {
    New-Item -ItemType Directory -Force -Path $extractParent | Out-Null
  }
  $ext = [System.IO.Path]::GetExtension($SourceIcon).ToLowerInvariant()
  if ($ext -eq ".ico") {
    Get-BestPngFromIco -IcoPath $SourceIcon -DestPngPath $ExtractPngOut
  } else {
    $srcTmp = Load-SourceBitmap -Path $SourceIcon
    try {
      $srcTmp.Save($ExtractPngOut, [System.Drawing.Imaging.ImageFormat]::Png)
    } finally {
      $srcTmp.Dispose()
    }
  }
  Write-Host "Extracted PNG: $ExtractPngOut"
}

if ($MakeTransparentFullBleed) {
  $destPng = if ($OutputPng -ne "") { $OutputPng } else { $SourceIcon }
  $destParent = Split-Path -Parent $destPng
  if ($destParent -and -not (Test-Path $destParent)) {
    New-Item -ItemType Directory -Force -Path $destParent | Out-Null
  }
  $srcTmp = Load-SourceBitmap -Path $SourceIcon
  try {
    $processed = [TauriIconHelper]::MakeTransparentFullBleed($srcTmp, $TargetSize, [bool]$StripAnyBorderColor)
    try {
      $processed.Save($destPng, [System.Drawing.Imaging.ImageFormat]::Png)
    } finally {
      $processed.Dispose()
    }
  } finally {
    $srcTmp.Dispose()
  }
  Write-Host "Processed transparent full-bleed PNG ($($TargetSize)x$($TargetSize)): $destPng"
}

if ($GenerateInstallerBmps) {
  if (-not (Test-Path $OutDir)) {
    New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
  }
  $resolvedOutDir = (Resolve-Path $OutDir).Path

  $srcBmp = Load-SourceBitmap -Path $SourceIcon
  try {
    $colors = Get-PanelColors -Src $srcBmp
    $topColor = $colors[0]
    $botColor = $colors[1]

    foreach ($headerName in @("nsis-header.bmp", "nsis-uninstaller-header.bmp")) {
      $hBmp = New-24BitBitmap -Width 150 -Height 57
      $hg = [System.Drawing.Graphics]::FromImage($hBmp)
      try {
        $hg.Clear([System.Drawing.Color]::White)
        Draw-HighQualityIcon -Graphics $hg -IconBmp $srcBmp -X ([int]((150 - 43) / 2)) -Y ([int]((57 - 43) / 2)) -Size 43
        $hBmp.Save((Join-Path $resolvedOutDir $headerName), [System.Drawing.Imaging.ImageFormat]::Bmp)
      } finally {
        $hg.Dispose()
        $hBmp.Dispose()
      }
    }

    Save-SidebarPanel -DestPath (Join-Path $resolvedOutDir "nsis-sidebar.bmp") `
      -TotalWidth 164 -PanelWidth 164 -Height 314 -IconBmp $srcBmp -TopColor $topColor -BotColor $botColor

    $wBanner = New-24BitBitmap -Width 493 -Height 58
    $wg = [System.Drawing.Graphics]::FromImage($wBanner)
    try {
      $wg.Clear([System.Drawing.Color]::White)
      Draw-HighQualityIcon -Graphics $wg -IconBmp $srcBmp -X (493 - 44 - 12) -Y ([int]((58 - 44) / 2)) -Size 44
      $borderPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(226, 232, 240))
      try {
        $wg.DrawLine($borderPen, 0, 57, 492, 57)
      } finally {
        $borderPen.Dispose()
      }
      $wBanner.Save((Join-Path $resolvedOutDir "wix-banner.bmp"), [System.Drawing.Imaging.ImageFormat]::Bmp)
    } finally {
      $wg.Dispose()
      $wBanner.Dispose()
    }

    Save-SidebarPanel -DestPath (Join-Path $resolvedOutDir "wix-dialog.bmp") `
      -TotalWidth 493 -PanelWidth 164 -Height 312 -IconBmp $srcBmp -TopColor $topColor -BotColor $botColor

    Write-Host "Generated 5 24-bit RGB BMPs in $resolvedOutDir"
  } finally {
    $srcBmp.Dispose()
  }
}
