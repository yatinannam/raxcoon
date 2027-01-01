; ============================================================================
; window.asm - our see-through windows, and the pictures in them
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN floorChanged:PROC                ; in physics.asm
EXTERN pet:ACTOR
EXTERN clearPicture:PROC                ; in sprites.asm
EXTERN drawSprite:PROC
EXTERN drawText:PROC
EXTERN spriteIdle:BYTE
EXTERN touchPet:PROC                    ; in touch.asm

.const

petName         DB "Raxcoon", 0

; 32 bits per pixel. The height is negative so that the first pixel in memory
; is the top left one. With a positive height, pictures start at the bottom.
ALIGN 4
pictureInfo     BITMAPINFOHEADER <SIZEOF BITMAPINFOHEADER, PET_SIZE, -PET_SIZE, 1, 32, 0, 0, 0, 0, 0, 0>
pictureSize     DD PET_SIZE, PET_SIZE   ; width, height
pictureStart    DD 0, 0                 ; copy from the top left corner

PUBLIC blending

; Four single bytes: how to combine, nothing, overall strength, use alpha.
blending        DB AC_SRC_OVER, 0, 255, AC_SRC_ALPHA

.data?

windowClass     WNDCLASSEX <>
canvas          QWORD ?                 ; the drawing surface holding the picture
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
    lea     rax, __ImageBase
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

    mov     pet.sinks, PET_SINKS

    ; An ordinary "show" would pull the keyboard away from whatever the user
    ; is typing in. This one does not.
    WINCALL ShowWindow, pet.window, SW_SHOWNOACTIVATE
    mov     eax, 1
done:
    add     rsp, 28h
    ret
createPet ENDP


; ----------------------------------------------------------------------------
; createCanvas - make a picture in memory that everything gets drawn on
;
; One is enough. Windows copies the picture into a window's own memory, so the
; next drawing can go on the same canvas.
;
; Inputs:  none
; Output:  rax = 0 if it failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, canvas, pixels
; ----------------------------------------------------------------------------
createCanvas PROC FRAME
    ; CreateDIBSection takes 6 arguments: 20h + 2 * 8 = 30h, plus 8 for
    ; alignment.
    sub     rsp, 38h
    .allocstack 38h
    .endprolog

    WINCALL CreateCompatibleDC, 0
    mov     canvas, rax
    test    rax, rax
    jz      done

    ; Windows makes room for the picture and writes its address into "pixels".
    WINCALL CreateDIBSection, 0, ADDR pictureInfo, DIB_RGB_COLORS, ADDR pixels, 0, 0
    test    rax, rax
    jz      done
    WINCALL SelectObject, canvas, rax
done:
    add     rsp, 38h
    ret
createCanvas ENDP


; ----------------------------------------------------------------------------
; createActor - open a see-through window for something, and paint it
;
; The window stays hidden for now.
;
; Inputs:  rcx = address of the ACTOR it belongs to
;          rdx = address of its name
;          r8  = address of the procedure that answers its messages
;          r9  = address of the sprite
; Output:  rax = 0 if anything failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and the actor
; ----------------------------------------------------------------------------
createActor PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    mov     rbx, rcx                    ; rbx = the actor
    mov     [rbx].ACTOR.sprite, r9

    WINCALL openWindow, rdx, r8, WS_EX_LAYERED or WS_EX_TOPMOST or WS_EX_TOOLWINDOW or WS_EX_NOACTIVATE
    mov     [rbx].ACTOR.window, rax
    test    rax, rax
    jz      done
    WINCALL paintActor, rbx
done:
    add     rsp, 20h
    pop     rbx
    ret
createActor ENDP


; ----------------------------------------------------------------------------
; paintActor - draw something, and hand the picture to Windows
;
; Windows keeps its own copy, so this is only needed when the picture changes,
; and not when something passes in front of it.
;
; Inputs:  rcx = address of an ACTOR
; Output:  rax = 0 if it failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and what the actor shows
; ----------------------------------------------------------------------------
paintActor PROC FRAME
    push    rbx
    .pushreg rbx
    ; UpdateLayeredWindow takes 9 arguments, so five go on the stack:
    ; 20h of shadow space + 5 * 8 = 48h. With the push, 50h keeps rsp a
    ; multiple of 16.
    sub     rsp, 50h
    .allocstack 50h
    .endprolog
    mov     rbx, rcx                    ; rbx = the actor

    mov     rdx, [rbx].ACTOR.sprite
    mov     [rbx].ACTOR.shownSprite, rdx
    mov     r8d, [rbx].ACTOR.facingLeft
    mov     [rbx].ACTOR.shownFacing, r8d
    WINCALL clearPicture, pixels
    mov     r8d, [rbx].ACTOR.facingLeft
    WINCALL drawSprite, pixels, [rbx].ACTOR.sprite, r8, 0

    ; A hat on the raccoon, or stars on the sign.
    cmp     [rbx].ACTOR.top, 0
    je      nothingOnTop
    mov     r8d, [rbx].ACTOR.facingLeft
    mov     r9d, [rbx].ACTOR.topDrop
    WINCALL drawSprite, pixels, [rbx].ACTOR.top, r8, r9
nothingOnTop:
    cmp     [rbx].ACTOR.text, 0
    je      noText
    WINCALL drawText, pixels, [rbx].ACTOR.text
noText:

    mov     eax, [rbx].ACTOR.x
    mov     [rbx].ACTOR.shownX, eax
    mov     eax, [rbx].ACTOR.y
    sar     eax, PIXEL_SHIFT
    mov     [rbx].ACTOR.shownY, eax

    ; This also gives the window its position and size.
    ; Arguments past the fourth cannot use ADDR, so load those first.
    mov     rax, canvas
    lea     r10, pictureStart
    lea     r11, blending
    WINCALL UpdateLayeredWindow, [rbx].ACTOR.window, 0, ADDR [rbx].ACTOR.shownX, ADDR pictureSize, rax, r10, 0, r11, ULW_ALPHA
    add     rsp, 50h
    pop     rbx
    ret
paintActor ENDP


; ----------------------------------------------------------------------------
; showActor - make something's window match what it should be
;
; Does as little as possible: paint it if it looks different, only move it if
; it looks the same, and do nothing if nothing changed.
;
; Inputs:  rcx = address of an ACTOR
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and what it shows
; ----------------------------------------------------------------------------
showActor PROC FRAME
    sub     rsp, 48h                    ; 9 arguments again, as in paintActor
    .allocstack 48h
    .endprolog

    mov     rax, [rcx].ACTOR.sprite
    cmp     rax, [rcx].ACTOR.shownSprite
    jne     repaint
    mov     eax, [rcx].ACTOR.facingLeft
    cmp     eax, [rcx].ACTOR.shownFacing
    jne     repaint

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
    jmp     done
repaint:
    call    paintActor
done:
    add     rsp, 48h
    ret
showActor ENDP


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
    cmp     edx, WM_MOUSEACTIVATE
    je      stayBehind
    ; The numbers from WM_MOUSEMOVE to WM_RBUTTONUP are all about the mouse. Take
    ; away the first, and one comparison finds them all. Smaller ones have become
    ; negative, and ja sees those as huge.
    lea     eax, [rdx - WM_MOUSEMOVE]
    cmp     eax, WM_RBUTTONUP - WM_MOUSEMOVE
    jbe     touched
    cmp     edx, WM_CAPTURECHANGED      ; and this one is about a hand that lets go
    je      touched

    ; Not a message we care about, so let Windows do the usual thing. The
    ; arguments are still in the registers they arrived in, so there is nothing
    ; to load.
    WINCALL DefWindowProcA
    add     rsp, 28h
    ret

stayBehind:
    ; Windows is about to bring whatever was clicked to the front. There, the
    ; raccoon would hide the countdown. Click it, but leave it where it is.
    mov     eax, MA_NOACTIVATE
    add     rsp, 28h
    ret

touched:
    call    touchPet                    ; the arguments are still in place
    xor     eax, eax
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
