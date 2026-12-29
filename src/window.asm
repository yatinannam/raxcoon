; ============================================================================
; window.asm - our see-through windows, and the pictures in them
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN floorChanged:PROC                ; in physics.asm
EXTERN pet:ACTOR
EXTERN drawSprite:PROC                  ; in sprites.asm
EXTERN spriteIdle:BYTE

.const

petName         DB "Raxcoon", 0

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
canvas          QWORD ?                 ; the drawing surface holding a picture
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
; createPet - open the raccoon's window and show it
;
; Inputs:  none
; Output:  rax = 0 if it failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, pet
; ----------------------------------------------------------------------------
createPet PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    ; WINCALL works for our own procedures too, as they follow the same rules.
    WINCALL createActor, ADDR pet, ADDR petName, ADDR petProc, ADDR spriteIdle
    test    rax, rax
    jz      done

    ; An ordinary "show" would pull the keyboard away from whatever the user
    ; is typing in. This one does not.
    WINCALL ShowWindow, pet.window, SW_SHOWNOACTIVATE
    mov     eax, 1
done:
    add     rsp, 28h
    ret
createPet ENDP


; ----------------------------------------------------------------------------
; createActor - open a see-through window and paint a sprite in it
;
; The window stays hidden. Windows keeps its own copy of the picture, so it
; never needs to be redrawn just because something passed in front of it.
;
; Inputs:  rcx = address of the ACTOR it belongs to
;          rdx = address of its name
;          r8  = address of the procedure that answers its messages
;          r9  = address of the sprite
; Output:  rax = 0 if anything failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, canvas, pixels
; ----------------------------------------------------------------------------
createActor PROC FRAME
    push    rbx
    .pushreg rbx
    push    rsi
    .pushreg rsi
    ; UpdateLayeredWindow takes 9 arguments, so five go on the stack:
    ; 20h of shadow space + 5 * 8 = 48h, which already ends in the 8 we need.
    sub     rsp, 48h
    .allocstack 48h
    .endprolog
    mov     rbx, rcx                    ; rbx = the actor
    mov     rsi, r9                     ; rsi = the sprite

    WINCALL openWindow, rdx, r8, WS_EX_LAYERED or WS_EX_TOPMOST or WS_EX_TOOLWINDOW or WS_EX_NOACTIVATE
    mov     [rbx].ACTOR.window, rax
    test    rax, rax
    jz      done

    WINCALL CreateCompatibleDC, 0
    mov     canvas, rax
    test    rax, rax
    jz      done

    ; Windows makes room for the picture and writes its address into "pixels".
    WINCALL CreateDIBSection, 0, ADDR pictureInfo, DIB_RGB_COLORS, ADDR pixels, 0, 0
    test    rax, rax
    jz      done
    WINCALL SelectObject, canvas, rax

    WINCALL drawSprite, pixels, rsi

    ; This also gives the window its position and size.
    ; Arguments past the fourth cannot use ADDR, so load those first.
    mov     rax, canvas
    lea     r10, pictureStart
    lea     r11, blending
    WINCALL UpdateLayeredWindow, [rbx].ACTOR.window, 0, ADDR [rbx].ACTOR.shownX, ADDR pictureSize, rax, r10, 0, r11, ULW_ALPHA
done:
    add     rsp, 48h
    pop     rsi
    pop     rbx
    ret
createActor ENDP


; ----------------------------------------------------------------------------
; moveActor - move something's window to where it should be
;
; Inputs:  rcx = address of an ACTOR
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, shownX, shownY
; ----------------------------------------------------------------------------
moveActor PROC FRAME
    sub     rsp, 48h                    ; 9 arguments again, as in createActor
    .allocstack 48h
    .endprolog

    mov     eax, [rcx].ACTOR.x
    mov     edx, [rcx].ACTOR.y
    sar     edx, PIXEL_SHIFT            ; sar keeps the sign. shr would not
    cmp     eax, [rcx].ACTOR.shownX
    jne     move
    cmp     edx, [rcx].ACTOR.shownY
    je      done                        ; it is there already
move:
    mov     [rcx].ACTOR.shownX, eax
    mov     [rcx].ACTOR.shownY, edx
    mov     r10, rcx
    ; No picture this time. Windows keeps the one it has and only moves it.
    WINCALL UpdateLayeredWindow, [r10].ACTOR.window, 0, ADDR [r10].ACTOR.shownX, 0, 0, 0, 0, 0, 0
done:
    add     rsp, 48h
    ret
moveActor ENDP


; ----------------------------------------------------------------------------
; petProc - Windows calls this for every message sent to the raccoon
;
; We never call it ourselves. Windows found its address in windowClass.
;
; Inputs:  rcx = window handle, edx = message, r8 = wParam, r9 = lParam
; Output:  rax = the answer, usually 0 for a message we handled
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
petProc PROC FRAME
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
petProc ENDP

END
