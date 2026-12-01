# Builds assets\brady-bunch.ico, the exe and window icon, from logo.svg (48px and up)
# and logo-small.svg (32px and down). Renders each size with headless Edge, then packs
# the PNGs into one .ico. Run it after `node assets/gen-logo.js assets`:
#   pwsh assets/gen-ico.ps1
param([string]$Edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe")
$ErrorActionPreference = 'Stop'
$assets = $PSScriptRoot
$tmp = Join-Path ([IO.Path]::GetTempPath()) "brady-ico-$PID"
New-Item -ItemType Directory $tmp -Force | Out-Null

$sizes = 16, 20, 24, 32, 40, 48, 64, 96, 128, 256
$images = foreach ($size in $sizes) {
    $svg = if ($size -le 32) { 'logo-small.svg' } else { 'logo.svg' }
    # An HTML page sized to the icon, so the SVG is scaled by the browser, not cropped.
    $html = Join-Path $tmp "$size.html"
    $uri = ([Uri](Join-Path $assets $svg)).AbsoluteUri
    Set-Content $html "<html><body style='margin:0;background:transparent'><img src='$uri' width='$size' height='$size' style='display:block'></body></html>"
    $png = Join-Path $tmp "$size.png"
    & $Edge --headless --disable-gpu --hide-scrollbars --force-device-scale-factor=1 `
        --default-background-color=00000000 --window-size="$size,$size" `
        --screenshot="$png" ([Uri]$html).AbsoluteUri 2>$null | Out-Null
    for ($i = 0; -not (Test-Path $png) -and $i -lt 50; $i++) { Start-Sleep -Milliseconds 100 }
    if (-not (Test-Path $png)) { throw "Edge didn't render $size px" }
    [pscustomobject]@{ Size = $size; Bytes = [IO.File]::ReadAllBytes($png) }
}

# ICO: header, one directory entry per image, then the PNG data.
$out = New-Object IO.MemoryStream
$w = New-Object IO.BinaryWriter $out
$w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]$images.Count)
$offset = 6 + 16 * $images.Count
foreach ($img in $images) {
    $dim = if ($img.Size -ge 256) { 0 } else { $img.Size }
    $w.Write([byte]$dim); $w.Write([byte]$dim); $w.Write([byte]0); $w.Write([byte]0)
    $w.Write([uint16]1); $w.Write([uint16]32)
    $w.Write([uint32]$img.Bytes.Length); $w.Write([uint32]$offset)
    $offset += $img.Bytes.Length
}
foreach ($img in $images) { $w.Write($img.Bytes) }
[IO.File]::WriteAllBytes((Join-Path $assets 'brady-bunch.ico'), $out.ToArray())
Remove-Item $tmp -Recurse -Force
"wrote $(Join-Path $assets 'brady-bunch.ico') ($($sizes -join ', ') px)"
