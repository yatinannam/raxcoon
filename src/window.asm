; ============================================================================
; window.asm - opens our window and answers the messages Windows sends it
;
; Milestone 1a: an ordinary, empty window. It becomes a raccoon later.
; ============================================================================

INCLUDE win64.inc

.const

windowName      DB "Raxcoon", 0         ; both the title and the class name

.data?

windowClass     WNDCLASSEX <>

.code

; ----------------------------------------------------------------------------
; createMainWindow - describe our window to Windows, then open it
;
; Inputs:  none
; Output:  rax = the window's handle, or 0 if it failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, windowClass
; ----------------------------------------------------------------------------
createMainWindow PROC FRAME
    ; CreateWindowExA takes 12 arguments. Four go in registers and eight on the
    ; stack, so: 20h of shadow space + 8 * 8 = 60h, plus 8 for alignment.
    sub     rsp, 68h
    .allocstack 68h
    .endprolog

    ; x64 cannot store an address straight into memory, so each one goes
    ; through rax first. Fields we leave alone stay zero, thanks to .data?
    WINCALL GetModuleHandleA, 0
    mov     windowClass.hInstance, rax
    WINCALL LoadCursorA, 0, IDC_ARROW
    mov     windowClass.hCursor, rax
    lea     rax, windowProc
    mov     windowClass.lpfnWndProc, rax
    lea     rax, windowName
    mov     windowClass.lpszClassName, rax
    mov     windowClass.cbSize, SIZEOF WNDCLASSEX
    mov     windowClass.hbrBackground, COLOR_WINDOW + 1     ; Windows wants the + 1

    WINCALL RegisterClassExA, ADDR windowClass
    ; The answer is only 2 bytes wide and the rest of rax may hold leftovers.
    ; movzx clears them, so that 0 really means 0.
    movzx   eax, ax
    test    eax, eax
    jz      done

    ; The zeros, in order: no extra styles, no parent window, no menu, and
    ; nothing extra to pass along.
    mov     rax, windowClass.hInstance
    WINCALL CreateWindowExA, 0, ADDR windowName, ADDR windowName, WS_OVERLAPPEDWINDOW or WS_VISIBLE, CW_USEDEFAULT, CW_USEDEFAULT, 480, 320, 0, 0, rax, 0

done:
    add     rsp, 68h
    ret
createMainWindow ENDP


; ----------------------------------------------------------------------------
; windowProc - Windows calls this for every message sent to our window
;
; We never call it ourselves. Windows found its address in windowClass.
;
; Inputs:  rcx = window handle, edx = message, r8 = wParam, r9 = lParam
; Output:  rax = the answer, usually 0 for a message we handled
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
windowProc PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    cmp     edx, WM_DESTROY
    je      destroyed

    ; YOUR TURN
    ; Make the raccoon complain when poked.
    ;   1. Up here, compare edx with WM_LBUTTONDOWN and jump to a new label,
    ;      the same way WM_DESTROY does.
    ;   2. At that label, change the title:
    ;          WINCALL SetWindowTextA, rcx, ADDR ouchText
    ;      rcx still holds our window's handle. Then return 0, the way
    ;      "destroyed" does below.
    ; You need: a new string in .const, an EXTERN line in win64.inc, and a line
    ; in allowed-imports.txt. Leave the last one out first, and watch the build
    ; refuse.

    ; Not a message we care about, so let Windows do the usual thing. For the
    ; close button, the usual thing is destroying the window. The arguments are
    ; still in the registers they arrived in, so there is nothing to load.
    WINCALL DefWindowProcA
    add     rsp, 28h
    ret

destroyed:
    ; Closing a window does not end a program. This makes GetMessageA return 0
    ; in the message loop, and that ends it.
    WINCALL PostQuitMessage, 0
    xor     eax, eax
    add     rsp, 28h
    ret
windowProc ENDP

END
