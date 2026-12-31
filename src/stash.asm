; ============================================================================
; stash.asm - the doughnuts it has won, in a pile next to its bed
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN propProc:PROC                    ; in game.asm
EXTERN floorY:DWORD                     ; in physics.asm
EXTERN pet:ACTOR
EXTERN screenInfo:MONITORINFO
EXTERN spritePile1:BYTE                 ; in sprites.asm
EXTERN spritePile2:BYTE
EXTERN spritePile3:BYTE
EXTERN createActor:PROC                 ; in window.asm
EXTERN showActor:PROC

.const

stashName       DB "RaxcoonStash", 0

.data?

PUBLIC stash, stashed

ALIGN 8
stash           ACTOR <>
stashed         DWORD ?                 ; how many doughnuts it has won so far

.code

; ----------------------------------------------------------------------------
; createStash - prepare the pile, but do not show it yet
;
; Inputs:  none
; Output:  rax = 0 if it failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, stash
; ----------------------------------------------------------------------------
createStash PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    WINCALL createActor, ADDR stash, ADDR stashName, ADDR propProc, ADDR spritePile1
    add     rsp, 28h
    ret
createStash ENDP


; ----------------------------------------------------------------------------
; showStash - pile everything up next to the raccoon, which is in its corner
;
; Inputs:  stashed, pet
; Output:  stash
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
showStash PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    cmp     stashed, 0
    je      done                        ; nothing to be proud of yet

    ; The pictures show 1, 3 and 6. After that, it eats the rest.
    lea     rax, spritePile1
    lea     rcx, spritePile2
    lea     rdx, spritePile3
    cmp     stashed, 3
    cmovge  rax, rcx
    cmp     stashed, 6
    cmovge  rax, rdx
    mov     stash.sprite, rax

    ; On the side of the raccoon that has room.
    mov     eax, pet.x
    lea     ecx, [rax + PET_SIZE]
    sub     eax, PET_SIZE
    cmp     eax, screenInfo.workLeft
    cmovl   eax, ecx
    mov     stash.x, eax
    mov     eax, floorY
    mov     stash.y, eax
    mov     stash.here, 1
    WINCALL showActor, ADDR stash       ; move it before showing it
    WINCALL ShowWindow, stash.window, SW_SHOWNOACTIVATE
done:
    add     rsp, 28h
    ret
showStash ENDP


; ----------------------------------------------------------------------------
; hideStash - put it away before somebody trips over it
;
; Inputs:  none
; Output:  stash
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
hideStash PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     stash.here, 0
    WINCALL ShowWindow, stash.window, SW_HIDE
    add     rsp, 28h
    ret
hideStash ENDP

END
