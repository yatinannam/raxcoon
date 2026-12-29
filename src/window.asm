; ============================================================================
; window.asm - our see-through window, and the picture in it
;
; Milestone 1b: a floating coloured square. It becomes a raccoon later.
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN floorChanged:PROC                ; in physics.asm

CORNER_CUT      EQU 16                  ; how much to slice off each corner

; A pixel is 4 bytes: alpha, red, green, blue. Alpha is how solid it is, from
; 00 (invisible) to FF (solid).
PET_COLOUR      EQU 0FFE08A3Ch          ; solid orange
SEE_THROUGH     EQU 0

.const

windowName      DB "Raxcoon", 0

; 32 bits per pixel. The height is negative so that the first pixel in memory
; is the top left one. With a positive height, pictures start at the bottom.
ALIGN 4
pictureInfo     BITMAPINFOHEADER <SIZEOF BITMAPINFOHEADER, PET_SIZE, -PET_SIZE, 1, 32, 0, 0, 0, 0, 0, 0>
pictureSize     DD PET_SIZE, PET_SIZE   ; width, height
pictureStart    DD 0, 0                 ; copy from the top left corner

; Four single bytes: how to combine, nothing, overall strength, use alpha.
blending        DB AC_SRC_OVER, 0, 255, AC_SRC_ALPHA

.data?

PUBLIC petPosition                      ; physics.asm sets where the pet starts

windowClass     WNDCLASSEX <>
petPosition     DWORD 2 DUP (?)         ; left, top: where the window is now
mainWindow      QWORD ?                 ; our window's handle
surface         QWORD ?                 ; the drawing surface holding our picture
pixels          QWORD ?                 ; address of the picture's first pixel

.code

; ----------------------------------------------------------------------------
; openWindow - describe a kind of window to Windows, then open one, hidden
;
; It has no size, no position and no border. The pet gets the first two later,
; along with its picture. The tray's window never needs them.
;
; Inputs:  rcx = address of its name, used as both class name and title
;          rdx = address of the procedure that answers its messages
;          r8  = extra styles
; Output:  rax = the window's handle, or 0 if it failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, windowClass
; ----------------------------------------------------------------------------
openWindow PROC FRAME
    ; rbx keeps the styles safe while we call other functions. We have to hand
    ; it back unchanged, so save it first and restore it last.
    push    rbx
    .pushreg rbx
    ; CreateWindowExA takes 12 arguments. Four go in registers and eight on the
    ; stack: 20h of shadow space + 8 * 8 = 60h. The push has already done the
    ; job of the extra 8.
    sub     rsp, 60h
    .allocstack 60h
    .endprolog

    ; Store what we were given before any call can overwrite the registers.
    ; Fields we leave alone stay zero, thanks to .data?
    mov     rbx, r8
    mov     windowClass.lpszClassName, rcx
    mov     windowClass.lpfnWndProc, rdx
    mov     windowClass.cbSize, SIZEOF WNDCLASSEX
    WINCALL GetModuleHandleA, 0
    mov     windowClass.hInstance, rax
    WINCALL LoadCursorA, 0, IDC_ARROW
    mov     windowClass.hCursor, rax

    WINCALL RegisterClassExA, ADDR windowClass
    ; The answer is only 2 bytes wide and the rest of rax may hold leftovers.
    ; movzx clears them, so that 0 really means 0.
    movzx   eax, ax
    test    eax, eax
    jz      done

    mov     rax, windowClass.hInstance
    mov     r10, windowClass.lpszClassName
    WINCALL CreateWindowExA, rbx, r10, r10, WS_POPUP, 0, 0, 0, 0, 0, 0, rax, 0

done:
    add     rsp, 60h
    pop     rbx
    ret
openWindow ENDP


; ----------------------------------------------------------------------------
; createMainWindow - open the pet's window, draw the pet, and show it
;
; Inputs:  none
; Output:  rax = the window's handle, or 0 if anything failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and the data above
; ----------------------------------------------------------------------------
createMainWindow PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    ; WINCALL works for our own procedures too, as they follow the same rules.
    WINCALL openWindow, ADDR windowName, ADDR windowProc, WS_EX_LAYERED or WS_EX_TOPMOST or WS_EX_TOOLWINDOW or WS_EX_NOACTIVATE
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
    add     rsp, 28h
    ret

failed:
    xor     eax, eax
    add     rsp, 28h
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

    ; This also gives the window its position and size.
    ; Arguments past the fourth cannot use ADDR, so load those first.
    mov     rax, surface
    lea     r10, pictureStart
    lea     r11, blending
    WINCALL UpdateLayeredWindow, mainWindow, 0, ADDR petPosition, ADDR pictureSize, rax, r10, 0, r11, ULW_ALPHA

done:
    add     rsp, 48h
    ret
paintPet ENDP


; ----------------------------------------------------------------------------
; movePet - move the window, unless it is there already
;
; Inputs:  ecx = left, edx = top
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, petPosition
; ----------------------------------------------------------------------------
movePet PROC FRAME
    sub     rsp, 48h                    ; 9 arguments again, as in paintPet
    .allocstack 48h
    .endprolog

    cmp     ecx, petPosition
    jne     move
    cmp     edx, petPosition + 4
    je      done
move:
    mov     petPosition, ecx
    mov     petPosition + 4, edx
    ; No picture this time. Windows keeps the one it has and only moves it.
    WINCALL UpdateLayeredWindow, mainWindow, 0, ADDR petPosition, 0, 0, 0, 0, 0, 0
done:
    add     rsp, 48h
    ret
movePet ENDP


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
    cmp     edx, WM_SETTINGCHANGE       ; the taskbar moved, among other things
    je      lookAgain
    cmp     edx, WM_DISPLAYCHANGE       ; the screen changed size
    je      lookAgain

    ; Not a message we care about, so let Windows do the usual thing. The
    ; arguments are still in the registers they arrived in, so there is nothing
    ; to load.
    WINCALL DefWindowProcA
    add     rsp, 28h
    ret

lookAgain:
    call    floorChanged
    xor     eax, eax
    add     rsp, 28h
    ret

destroyed:
    ; Closing a window does not end a program. This makes the message
    ; loop find WM_QUIT, and that ends it.
    WINCALL PostQuitMessage, 0
    xor     eax, eax
    add     rsp, 28h
    ret
windowProc ENDP

END
