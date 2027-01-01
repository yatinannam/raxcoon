; ============================================================================
; flood.asm - somebody left the tap on, in the fifth night
;
; The flood is a floor that rises. Everybody asks floorUnder where the ground is,
; and the answer is wherever they would float. So nobody needs to know about
; water, except for the raccoon, which swims.
;
; The water you see is one window of our own, in front of everything. It is mostly
; see-through, and clicks go through it, too.
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN box:ACTOR                        ; in box.asm
EXTERN gameState:DWORD                  ; in game.asm
EXTERN propProc:PROC
EXTERN nightRules:DWORD                 ; in nights.asm
EXTERN floorY:DWORD                     ; in physics.asm
EXTERN pet:ACTOR
EXTERN screenInfo:MONITORINFO
EXTERN blending:BYTE                    ; in window.asm
EXTERN openWindow:PROC

DRY_STEPS       EQU 3 * 60              ; how long it takes the water to get here

; The water rises and falls in parts of the screen and not in pixels, so that the
; night is as hard on a large screen as on a small one. These are 65536ths of its
; height, per step.
RISING          EQU 8                   ; that is 42 percent at the end of the round
DRAINING        EQU 300                 ; and it is all gone in a second and a half

; Water is drawn in blocks of 2 by 2 pixels, like everything here. The waves repeat
; after 32 blocks. So they can move to the left by 64 pixels and then begin again,
; and nobody notices.
WAVE            EQU 32
WAVE_SIZE       EQU WAVE * 2
WAVE_ROOM       EQU 8                   ; pixels above the surface, for the waves
WAVE_STEPS      EQU 4                   ; they move by one block every so many steps

; Colours, with how strong they are in front. The other three parts have to be
; multiplied by that already, as in sprites.asm.
FOAM            EQU 0E6D2DEE6h
LIGHT           EQU 0B463869Bh
WATER           EQU 08C214263h

.const

seaName         DB "RaxcoonSea", 0

; How many blocks the surface is below its highest point, all along one wave.
crest           DB 3, 3, 3, 3, 3, 2, 2, 2, 1, 1, 0, 0, 0, 1, 1, 2
                DB 3, 3, 3, 3, 2, 2, 2, 1, 1, 1, 2, 2, 2, 3, 3, 3
.ERRNZ ($ - crest) - WAVE

.data?

PUBLIC seaDepth, seaPixels

ALIGN 8
seaWindow       QWORD ?
seaCanvas       QWORD ?                 ; its drawing surface, only during a flood
seaPicture      QWORD ?                 ; and the picture on that
seaPixels       QWORD ?                 ; address of its first pixel
seaInfo         BITMAPINFOHEADER <>
seaDepth        DWORD ?                 ; fixed point, like heights. 0 when it is dry
seaDeepest      DWORD ?                 ; where the picture ends
screenHeight    DWORD ?                 ; pixels, without the taskbar
dryLeft         DWORD ?                 ; steps until the water comes
waveTime        DWORD ?                 ; steps. Says how far the waves have moved
shownDepth      DWORD ?                 ; pixels. What the window shows, or 0
shownWave       DWORD ?
seaX            DWORD ?                 ; the place of the window on the screen,
seaY            DWORD ?
seaWidth        DWORD ?                 ; its size,
seaHeight       DWORD ?
seaFrom         DWORD ?                 ; and the place in the picture it shows
seaFromY        DWORD ?                 ; always 0

.code

; ----------------------------------------------------------------------------
; createFlood - prepare the window of the water, but do not show it yet
;
; Inputs:  none
; Output:  rax = 0 if it failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, seaWindow
; ----------------------------------------------------------------------------
createFlood PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    ; "Transparent" is about the mouse here, and not about looks. Windows acts as if
    ; this window was not there. And so does lookAt, or the raccoon would think that
    ; the whole desktop is covered.
    WINCALL openWindow, ADDR seaName, ADDR propProc, WS_EX_LAYERED or WS_EX_TRANSPARENT or WS_EX_TOPMOST or WS_EX_TOOLWINDOW or WS_EX_NOACTIVATE
    mov     seaWindow, rax
    add     rsp, 28h
    ret
createFlood ENDP


; ----------------------------------------------------------------------------
; floorUnder - how far down can this one go?
;
; Inputs:  rcx = address of an ACTOR
; Output:  eax = its y when it stands on the floor, or floats above it
; Changes: flags. Nothing else, and physicsStep counts on that
; ----------------------------------------------------------------------------
floorUnder PROC
    mov     eax, [rcx].ACTOR.sinks
    shl     eax, PIXEL_SHIFT
    sub     eax, seaDepth               ; below zero: that much too deep to stand
    jl      afloat
    xor     eax, eax
afloat:
    add     eax, floorY
    ret
floorUnder ENDP


; ----------------------------------------------------------------------------
; openFlood - paint the water, if it is that kind of night
;
; Inputs:  nightRules, screenInfo
; Output:  the data above
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
openFlood PROC FRAME
    sub     rsp, 38h                    ; CreateDIBSection takes 6 arguments
    .allocstack 38h
    .endprolog
    call    closeFlood                  ; the water of the last round
    test    nightRules, FLOOD
    jz      done

    ; The picture is one wave wider than the screen, and half as high.
    mov     eax, screenInfo.workRight
    sub     eax, screenInfo.workLeft
    mov     seaWidth, eax
    add     eax, WAVE_SIZE
    mov     seaInfo.biWidth, eax
    mov     eax, screenInfo.workBottom
    sub     eax, screenInfo.workTop
    mov     screenHeight, eax
    shr     eax, 1
    lea     ecx, [rax - WAVE_ROOM]
    shl     ecx, PIXEL_SHIFT
    mov     seaDeepest, ecx
    neg     eax                         ; the top row first. See pictureInfo
    mov     seaInfo.biHeight, eax
    mov     seaInfo.biSize, SIZEOF BITMAPINFOHEADER
    mov     seaInfo.biPlanes, 1
    mov     seaInfo.biBitCount, 32

    ; This one is large, so it does not stay for longer than a round.
    WINCALL CreateCompatibleDC, 0
    mov     seaCanvas, rax
    test    rax, rax
    jz      noWater
    WINCALL CreateDIBSection, 0, ADDR seaInfo, DIB_RGB_COLORS, ADDR seaPixels, 0, 0
    mov     seaPicture, rax
    test    rax, rax
    jz      noWater
    WINCALL SelectObject, seaCanvas, rax
    call    paintFlood
    mov     dryLeft, DRY_STEPS
    mov     waveTime, 0
    jmp     done

noWater:
    ; Water that nobody can see would not be fair.
    and     nightRules, NOT FLOOD
    call    closeFlood
done:
    add     rsp, 38h
    ret
openFlood ENDP


; ----------------------------------------------------------------------------
; paintFlood - draw the whole sea, once
;
; Inputs:  seaInfo, seaPixels
; Output:  the picture
; Changes: rax, rcx, rdx, r8 to r11, flags
; ----------------------------------------------------------------------------
paintFlood PROC FRAME
    push    rdi
    .pushreg rdi
    .endprolog
    mov     rdi, seaPixels              ; rdi = where the next pixel goes
    xor     r8d, r8d                    ; r8d = the row
nextRow:
    xor     r9d, r9d                    ; r9d = the column
nextColumn:
    mov     r10d, r8d
    shr     r10d, 1                     ; r10d = the row, in blocks
    mov     r11d, r9d
    shr     r11d, 1                     ; r11d = the column, in blocks

    ; How far below the surface is that?
    mov     eax, r11d
    and     eax, WAVE - 1
    lea     rdx, crest
    movzx   ecx, byte ptr [rdx + rax]
    mov     edx, r10d
    xor     eax, eax                    ; nothing at all, above the surface
    sub     edx, ecx                    ; edx = blocks below it
    js      paint
    mov     eax, FOAM                   ; mov leaves the flags alone
    jz      paint
    mov     eax, LIGHT
    cmp     edx, 1
    je      paint

    ; Further down, a short line of light in every eighth row. Each is further to
    ; the left than the one above, or they would look like a ladder.
    test    r10d, 7
    jnz     plain
    lea     ecx, [r10 + r10 * 4]
    add     ecx, r11d
    and     ecx, WAVE - 1
    cmp     ecx, 5
    jb      paint
plain:
    mov     eax, WATER
paint:
    stosd                               ; write eax to [rdi], and move rdi on by 4
    inc     r9d
    cmp     r9d, seaInfo.biWidth
    jb      nextColumn
    inc     r8d
    mov     eax, r8d
    add     eax, seaInfo.biHeight       ; that one is negative
    jnz     nextRow
    pop     rdi
    ret
paintFlood ENDP


; ----------------------------------------------------------------------------
; updateFlood - let the water rise, or run out
;
; Call this before anything moves, because it decides where the floor is.
;
; Inputs:  ecx = steps taken
; Output:  seaDepth
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and the data above
; ----------------------------------------------------------------------------
updateFlood PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    cmp     seaCanvas, 0
    je      done                        ; the other nights are dry
    add     waveTime, ecx
    cmp     gameState, PLAYING
    jne     plugPulled

    mov     eax, dryLeft
    sub     eax, ecx
    mov     dryLeft, eax
    jns     done
    mov     dryLeft, 0
    neg     eax                         ; eax = the steps that were not dry

    imul    eax, screenHeight
    imul    eax, eax, RISING
    add     eax, seaDepth
    cmp     eax, seaDeepest
    cmovg   eax, seaDeepest
    mov     seaDepth, eax
    jmp     show

plugPulled:
    imul    eax, ecx, DRAINING
    imul    eax, screenHeight
    sub     seaDepth, eax
    jg      show
    call    closeFlood
    jmp     done
show:
    call    showFlood
done:
    add     rsp, 28h
    ret
updateFlood ENDP


; ----------------------------------------------------------------------------
; showFlood - make the window of the sea match the water
;
; The picture is finished. This only chooses which part of it to show, and where.
;
; Inputs:  seaDepth, waveTime
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and the data above
; ----------------------------------------------------------------------------
showFlood PROC FRAME
    sub     rsp, 48h                    ; 9 arguments, as in paintActor
    .allocstack 48h
    .endprolog
    mov     eax, waveTime
    xor     edx, edx
    mov     ecx, WAVE_STEPS
    div     ecx
    and     eax, WAVE - 1
    add     eax, eax                    ; eax = how many pixels the waves have moved
    mov     edx, seaDepth
    sar     edx, PIXEL_SHIFT
    jz      done                        ; not even a puddle
    cmp     eax, shownWave
    jne     changed
    cmp     edx, shownDepth
    je      done
changed:
    mov     shownWave, eax
    mov     seaFrom, eax
    add     edx, WAVE_ROOM
    mov     seaHeight, edx
    mov     eax, screenInfo.workBottom  ; the taskbar stays dry
    sub     eax, edx
    mov     seaY, eax
    mov     eax, screenInfo.workLeft
    mov     seaX, eax

    mov     rax, seaCanvas
    lea     r10, seaFrom
    lea     r11, blending
    WINCALL UpdateLayeredWindow, seaWindow, 0, ADDR seaX, ADDR seaWidth, rax, r10, 0, r11, ULW_ALPHA

    ; Only now, or it would flash up with the water of the last flood.
    mov     eax, shownDepth
    mov     edx, seaHeight
    sub     edx, WAVE_ROOM
    mov     shownDepth, edx
    test    eax, eax
    jnz     done
    WINCALL ShowWindow, seaWindow, SW_SHOWNOACTIVATE
done:
    add     rsp, 48h
    ret
showFlood ENDP


; ----------------------------------------------------------------------------
; closeFlood - no more water, and no more picture of it
;
; Inputs:  none
; Output:  seaDepth, pet, box
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and the data above
; ----------------------------------------------------------------------------
closeFlood PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     seaDepth, 0
    WINCALL letFall, ADDR pet
    cmp     box.here, 0
    je      noBox
    WINCALL letFall, ADDR box
noBox:

    cmp     shownDepth, 0
    je      hidden
    mov     shownDepth, 0
    WINCALL ShowWindow, seaWindow, SW_HIDE
hidden:
    ; A picture cannot go while it is on a drawing surface. So that goes first.
    cmp     seaCanvas, 0
    je      done
    WINCALL DeleteDC, seaCanvas
    mov     seaCanvas, 0
    cmp     seaPicture, 0
    je      done
    WINCALL DeleteObject, seaPicture
    mov     seaPicture, 0
    mov     seaPixels, 0
done:
    add     rsp, 28h
    ret
closeFlood ENDP


; ----------------------------------------------------------------------------
; letFall - whoever was floating is in the air now
;
; Inputs:  rcx = address of an ACTOR
; Output:  the actor
; Changes: rax, flags
; ----------------------------------------------------------------------------
letFall PROC
    cmp     [rcx].ACTOR.resting, 0
    je      done
    cmp     [rcx].ACTOR.standingOn, 0
    jne     done                        ; on a window, and that is still there
    mov     eax, [rcx].ACTOR.y
    cmp     eax, floorY
    jge     done
    mov     [rcx].ACTOR.speed, 0
    mov     [rcx].ACTOR.resting, 0
done:
    ret
letFall ENDP

END
