<#
.SYNOPSIS
    Turns the drawings in the sprites folder into something the assembler reads.
.DESCRIPTION
    Each drawing is a text file with one letter per pixel, 32 across and 32
    down. sprites\palette.txt says which colour each letter is.
    build.ps1 runs this for you.
.PARAMETER Out
    Where to write the assembler file.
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
function Read-Sprite($File) {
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

if ($Picture) {
    Add-Type -AssemblyName System.Drawing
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
