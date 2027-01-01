# save.asm

Source: [src/save.asm](../src/save.asm). Uses [win64.inc](win64.md), [nights.asm](nights.md) and [stash.asm](stash.md). Called by [main.asm](main.md) and [game.asm](game.md).

So that the raccoon still has its hat on tomorrow.

## The only file it writes

Raxcoon writes one file to your PC and no other: `%LOCALAPPDATA%\Raxcoon.save`. It is 24 bytes long, and this is all of it:

| Bytes | What |
|---|---|
| 4 | `Rax1`, so that we recognise it |
| 4 | The night that comes next. 0 is the first |
| 4 | The hat it wears, as the night that it was won in. 0 is none |
| 4 | How many doughnuts it has |
| 8 | The most stars you got, for each night |

It is written when a round is over, won or lost. It is read once, when the program starts. Leaving in the middle of a night changes nothing. The Sound setting is not in it.

**To start over, or to leave no trace,** quit the raccoon and delete the file. This does it in PowerShell:

```powershell
Remove-Item $env:LOCALAPPDATA\Raxcoon.save
```

## Believe nothing

Anybody can write to that file, and a disk can break. A night number of 99 would make the program read far past the end of a table. So it checks the size, the first four bytes and every number before it uses any of them. If one is wrong, it ignores the whole file and starts with the first night, as if there was none. The next finished round then writes a good one.

If the file cannot be read or written, nothing happens, and nobody is told. A raccoon that forgets is better than one that complains.

The new numbers go on top of the old ones, and the file always has the same size. It is never emptied first, so there is no moment in which everything would be gone.

## openSave

- **Inputs:** `ecx` = read or write, `edx` = what to do if there is no such file
- **Output:** its handle in `rax`, or 0
- **Calls:** `ExpandEnvironmentStringsW`, `CreateFileW`

Windows keeps a folder for the data of programs, for each user. This asks where it is. Names are in two bytes per letter here, because people are called all sorts of things.

## loadGame

- **Inputs:** none
- **Output:** the night, the hat, the doughnuts and the stars, or no change at all
- **Calls:** `openSave`, `wearHat` in [nights.asm](nights.md), `ReadFile`, `CloseHandle`

## saveGame

- **Inputs:** the night, the hat, the doughnuts and the stars
- **Output:** the file
- **Calls:** `openSave`, `WriteFile`, `CloseHandle`
