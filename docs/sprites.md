# sprites.asm

Source: [src/sprites.asm](../src/sprites.asm). Drawings: the text files in [sprites](../sprites), with their colours in [palette.txt](../sprites/palette.txt). Converter: [tools/sprites.ps1](../tools/sprites.ps1). Called by [window.asm](window.md).

![The raccoon, enlarged](raccoon.png)

## From drawing to screen

1. **The drawing** is a text file, 32 letters across and 32 down. Each letter is a colour from the palette, and a dot is see-through.
2. **The build** runs `tools/sprites.ps1`, which packs the drawing. Neighbouring pixels are often the same, so instead of every pixel it writes "this colour, so many times". The colour goes in one half of a byte and the count in the other. All 40 drawings together take 8,885 bytes. Stored as full colours, they would take 163,840.
3. **The program** unpacks it with `drawSprite`, at twice its size, because 32 pixels is tiny on a modern screen.

## Change the raccoon

Edit `sprites/idle.txt` in any text editor. To see an enlarged picture without starting the program:

```powershell
.\tools\sprites.ps1 -Picture $env:TEMP\raccoon.png
```

For the others, add `-Name` and the name of the file, such as `-Name sleep1`. Which drawing is shown when is up to [the brain](brain.md). The moving pictures in the README are made from the same files.

A wrong letter or a row of the wrong length stops the build, and the message says which row.

## The icon

The face in [sprites/icon](../sprites/icon) is the icon of the program. There are three drawings, because a small icon is not a large one made smaller. At 16 dots there is no room for a mouth.

| Drawing | Used for |
|---|---|
| `16.txt` | Near the clock |
| `24.txt` | Near the clock on a large screen. Doubled to 48, in folders |
| `32.txt` | On the desktop. Enlarged to 256, as a preview |

`tools/sprites.ps1` packs them into one file, `raxcoon.ico`, and `raxcoon.rc` puts that inside the `.exe`. They use the same colours as everything else.

The name in the README belongs to the same family: its two Os are these eyes. When you use it, leave space around it and put nothing next to it. It has enough going on.

## clearPicture

- **Inputs:** `rcx` = address of the picture's first pixel
- **Output:** a picture you can see through
- **Calls:** nothing

Sets four pixels at once, because `xmm0` has room for that many.

## drawSprite

- **Inputs:** `rcx` = address of the picture's first pixel, `rdx` = address of the sprite, `r8d` = 1 to mirror it, `r9d` = how many rows lower to draw it
- **Output:** none
- **Calls:** nothing

Goes through the picture one pixel at a time. When a colour has run out, it fetches the next byte: which colour now, and how many. Each pixel is written four times, as a block of two by two.

It counts the pixels itself, so it always stops at the end of the picture, even if a sprite were broken.

Where the sprite is see-through, it leaves the picture alone. So sprites can be drawn on top of each other, such as a hat on a raccoon. That is also what the fourth input is for: a sleeping raccoon has its head further down. Rows that would be above or below the picture are skipped. Writing them anyway would destroy whatever comes before or after it in memory.

To mirror a sprite, it fills each row from the other end. There is no second set of drawings for walking left.

## drawText

- **Inputs:** `rcx` = address of the picture's first pixel, `rdx` = address of the text
- **Output:** none
- **Calls:** nothing

Writes on [the bin's](game.md) sign: the countdown, the night, how many snacks are done, YAY or AWW. The font is in the same file. It has 15 characters, because those are all the game says, and each one is 3 by 5 dots packed into 2 bytes.

The text is a list of numbers: first how many letters, then which ones. 0 to 9 are the digits, 10 is A, 11 is W, 12 is Y, 13 is N and 14 is the stroke in 1/2.
