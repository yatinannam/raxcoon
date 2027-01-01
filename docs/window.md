# window.asm

Source: [src/window.asm](../src/window.asm). Uses [win64.inc](win64.md), [physics.asm](physics.md), [touch.asm](touch.md) and [sprites.asm](sprites.md). Called by [main.asm](main.md), [physics.asm](physics.md), [box.asm](box.md), [game.asm](game.md), [touch.asm](touch.md), [portals.asm](portals.md), [stash.asm](stash.md), [flood.asm](flood.md) and [tray.asm](tray.md).

Our see-through windows, and the pictures in them.

## openWindow

- **Inputs:** `rcx` = address of its name, `rdx` = address of the procedure that answers its messages, `r8` = extra styles
- **Output:** the window's handle in `rax`, or 0 if it failed
- **Calls:** `LoadCursorA`, `RegisterClassExA`, `CreateWindowExA`

Opening a window takes two steps. First describe a kind of window, called a class: its pointer, and which procedure answers its messages. Then open one of that kind.

The window starts out hidden, with no size and no position. We use this nine times: for the raccoon, the box, the snack, the bin, the stash, the two holes, [the water](flood.md), and the hidden window behind the tray icon. All but the last two get a size and a picture from `createActor`.

## createPet

- **Inputs:** none
- **Output:** 0 in `rax` if it failed
- **Calls:** `createActor`, `ShowWindow`

Opens the raccoon's window and shows it, without taking focus.

## createCanvas

- **Inputs:** none
- **Output:** 0 in `rax` if it failed
- **Calls:** `CreateCompatibleDC`, `CreateDIBSection`, `SelectObject`

Makes one picture in memory, 64 by 64 pixels. Everything is drawn on it, one thing after another. That works because Windows copies the picture as soon as we hand it over.

## createActor

- **Inputs:** `rcx` = the actor it belongs to, `rdx` = address of its name, `r8` = address of the procedure that answers its messages, `r9` = address of the sprite
- **Output:** 0 in `rax` if anything failed
- **Calls:** `openWindow`, `paintActor`

Opens a window for the raccoon, [the box](box.md), [the snack and the bin](game.md), [the stash](stash.md) or [the holes](portals.md). What makes these different from normal windows is the style:

| Style | Effect |
|---|---|
| `WS_POPUP` | No title bar and no border |
| `WS_EX_LAYERED` | Each pixel can be see-through |
| `WS_EX_TOPMOST` | Stays above ordinary windows |
| `WS_EX_TOOLWINDOW` | No taskbar button, and not in Alt+Tab |
| `WS_EX_NOACTIVATE` | Clicking it does not take focus from what you are typing in |

## paintActor

- **Inputs:** `rcx` = an actor
- **Output:** 0 in `rax` if it failed
- **Calls:** `clearPicture`, `drawSprite` and `drawText` in [sprites.asm](sprites.md), `UpdateLayeredWindow`

Draws up to three things on top of each other: the actor's sprite, a second one if `top` has the address of one, and its text if it has any. The second sprite is the hat of the raccoon or the stars on the bin. `topDrop` says how many rows lower it goes. Then it hands the picture to Windows together with the window's position and size. Windows keeps a copy, so nothing needs redrawing when another window passes in front.

Windows also uses the picture to decide who gets a click. Where a pixel is fully see-through, the click goes to the window underneath.

## showActor

- **Inputs:** `rcx` = an actor
- **Output:** none
- **Calls:** `paintActor`, `UpdateLayeredWindow`

Makes the window match the actor, with as little work as possible. If the actor looks different, it gets painted. If it only moved, Windows just needs the new position. If nothing changed, nothing happens.

To force a repaint, set the actor's `shownSprite` to 0. The bin does that when its sign changes.

## petProc

- **Inputs:** `rcx` = window handle, `edx` = message, `r8` and `r9` = details
- **Output:** the answer in `rax`, usually 0
- **Calls:** `floorChanged` in [physics.asm](physics.md), `touchPet` in [touch.asm](touch.md), `PostQuitMessage`, `DefWindowProcA`

We never call this ourselves. Windows does, once for every message.

When a system setting or the screen changes, it calls `floorChanged`. Anything about the mouse goes to `touchPet`. Before a click, Windows asks whether to bring the raccoon to the front, and the answer is no. Otherwise it would hide the countdown for the rest of the evening. On `WM_DESTROY` it asks the loop in [main.asm](main.md) to stop. Everything else goes to `DefWindowProcA`, which does what windows normally do.
