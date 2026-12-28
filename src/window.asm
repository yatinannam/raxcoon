; ============================================================================
; window.asm - our see-through window, and the picture in it
;
; Milestone 1b: a floating coloured square. It becomes a raccoon later.
; ============================================================================

INCLUDE win64.inc

PET_SIZE        EQU 64                  ; width and height, in pixels
PET_LEFT        EQU 200                 ; where it appears on the main screen
PET_TOP         EQU 200
CORNER_CUT      EQU 16                  ; how much to slice off each corner

; A pixel is 4 bytes: alpha, red, green, blue. Alpha is how solid it is, from
; 00 (invisible) to FF (solid).
PET_COLOUR      EQU 0FFE08A3Ch          ; solid orange
SEE_THROUGH     EQU 0

.const

windowName      DB "Raxcoon", 0         ; both the title and the class name

; 32 bits per pixel. The height is negative so that the first pixel in memory
; is the top left one. With a positive height, pictures start at the bottom.
ALIGN 4
pictureInfo     BITMAPINFOHEADER <SIZEOF BITMAPINFOHEADER, PET_SIZE, -PET_SIZE, 1, 32, 0, 0, 0, 0, 0, 0>
pictureSize     DD PET_SIZE, PET_SIZE   ; width, height
pictureStart    DD 0, 0                 ; copy from the top left corner

; Four single bytes: how to combine, nothing, overall strength, use alpha.
blending        DB AC_SRC_OVER, 0, 255, AC_SRC_ALPHA

.data?

windowClass     WNDCLASSEX <>
mainWindow      QWORD ?                 ; our window's handle
surface         QWORD ?                 ; the drawing surface holding our picture
pixels          QWORD ?                 ; address of the picture's first pixel

.code

; ----------------------------------------------------------------------------
; createMainWindow - open our window, draw the pet, and show it
;
; Inputs:  none
; Output:  rax = the window's handle, or 0 if anything failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and the data above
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

    WINCALL RegisterClassExA, ADDR windowClass
    ; The answer is only 2 bytes wide and the rest of rax may hold leftovers.
    ; movzx clears them, so that 0 really means 0.
    movzx   eax, ax
    test    eax, eax
    jz      failed

    ; Not visible yet. A see-through window has nothing to show until it has
    ; been given a picture.
    mov     rax, windowClass.hInstance
    WINCALL CreateWindowExA, WS_EX_LAYERED or WS_EX_TOPMOST or WS_EX_TOOLWINDOW or WS_EX_NOACTIVATE, ADDR windowName, ADDR windowName, WS_POPUP, PET_LEFT, PET_TOP, PET_SIZE, PET_SIZE, 0, 0, rax, 0
    mov     mainWindow, rax
    test    rax, rax
    jz      failed

    call    paintPet
    test    eax, eax
    jz      failed

    ; An ordinary "show" would pull the keyboard away from whatever the user
    ; is typing in. This one does not.
    WINCALL ShowWindow, mainWindow, SW_SHOWNOACTIVATE

    mov     rax, mainWindow
    add     rsp, 68h
    ret

failed:
    xor     eax, eax
    add     rsp, 68h
    ret
createMainWindow ENDP


; ----------------------------------------------------------------------------
; paintPet - make a picture in memory, draw on it, and hand it to Windows
;
; Windows keeps its own copy, so the window never needs to be redrawn just
; because something passed in front of it.
;
; Inputs:  mainWindow
; Output:  eax = 0 if anything failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, surface, pixels
; ----------------------------------------------------------------------------
paintPet PROC FRAME
    ; UpdateLayeredWindow takes 9 arguments, so five go on the stack:
    ; 20h of shadow space + 5 * 8 = 48h, which already ends in the 8 we need.
    sub     rsp, 48h
    .allocstack 48h
    .endprolog

    WINCALL CreateCompatibleDC, 0
    mov     surface, rax
    test    rax, rax
    jz      done

    ; Windows makes room for the picture and writes its address into "pixels".
    WINCALL CreateDIBSection, 0, ADDR pictureInfo, DIB_RGB_COLORS, ADDR pixels, 0, 0
    test    rax, rax
    jz      done
    WINCALL SelectObject, surface, rax

    mov     rcx, pixels
    call    drawSquare

    ; Arguments past the fourth cannot use ADDR, so load those first.
    mov     rax, surface
    lea     r10, pictureStart
    lea     r11, blending
    WINCALL UpdateLayeredWindow, mainWindow, 0, 0, ADDR pictureSize, rax, r10, 0, r11, ULW_ALPHA

done:
    add     rsp, 48h
    ret
paintPet ENDP


; ----------------------------------------------------------------------------
; drawSquare - fill the picture with a square whose corners are see-through
;
; A pixel's distance from the nearest side, plus its distance from the nearest
; top or bottom edge, is small only near a corner. Those pixels are left out.
;
; Calls nothing and uses no stack, so it needs no setup at the start.
;
; Inputs:  rcx = address of the first pixel
; Output:  none
; Changes: rax, rcx, rdx, r8 to r10, flags
; ----------------------------------------------------------------------------
drawSquare PROC
    xor     r8d, r8d                    ; r8d = row, counting from the top

nextRow:
    mov     r9d, PET_SIZE - 1
    sub     r9d, r8d                    ; r9d = distance from the bottom
    cmp     r9d, r8d
    cmovg   r9d, r8d                    ; the top is nearer, so use that instead

    xor     edx, edx                    ; edx = column, counting from the left

nextPixel:
    mov     eax, PET_SIZE - 1
    sub     eax, edx                    ; eax = distance from the right
    cmp     eax, edx
    cmovg   eax, edx                    ; the left is nearer, so use that instead

    ; YOUR TURN
    ; Make the raccoon half see-through.
    ;   1. In PET_COLOUR, at the top, change the first FF to 80, which is half.
    ;      Build and run. The colour comes out far too bright.
    ;   2. Windows expects red, green and blue to be multiplied by alpha
    ;      already. So halve each of them too: E0, 8A and 3C.
    ; This is called premultiplied alpha. Forgetting it is the classic bug.

    mov     r10d, SEE_THROUGH
    add     eax, r9d
    cmp     eax, CORNER_CUT
    jl      store                       ; close to a corner: leave it see-through
    mov     r10d, PET_COLOUR
store:
    mov     dword ptr [rcx], r10d
    add     rcx, 4                      ; 4 bytes per pixel

    inc     edx
    cmp     edx, PET_SIZE
    jl      nextPixel

    inc     r8d
    cmp     r8d, PET_SIZE
    jl      nextRow
    ret
drawSquare ENDP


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

    ; Not a message we care about, so let Windows do the usual thing. The
    ; arguments are still in the registers they arrived in, so there is nothing
    ; to load.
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
