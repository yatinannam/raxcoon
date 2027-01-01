; ============================================================================
; portals.asm - two holes in the desktop, for the fourth night
;
; Go into one, and come out of the other, exactly as fast. The player can drag
; both to anywhere. Nothing holds them up, and they do not mind.
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN followMouse:PROC                 ; in box.asm
EXTERN takeHold:PROC
EXTERN isNear:PROC                      ; in game.asm
EXTERN nightRules:DWORD                 ; in nights.asm
EXTERN floorY:DWORD                     ; in physics.asm
EXTERN pet:ACTOR
EXTERN screenInfo:MONITORINFO
EXTERN spritePortal1:BYTE               ; in sprites.asm
EXTERN spritePortal2:BYTE
EXTERN playSound:PROC                   ; in sound.asm
EXTERN createActor:PROC                 ; in window.asm
EXTERN showActor:PROC

HIGH_UP         EQU 240                 ; pixels from the floor to the second one

.const

; Windows wants a different name for every kind of window, even for twins.
portalName1     DB "RaxcoonPortal1", 0
portalName2     DB "RaxcoonPortal2", 0

.data?

PUBLIC portalHeld, portalPair

ALIGN 8
portalPair      ACTOR 2 DUP (<>)
secondPortal    EQU portalPair[SIZEOF ACTOR]
portalHeld      QWORD ?                 ; address of the one in the player's hand
insidePortal    DWORD ?                 ; 1 until the raccoon has left them both
swirl           DWORD ?                 ; steps. Says which picture it is time for

.code

; ----------------------------------------------------------------------------
; createPortals - prepare the holes, but do not show them yet
;
; Inputs:  none
; Output:  rax = 0 if it failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, portalPair
; ----------------------------------------------------------------------------
createPortals PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    WINCALL createActor, ADDR portalPair, ADDR portalName1, ADDR portalProc, ADDR spritePortal1
    test    rax, rax
    jz      done
    WINCALL createActor, ADDR secondPortal, ADDR portalName2, ADDR portalProc, ADDR spritePortal1
done:
    add     rsp, 28h
    ret
createPortals ENDP


; ----------------------------------------------------------------------------
; openPortals - tear two holes into the desktop, if it is that kind of night
;
; One is on the floor, where the raccoon will walk into it without any help. The
; other is on the other side, high up.
;
; Inputs:  nightRules
; Output:  portalPair
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
openPortals PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    call    closePortals                ; those of the last round
    test    nightRules, PORTALS
    jz      done

    mov     eax, screenInfo.workRight
    mov     ecx, screenInfo.workLeft
    sub     eax, ecx
    shr     eax, 2                      ; eax = a quarter of the way across
    lea     edx, [rcx + rax - PET_SIZE / 2]
    mov     portalPair.x, edx
    lea     eax, [rax + rax]
    add     edx, eax
    mov     secondPortal.x, edx
    mov     eax, floorY
    mov     portalPair.y, eax
    sub     eax, HIGH_UP SHL PIXEL_SHIFT
    mov     secondPortal.y, eax
    mov     portalPair.here, 1
    mov     secondPortal.here, 1

    WINCALL showActor, ADDR portalPair
    WINCALL ShowWindow, portalPair.window, SW_SHOWNOACTIVATE
    WINCALL showActor, ADDR secondPortal
    WINCALL ShowWindow, secondPortal.window, SW_SHOWNOACTIVATE
done:
    add     rsp, 28h
    ret
openPortals ENDP


; ----------------------------------------------------------------------------
; closePortals - no more holes, not even in the player's hand
;
; Inputs:  none
; Output:  portalPair, portalHeld
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
closePortals PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    cmp     portalPair.here, 0
    je      done
    mov     portalPair.here, 0
    mov     secondPortal.here, 0
    mov     insidePortal, 0
    WINCALL ShowWindow, portalPair.window, SW_HIDE
    WINCALL ShowWindow, secondPortal.window, SW_HIDE
    cmp     portalHeld, 0
    je      done
    mov     portalHeld, 0
    call    ReleaseCapture
done:
    add     rsp, 28h
    ret
closePortals ENDP


; ----------------------------------------------------------------------------
; updatePortals - swirl, follow the mouse, and swallow raccoons
;
; Call this after the raccoon has moved, but before think.
;
; Inputs:  ecx = steps taken
; Output:  pet
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, portalPair
; ----------------------------------------------------------------------------
updatePortals PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    cmp     portalPair.here, 0
    je      done

    ; Bit 3 of a counter is 0 for eight steps, then 1 for eight steps, and so on.
    add     swirl, ecx
    lea     rax, spritePortal1
    lea     rdx, spritePortal2
    test    swirl, 8
    cmovnz  rax, rdx
    mov     portalPair.sprite, rax
    mov     secondPortal.sprite, rax

    cmp     portalHeld, 0
    je      notHeld
    WINCALL followMouse, portalHeld, ANY_DISTANCE, BOX_TOP
notHeld:

    ; YOUR TURN
    ; Let the box fall through the holes, too.
    ;   1. Everything from here to "nothingNear" is about pet. Copy it, and in the
    ;      copy write box for pet. The labels and insidePortal need new names.
    ;   2. box lives in box.asm, so add EXTERN box:ACTOR at the top.
    ;   3. A box that is not here must not go anywhere: compare box.here with 0
    ;      first. And neither must a box that is held: that is boxHeld.
    ; Then put one hole above the other, drop the box in, and enjoy.

    lea     rbx, secondPortal           ; rbx = where it would come out
    WINCALL isNear, ADDR pet, ADDR portalPair
    test    eax, eax
    jnz     swallowed
    lea     rbx, portalPair
    WINCALL isNear, ADDR pet, ADDR secondPortal
    test    eax, eax
    jnz     swallowed
    mov     insidePortal, 0
    jmp     nothingNear
swallowed:
    ; It has just come out of this one. Going back at once would never end.
    cmp     insidePortal, 0
    jne     nothingNear
    mov     insidePortal, 1

    ; Only the place changes. It keeps its speed, and that is the whole magic.
    mov     eax, [rbx].ACTOR.x
    mov     pet.x, eax
    mov     eax, [rbx].ACTOR.y
    mov     pet.y, eax
    mov     pet.standingOn, 0
    mov     pet.resting, 0
    mov     ecx, SOUND_HOP
    call    playSound
nothingNear:
    WINCALL showActor, ADDR portalPair
    WINCALL showActor, ADDR secondPortal
done:
    add     rsp, 20h
    pop     rbx
    ret
updatePortals ENDP


; ----------------------------------------------------------------------------
; portalProc - Windows calls this for every message sent to one of the holes
;
; Inputs:  rcx = window handle, edx = message, r8 = wParam, r9 = lParam
; Output:  rax = the answer, usually 0 for a message we handled
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, portalHeld
; ----------------------------------------------------------------------------
portalProc PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    ; The same three as in boxProc, which says why.
    cmp     edx, WM_LBUTTONDOWN
    je      grabbed
    cmp     edx, WM_LBUTTONUP
    je      letGo
    cmp     edx, WM_CAPTURECHANGED
    je      dropped
    cmp     edx, WM_DESTROY
    je      destroyed
    cmp     edx, WM_MOUSEACTIVATE
    je      stayBehind
    WINCALL DefWindowProcA
    add     rsp, 28h
    ret

stayBehind:
    ; As in petProc. A hole in front of the raccoon would look like a sticker.
    mov     eax, MA_NOACTIVATE
    add     rsp, 28h
    ret

grabbed:
    lea     rax, portalPair
    lea     rdx, secondPortal
    cmp     rcx, [rax].ACTOR.window
    cmovne  rax, rdx
    mov     portalHeld, rax
    call    takeHold
    jmp     answered
letGo:
    WINCALL ReleaseCapture              ; and that sends WM_CAPTURECHANGED
    jmp     answered
dropped:
    mov     portalHeld, 0
    jmp     answered
destroyed:
    WINCALL PostQuitMessage, 0
answered:
    xor     eax, eax
    add     rsp, 28h
    ret
portalProc ENDP

END
