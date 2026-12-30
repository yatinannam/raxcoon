; ============================================================================
; game.asm - Trash Night: one raccoon, one snack, one bin, 60 seconds
;
; The raccoon walks by itself and nobody can steer it. The player moves windows
; and the box around it. Get the snack to the bin before the time is up.
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN box:ACTOR                        ; in box.asm
EXTERN boxHeld:DWORD
EXTERN bringBox:PROC
EXTERN headDrop:DWORD                   ; in brain.asm
EXTERN petState:DWORD
EXTERN now:QWORD                        ; in clock.asm
EXTERN floorY:DWORD                     ; in physics.asm
EXTERN keepOnScreen:PROC
EXTERN pet:ACTOR
EXTERN screenInfo:MONITORINFO
EXTERN spriteBin:BYTE                   ; in sprites.asm
EXTERN spriteSnack:BYTE
EXTERN playSound:PROC                   ; in sound.asm
EXTERN createActor:PROC                 ; in window.asm
EXTERN showActor:PROC

; Everything here is counted in steps, 60 to a second. These numbers decide
; whether the game is fun, so expect them to change.
ROUND_STEPS     EQU 60 * 60             ; a round lasts a minute
RESULT_STEPS    EQU 4 * 60              ; how long the sign says YAY or AWW
SIT_STEPS       EQU 2 * 60              ; how long a raccoon sits on a box
BORED_STEPS     EQU 3 * 60              ; before it wants a box again by itself
WALK_SPEED      EQU 2                   ; pixels per step
REACH           EQU 40                  ; pixels. Closer than this is touching
BIN_MARGIN      EQU 32                  ; from the bin to the side of the screen

.const

PUBLIC awwText, yayText

snackName       DB "RaxcoonSnack", 0
binName         DB "RaxcoonBin", 0

; What the sign can say: how many letters, then their numbers in the font in
; sprites.asm. 0 to 9 are the digits, 10 is A, 11 is W and 12 is Y.
yayText         DB 3, 12, 10, 12
awwText         DB 3, 10, 11, 11

.data?

PUBLIC bin, boredLeft, gameState, hasSnack, randomState, sitLeft, snack

ALIGN 8
snack           ACTOR <>
bin             ACTOR <>
gameState       DWORD ?                 ; NO_ROUND, PLAYING or ROUND_OVER
stepsLeft       DWORD ?                 ; until this round, or its result, ends
hasSnack        DWORD ?                 ; 1 while the raccoon carries the snack
sitLeft         DWORD ?                 ; steps until it leaves the box
boredLeft       DWORD ?                 ; steps until it wants a box again
shownSeconds    DWORD ?                 ; what the sign says now
randomState     DWORD ?
signText        BYTE 4 DUP (?)          ; like yayText, but for the countdown

.code

; ----------------------------------------------------------------------------
; createGame - prepare the snack and the bin, but do not show them yet
;
; Inputs:  none
; Output:  rax = 0 if it failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, snack, bin
; ----------------------------------------------------------------------------
createGame PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    WINCALL createActor, ADDR snack, ADDR snackName, ADDR propProc, ADDR spriteSnack
    test    rax, rax
    jz      done
    WINCALL createActor, ADDR bin, ADDR binName, ADDR propProc, ADDR spriteBin
done:
    add     rsp, 28h
    ret
createGame ENDP


; ----------------------------------------------------------------------------
; startRound - put out a snack and the bin, and start the clock
;
; Choosing Play during a round starts a new one.
;
; Inputs:  none
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and the data above
; ----------------------------------------------------------------------------
startRound PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    mov     gameState, PLAYING
    mov     stepsLeft, ROUND_STEPS
    mov     hasSnack, 0
    mov     sitLeft, SIT_STEPS
    mov     boredLeft, 0
    mov     shownSeconds, -1            ; so that the sign gets painted

    ; The time when someone first presses Play is as good as rolling dice.
    cmp     randomState, 0
    jne     seeded
    mov     eax, dword ptr now
    or      eax, 1                      ; it must never be 0. See nextRandom
    mov     randomState, eax
seeded:

    ; The snack hangs anywhere from side to side, in the upper half.
    mov     ecx, screenInfo.workRight
    sub     ecx, screenInfo.workLeft
    sub     ecx, PET_SIZE
    call    nextRandom
    add     eax, screenInfo.workLeft
    mov     snack.x, eax
    mov     ecx, screenInfo.workBottom
    sub     ecx, screenInfo.workTop
    shr     ecx, 1
    sub     ecx, PET_SIZE
    call    nextRandom
    add     eax, screenInfo.workTop
    add     eax, PET_SIZE               ; leave room for a raccoon
    shl     eax, PIXEL_SHIFT
    mov     snack.y, eax

    ; The bin stands on the other side of the screen.
    mov     eax, screenInfo.workLeft
    add     eax, screenInfo.workRight
    sar     eax, 1
    sub     eax, PET_SIZE / 2           ; x of something exactly in the middle
    mov     ecx, screenInfo.workLeft
    add     ecx, BIN_MARGIN
    mov     edx, screenInfo.workRight
    sub     edx, BIN_MARGIN + PET_SIZE
    cmp     snack.x, eax
    cmovl   ecx, edx                    ; the snack is on the left
    mov     bin.x, ecx
    mov     eax, floorY
    mov     bin.y, eax

    call    showSeconds
    WINCALL showActor, ADDR snack
    WINCALL ShowWindow, snack.window, SW_SHOWNOACTIVATE
    WINCALL showActor, ADDR bin
    WINCALL ShowWindow, bin.window, SW_SHOWNOACTIVATE

    ; There is always a box during a round, even with windows open.
    cmp     box.here, 0
    jne     boxIsHere
    call    bringBox
boxIsHere:
    mov     ecx, SOUND_PLAY
    call    playSound
    add     rsp, 28h
    ret
startRound ENDP


; ----------------------------------------------------------------------------
; nextRandom - a number nobody expects
;
; This is called xorshift. It stirs a number with itself, and gives the same
; surprising sequence every time it starts from the same place. That makes it
; easy to test. Starting from 0 it would give 0 for ever.
;
; Inputs:  ecx = a limit, more than 0
; Output:  eax = a number from 0 up to, but not including, the limit
; Changes: rdx, flags, randomState
; ----------------------------------------------------------------------------
nextRandom PROC
    mov     eax, randomState
    mov     edx, eax
    shl     edx, 13
    xor     eax, edx
    mov     edx, eax
    shr     edx, 17
    xor     eax, edx
    mov     edx, eax
    shl     edx, 5
    xor     eax, edx
    mov     randomState, eax
    xor     edx, edx
    div     ecx
    mov     eax, edx                    ; the remainder is always below the limit
    ret
nextRandom ENDP


; ----------------------------------------------------------------------------
; walkPet - let the raccoon walk, if that is what it is doing
;
; This only changes x. If that takes it past the edge of a window, updateActor
; notices that there is nothing under its feet.
;
; Inputs:  ecx = steps to take, petState
; Output:  pet
; Changes: rax, rcx, rdx, r8, flags, sitLeft, boredLeft
; ----------------------------------------------------------------------------
walkPet PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    cmp     gameState, PLAYING
    jne     done                        ; between rounds, it has all the time

    ; It is a box. It has to sit on it for a while. This is what makes the box
    ; an elevator: it stays for as long as the player holds the box, and two
    ; seconds longer.
    cmp     petState, IS_SITTING
    jne     notSitting
    cmp     boxHeld, 0
    je      sitting
    mov     sitLeft, SIT_STEPS
    jmp     done
notSitting:
    mov     sitLeft, SIT_STEPS
    sub     boredLeft, ecx
    jns     maybeWalk
    mov     boredLeft, 0
    jmp     maybeWalk
sitting:
    sub     sitLeft, ecx
    jg      done
    mov     boredLeft, BORED_STEPS      ; brain.asm takes it from here
    jmp     done

maybeWalk:
    cmp     petState, IS_WALKING
    jne     done                        ; falling, or getting over it
    imul    eax, ecx, WALK_SPEED

    ; YOUR TURN
    ; Make the raccoon run once it has the snack.
    ;   1. Compare hasSnack with 0. If they are equal, jump to a new label just
    ;      after this comment.
    ;   2. If not, double eax. Adding it to itself is one way.
    ; Is the game more fun now, or less? You decide. It is your game.

    cmp     pet.facingLeft, 0
    je      goRight
    neg     eax
goRight:
    add     pet.x, eax
    mov     edx, pet.x                  ; where it wants to be
    WINCALL keepOnScreen, ADDR pet      ; leaves edx alone
    cmp     pet.x, edx
    je      done
    xor     pet.facingLeft, 1           ; met the side of the screen: turn around
done:
    add     rsp, 28h
    ret
walkPet ENDP


; ----------------------------------------------------------------------------
; updateGame - count down, and see who has the snack
;
; Inputs:  ecx = steps taken
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and the data above
; ----------------------------------------------------------------------------
updateGame PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    cmp     gameState, NO_ROUND
    je      done
    mov     eax, floorY                 ; the taskbar may have moved
    mov     bin.y, eax
    sub     stepsLeft, ecx
    cmp     gameState, ROUND_OVER
    je      showResult

    cmp     stepsLeft, 0
    jle     lost
    call    showSeconds

    cmp     hasSnack, 0
    jne     carrying
    WINCALL isNear, ADDR pet, ADDR snack
    test    eax, eax
    jz      show
    mov     hasSnack, 1
    mov     ecx, SOUND_GRAB
    call    playSound
carrying:
    ; It balances the snack on its head. Both hands are busy scheming.
    mov     eax, pet.x
    mov     snack.x, eax
    mov     eax, headDrop               ; some poses are lower than others
    sub     eax, PET_SIZE - 8
    shl     eax, PIXEL_SHIFT
    add     eax, pet.y
    mov     snack.y, eax
    WINCALL isNear, ADDR pet, ADDR bin
    test    eax, eax
    jnz     won
show:
    WINCALL showActor, ADDR snack
    WINCALL showActor, ADDR bin
    jmp     done

won:
    WINCALL ShowWindow, snack.window, SW_HIDE   ; in the bin it goes
    lea     rax, yayText
    mov     ecx, SOUND_YAY
    jmp     roundOver
lost:
    lea     rax, awwText
    mov     ecx, SOUND_AWW
roundOver:
    mov     bin.text, rax
    mov     bin.shownSprite, 0          ; paint the sign again
    mov     gameState, ROUND_OVER
    mov     stepsLeft, RESULT_STEPS
    call    playSound
showResult:
    WINCALL showActor, ADDR bin
    cmp     stepsLeft, 0
    jg      done

    ; Clean up. Raccoons never do.
    mov     gameState, NO_ROUND
    mov     boredLeft, 0
    WINCALL ShowWindow, snack.window, SW_HIDE
    WINCALL ShowWindow, bin.window, SW_HIDE
done:
    add     rsp, 28h
    ret
updateGame ENDP


; ----------------------------------------------------------------------------
; showSeconds - put the seconds that are left on the sign
;
; Inputs:  stepsLeft
; Output:  bin
; Changes: rax, rcx, rdx, flags, shownSeconds, signText
; ----------------------------------------------------------------------------
showSeconds PROC
    ; Round up, so that the sign never says 0 while there is time left.
    mov     eax, stepsLeft
    add     eax, 59
    xor     edx, edx
    mov     ecx, 60
    div     ecx
    cmp     eax, shownSeconds
    je      same                        ; painting it again would change nothing
    mov     shownSeconds, eax

    ; Dividing by 10 splits a number into its two digits.
    xor     edx, edx
    mov     ecx, 10
    div     ecx
    mov     signText, 2
    mov     signText + 1, al
    mov     signText + 2, dl
    lea     rax, signText
    mov     bin.text, rax
    mov     bin.shownSprite, 0          ; paint the sign again
same:
    ret
showSeconds ENDP


; ----------------------------------------------------------------------------
; isNear - are these two touching?
;
; Inputs:  rcx, rdx = addresses of two ACTORs
; Output:  eax = 1 if they are, otherwise 0
; Changes: r8, r9, flags
; ----------------------------------------------------------------------------
isNear PROC
    xor     eax, eax
    ; One comparison for both directions, as in followSurface.
    mov     r8d, [rcx].ACTOR.x
    sub     r8d, [rdx].ACTOR.x
    add     r8d, REACH
    cmp     r8d, REACH * 2
    ja      apart
    mov     r8d, [rcx].ACTOR.y
    sar     r8d, PIXEL_SHIFT
    mov     r9d, [rdx].ACTOR.y
    sar     r9d, PIXEL_SHIFT
    sub     r8d, r9d
    add     r8d, REACH
    cmp     r8d, REACH * 2
    ja      apart
    inc     eax
apart:
    ret
isNear ENDP


; ----------------------------------------------------------------------------
; propProc - Windows calls this for messages sent to the snack or the bin
;
; Inputs:  rcx = window handle, edx = message, r8 = wParam, r9 = lParam
; Output:  rax = the answer
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
propProc PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    cmp     edx, WM_DESTROY
    je      destroyed
    WINCALL DefWindowProcA
    add     rsp, 28h
    ret
destroyed:
    WINCALL PostQuitMessage, 0
    xor     eax, eax
    add     rsp, 28h
    ret
propProc ENDP

END
