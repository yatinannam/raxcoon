# sprites.asm

Source: [src/sprites.asm](../src/sprites.asm). Drawings: the text files in [sprites](../sprites), with their colours in [palette.txt](../sprites/palette.txt). Converter: [tools/sprites.ps1](../tools/sprites.ps1). Called by [window.asm](window.md).

![The raccoon, enlarged](raccoon.png)

## From drawing to screen

1. **The drawing** is a text file, 32 letters across and 32 down. Each letter is a colour from the palette, and a dot is see-through.
2. **The build** runs `tools/sprites.ps1`, which swaps each letter for a number from 0 to 15 and packs two of them into every byte. Each drawing takes 512 bytes. Stored as full colours, it would take 4,096.
3. **The program** unpacks it with `drawSprite`, at twice its size, because 32 pixels is tiny on a modern screen.

## Change the raccoon

Edit `sprites/idle.txt` in any text editor. To see an enlarged picture without starting the program:

```powershell
.\tools\sprites.ps1 -Picture $env:TEMP\raccoon.png
```

For the others, add `-Name walk`, `-Name box`, `-Name snack` or `-Name bin`. `walk.txt` is the raccoon in the middle of a step.

A wrong letter or a row of the wrong length stops the build, and the message says which row.

## drawSprite

- **Inputs:** `rcx` = address of the picture's first pixel, `rdx` = address of the sprite, `r8d` = 1 to mirror it
- **Output:** none
- **Calls:** nothing

Goes through the sprite one pixel at a time. For each one it fetches the right half of a byte, looks up the colour with that number, and writes it four times, as a block of two by two.

To mirror a sprite, it reads each row backwards. There is no second set of drawings for walking left.

## drawText

- **Inputs:** `rcx` = address of the picture's first pixel, `rdx` = address of the text
- **Output:** none
- **Calls:** nothing

Writes the countdown, YAY or AWW on [the bin's](game.md) sign. The font is in the same file. It has 13 characters, because those are all the game says, and each one is 3 by 5 dots packed into 2 bytes.

The text is a list of numbers: first how many letters, then which ones. 0 to 9 are the digits, 10 is A, 11 is W and 12 is Y.
