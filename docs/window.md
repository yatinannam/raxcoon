# window.asm

Source: [src/window.asm](../src/window.asm). Uses [win64.inc](win64.md) and [physics.asm](physics.md). Called by [main.asm](main.md), [physics.asm](physics.md) and [tray.asm](tray.md).

Our see-through window, and the picture in it. For now the picture is an orange square with its corners cut off.

## openWindow

- **Inputs:** `rcx` = address of its name, `rdx` = address of the procedure that answers its messages, `r8` = extra styles
- **Output:** the window's handle in `rax`, or 0 if it failed
- **Calls:** `GetModuleHandleA`, `LoadCursorA`, `RegisterClassExA`, `CreateWindowExA`

Opening a window takes two steps. First describe a kind of window, called a class: its pointer, and which procedure answers its messages. Then open one of that kind.

The window starts out hidden, with no size and no position. We use this twice: for the pet, and for the hidden window behind the tray icon.

## createMainWindow

- **Inputs:** none
- **Output:** the window's handle in `rax`, or 0 if anything failed
- **Calls:** `openWindow`, `paintPet`, `ShowWindow`

What makes it a pet and not a normal window is the style:

| Style | Effect |
|---|---|
| `WS_POPUP` | No title bar and no border |
| `WS_EX_LAYERED` | Each pixel can be see-through |
| `WS_EX_TOPMOST` | Stays above ordinary windows |
| `WS_EX_TOOLWINDOW` | No taskbar button, and not in Alt+Tab |
| `WS_EX_NOACTIVATE` | Clicking it does not take focus from what you are typing in |

## paintPet

- **Inputs:** `mainWindow`
- **Output:** 0 in `eax` if anything failed
- **Calls:** `CreateCompatibleDC`, `CreateDIBSection`, `SelectObject`, `drawSquare`, `UpdateLayeredWindow`

Makes a picture in memory, draws on it, and hands it to Windows together with the window's position and size. Windows keeps a copy, so nothing needs redrawing when another window passes in front.

Windows also uses the picture to decide who gets a click. Where a pixel is fully see-through, the click goes to the window underneath.

## movePet

- **Inputs:** `ecx` = left, `edx` = top
- **Output:** none
- **Calls:** `UpdateLayeredWindow`

Moves the window. If it is there already, it does nothing. The picture stays the same, so Windows only needs the new position.

## drawSquare

- **Inputs:** `rcx` = address of the first pixel
- **Output:** none
- **Calls:** nothing

Visits all 4,096 pixels, one row at a time. For each one it adds the distance to the nearest side and the distance to the nearest top or bottom edge. That sum is small only near a corner, so those pixels stay see-through.

## windowProc

- **Inputs:** `rcx` = window handle, `edx` = message, `r8` and `r9` = details
- **Output:** the answer in `rax`, usually 0
- **Calls:** `floorChanged` in [physics.asm](physics.md), `PostQuitMessage`, `DefWindowProcA`

We never call this ourselves. Windows does, once for every message.

When a system setting or the screen changes, it calls `floorChanged`. On `WM_DESTROY` it asks the loop in [main.asm](main.md) to stop. Everything else goes to `DefWindowProcA`, which does what windows normally do.
