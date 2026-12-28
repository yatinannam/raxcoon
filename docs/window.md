# window.asm

Source: [src/window.asm](../src/window.asm). Uses [win64.inc](win64.md). Called by [main.asm](main.md).

Opens our window and answers the messages Windows sends it. For now it is an ordinary, empty window.

## createMainWindow

- **Inputs:** none
- **Output:** the window's handle in `rax`, or 0 if it failed
- **Calls:** `GetModuleHandleA`, `LoadCursorA`, `RegisterClassExA`, `CreateWindowExA`

Opening a window takes two steps. First describe a kind of window, called a class: its pointer, its background, and which procedure answers its messages. Then open one of that kind.

A handle is a number Windows gives you to refer to something it owns. You pass it back when you want something done to that window.

## windowProc

- **Inputs:** `rcx` = window handle, `edx` = message, `r8` and `r9` = details
- **Output:** the answer in `rax`, usually 0
- **Calls:** `PostQuitMessage`, `DefWindowProcA`

We never call this ourselves. Windows does, once for every message.

It handles one message, `WM_DESTROY`, by asking the loop in [main.asm](main.md) to stop. Everything else goes to `DefWindowProcA`, which does what windows normally do: move, resize, draw the title bar, close.

### What happens when you click the close button

1. Windows sends `WM_CLOSE`. We pass it to `DefWindowProcA`, which destroys the window.
2. That sends `WM_DESTROY`. We call `PostQuitMessage`.
3. `GetMessageA` returns 0, and the loop in `start` ends the program.
