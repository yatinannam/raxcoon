# window.asm

Source: [src/window.asm](../src/window.asm). Uses [win64.inc](win64.md), [physics.asm](physics.md) and [sprites.asm](sprites.md). Called by [main.asm](main.md), [physics.asm](physics.md), [box.asm](box.md) and [tray.asm](tray.md).

Our see-through windows, and the pictures in them.

## openWindow

- **Inputs:** `rcx` = address of its name, `rdx` = address of the procedure that answers its messages, `r8` = extra styles
- **Output:** the window's handle in `rax`, or 0 if it failed
- **Calls:** `GetModuleHandleA`, `LoadCursorA`, `RegisterClassExA`, `CreateWindowExA`

Opening a window takes two steps. First describe a kind of window, called a class: its pointer, and which procedure answers its messages. Then open one of that kind.

The window starts out hidden, with no size and no position. We use this three times: for the raccoon, for the box, and for the hidden window behind the tray icon. The first two get a size and a picture from `createActor`.

## createPet

- **Inputs:** none
- **Output:** 0 in `rax` if it failed
- **Calls:** `createActor`, `ShowWindow`

Opens the raccoon's window and shows it, without taking focus.

## createActor

- **Inputs:** `rcx` = the actor it belongs to, `rdx` = address of its name, `r8` = address of the procedure that answers its messages, `r9` = address of the sprite
- **Output:** 0 in `rax` if anything failed
- **Calls:** `openWindow`, `CreateCompatibleDC`, `CreateDIBSection`, `SelectObject`, `drawSprite` in [sprites.asm](sprites.md), `UpdateLayeredWindow`

Opens a window for the raccoon or [the box](box.md), and paints a sprite in it. What makes these different from normal windows is the style:

| Style | Effect |
|---|---|
| `WS_POPUP` | No title bar and no border |
| `WS_EX_LAYERED` | Each pixel can be see-through |
| `WS_EX_TOPMOST` | Stays above ordinary windows |
| `WS_EX_TOOLWINDOW` | No taskbar button, and not in Alt+Tab |
| `WS_EX_NOACTIVATE` | Clicking it does not take focus from what you are typing in |

It makes a picture in memory, draws on it, and hands it to Windows together with the window's position and size. Windows keeps a copy, so nothing needs redrawing when another window passes in front.

Windows also uses the picture to decide who gets a click. Where a pixel is fully see-through, the click goes to the window underneath.

## moveActor

- **Inputs:** `rcx` = an actor
- **Output:** none
- **Calls:** `UpdateLayeredWindow`

Moves the actor's window to where the actor is. If it is there already, it does nothing. The picture stays the same, so Windows only needs the new position.

## petProc

- **Inputs:** `rcx` = window handle, `edx` = message, `r8` and `r9` = details
- **Output:** the answer in `rax`, usually 0
- **Calls:** `floorChanged` in [physics.asm](physics.md), `PostQuitMessage`, `DefWindowProcA`

We never call this ourselves. Windows does, once for every message.

When a system setting or the screen changes, it calls `floorChanged`. On `WM_DESTROY` it asks the loop in [main.asm](main.md) to stop. Everything else goes to `DefWindowProcA`, which does what windows normally do.
