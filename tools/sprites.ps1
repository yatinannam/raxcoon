<#
.SYNOPSIS
    Turns the drawings in the sprites folder into something the assembler reads.
.DESCRIPTION
    Each drawing is a text file with one letter per pixel, 32 across and 32
    down. sprites\palette.txt says which colour each letter is.
    build.ps1 runs this for you.

    The drawings in sprites\icon are 16, 24 and 32 letters wide. They become the
    icon of the program.
.PARAMETER Out
    Where to write the assembler file.
.PARAMETER Icon
    Where to write the icon.
.PARAMETER Picture
    Write an enlarged picture of one drawing here instead, as a .png, to see
    what you are doing.
.PARAMETER Name
    Which drawing to enlarge.
.EXAMPLE
    .\tools\sprites.ps1 -Picture $env:TEMP\raccoon.png
#>
param(
    [Parameter(Mandatory, ParameterSetName = 'Assembler')][string]$Out,
    [Parameter(Mandatory, ParameterSetName = 'Assembler')][string]$Icon,
    [Parameter(Mandatory, ParameterSetName = 'Picture')][string]$Picture,
    [Parameter(ParameterSetName = 'Picture')][string]$Name = 'idle'
)

$ErrorActionPreference = 'Stop'
$folder = Join-Path (Split-Path $PSScriptRoot) 'sprites'
$size = 32

function Read-Lines($File) {
    Get-Content $File | Where-Object { $_ -and $_ -notlike '#*' }
}

# Letter to colour number. The dot is always 0. An ordinary PowerShell table
# would treat k and K as the same letter.
$numbers = New-Object 'System.Collections.Generic.Dictionary[char,int]'
$numbers.Add('.', 0)
$colours = @('00000000')
foreach ($line in Read-Lines (Join-Path $folder 'palette.txt')) {
    if ($line -cnotmatch '^(\S) ([0-9A-F]{6})\b') { throw "palette.txt: cannot read '$line'." }
    if ($numbers.ContainsKey($Matches[1])) { throw "palette.txt: '$($Matches[1])' is there twice." }
    $numbers.Add($Matches[1], $colours.Count)
    $colours += "FF$($Matches[2])"
}
if ($colours.Count -gt 16) { throw "palette.txt: $($colours.Count - 1) colours, but there is room for 15." }

# Returns the rows of a drawing, after checking every letter.
function Read-Sprite($File, $Size = $size) {
    $rows = @(Read-Lines $File.FullName)
    if ($rows.Count -ne $size) { throw "$($File.Name): $($rows.Count) rows, expected $size." }
    for ($y = 0; $y -lt $size; $y++) {
        if ($rows[$y].Length -ne $size) { throw "$($File.Name), row $($y + 1): $($rows[$y].Length) letters, expected $size." }
        foreach ($letter in $rows[$y].ToCharArray()) {
            if (-not $numbers.ContainsKey($letter)) { throw "$($File.Name), row $($y + 1): '$letter' is not in palette.txt." }
        }
    }
    $rows
}

Add-Type -AssemblyName System.Drawing
if ($Picture) {
    $rows = Read-Sprite (Get-Item (Join-Path $folder "$Name.txt"))
    $zoom = 8
    $image = New-Object System.Drawing.Bitmap ($size * $zoom), ($size * $zoom)
    for ($y = 0; $y -lt $size * $zoom; $y++) {
        for ($x = 0; $x -lt $size * $zoom; $x++) {
            $letter = $rows[[Math]::Floor($y / $zoom)][[Math]::Floor($x / $zoom)]
            $image.SetPixel($x, $y, [System.Drawing.Color]::FromArgb([Convert]::ToInt32($colours[$numbers[$letter]], 16)))
        }
    }
    $path = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Picture)
    $image.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $image.Dispose()
    Write-Host "Drew    $path"
    return
}

# Packs a drawing the way drawSprite in src\sprites.asm unpacks it. Each byte
# is a colour in its upper half, and in its lower half how many more pixels
# after this one have it too.
function Pack-Sprite($Rows) {
    $pixels = $Rows -join ''
    $at = 0
    while ($at -lt $pixels.Length) {
        $more = 0
        while ($more -lt 15 -and $at + $more + 1 -lt $pixels.Length -and $pixels[$at + $more + 1] -ceq $pixels[$at]) { $more++ }
        '0{0:X}{1:X}h' -f $numbers[$pixels[$at]], $more
        $at += $more + 1
    }
}

$text = @(
    '; Made by tools\sprites.ps1. Change the drawings in the sprites folder instead.',
    '',
    '; Alpha, red, green, blue. Alpha is how solid it is: 00 is invisible, FF is solid.',
    'ALIGN 4',
    'palette LABEL DWORD'
)
$text += $colours | ForEach-Object { "    DD 0${_}h" }
$drawings = 0
$total = 0
foreach ($file in Get-ChildItem $folder -Filter *.txt | Where-Object { $_.Name -ne 'palette.txt' }) {
    $label = 'sprite' + $file.BaseName.Substring(0, 1).ToUpper() + $file.BaseName.Substring(1)
    $bytes = @(Pack-Sprite (Read-Sprite $file))
    $text += '', "PUBLIC $label", "$label LABEL BYTE"
    for ($at = 0; $at -lt $bytes.Count; $at += 16) {
        $text += "    DB $($bytes[$at..[Math]::Min($at + 15, $bytes.Count - 1)] -join ',')"
    }
    $drawings++
    $total += $bytes.Count
}
Set-Content $Out $text -Encoding ascii
Write-Host ('Packed  {0} drawings into {1:N0} bytes' -f $drawings, $total)

# One picture inside the icon, as a .png with 16 colours. Two pixels fit in one
# byte. Each letter becomes a block of $Zoom by $Zoom pixels.
function ConvertTo-Png($Rows, $Zoom) {
    $width = $Rows.Count * $Zoom
    $image = New-Object System.Drawing.Bitmap $width, $width, ([System.Drawing.Imaging.PixelFormat]::Format4bppIndexed)
    $table = $image.Palette
    for ($i = 0; $i -lt $table.Entries.Count; $i++) {
        $colour = if ($i -lt $colours.Count) { $colours[$i] } else { $colours[0] }
        $table.Entries[$i] = [System.Drawing.Color]::FromArgb([Convert]::ToInt32($colour, 16))
    }
    $image.Palette = $table
    $area = New-Object System.Drawing.Rectangle 0, 0, $width, $width
    $data = $image.LockBits($area, [System.Drawing.Imaging.ImageLockMode]::WriteOnly, $image.PixelFormat)
    for ($y = 0; $y -lt $width; $y++) {
        $line = $Rows[[Math]::Floor($y / $Zoom)]
        $bytes = New-Object byte[] ($width / 2)
        for ($x = 0; $x -lt $width; $x += 2) {
            $left = $numbers[$line[[Math]::Floor($x / $Zoom)]]
            $right = $numbers[$line[[Math]::Floor(($x + 1) / $Zoom)]]
            $bytes[$x / 2] = 16 * $left + $right
        }
        [System.Runtime.InteropServices.Marshal]::Copy($bytes, 0, [IntPtr]::Add($data.Scan0, $y * $data.Stride), $bytes.Length)
    }
    $image.UnlockBits($data)
    $stream = New-Object System.IO.MemoryStream
    $image.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png)
    $image.Dispose()

    # A .png is a row of parts: length, name, content and a checksum. Three of them
    # talk about screens and printers. Nobody prints this icon, so they go.
    $all = $stream.ToArray()
    $kept = New-Object System.IO.MemoryStream
    $kept.Write($all, 0, 8)
    for ($at = 8; $at -lt $all.Length; $at += $length) {
        $length = 12 + 256 * $all[$at + 2] + $all[$at + 3]
        $name = [System.Text.Encoding]::ASCII.GetString($all, $at + 4, 4)
        if ($name -cnotin 'sRGB', 'gAMA', 'pHYs') { $kept.Write($all, $at, $length) }
    }
    , $kept.ToArray()
}

# An .ico file is a list of pictures: how large each one is, how many bytes it
# has and where they start. Then come the pictures. Windows picks the best one.
$pictures = foreach ($part in @(16, 1), @(24, 1), @(32, 1), @(24, 2), @(32, 8)) {
    $rows = Read-Sprite (Get-Item (Join-Path $folder "icon\$($part[0]).txt")) $part[0]
    [pscustomobject]@{ Width = $part[0] * $part[1]; Bytes = ConvertTo-Png $rows $part[1] }
}
$file = New-Object System.IO.MemoryStream
$writer = New-Object System.IO.BinaryWriter $file
foreach ($number in 0, 1, $pictures.Count) { $writer.Write([uint16]$number) }
$start = 6 + 16 * $pictures.Count
foreach ($one in $pictures) {
    $side = [byte]($one.Width % 256)            # there is no room for 256, so it is written as 0
    $writer.Write([byte[]]($side, $side, 0, 0))
    $writer.Write([uint16]1)
    $writer.Write([uint16]4)                    # bits per pixel
    $writer.Write([uint32]$one.Bytes.Length)
    $writer.Write([uint32]$start)
    $start += $one.Bytes.Length
}
foreach ($one in $pictures) { $writer.Write($one.Bytes) }
[System.IO.File]::WriteAllBytes($Icon, $file.ToArray())
Write-Host ('Icon    {0} sizes in {1:N0} bytes' -f $pictures.Count, $file.Length)
