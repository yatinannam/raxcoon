; ============================================================================
; game.asm - Trash Night: one raccoon, some snacks, one bin, 60 seconds
;
; The raccoon walks by itself and nobody can steer it. The player moves windows
; and the box around it. Get the snacks to the bin before the time is up. Win,
; and the next night has another rule. See nights.asm. Between rounds, the same
; window shows the snack it is dreaming of. See touch.asm.
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN box:ACTOR                        ; in box.asm
EXTERN boxHeld:DWORD
EXTERN bringBox:PROC
EXTERN foldBox:PROC
EXTERN moveToward:PROC
EXTERN headDrop:DWORD                   ; in brain.asm
EXTERN isWalking:PROC
EXTERN petState:DWORD
EXTERN quietTime:DWORD
EXTERN now:QWORD                        ; in clock.asm
EXTERN floorUnder:PROC                  ; in flood.asm
EXTERN openFlood:PROC
EXTERN night:DWORD                      ; in nights.asm
EXTERN nextNight:PROC
EXTERN nightRules:DWORD
EXTERN powerUnderfoot:PROC
EXTERN snackDrop:DWORD
EXTERN snacksWanted:DWORD
EXTERN startNight:PROC
EXTERN floorY:DWORD                     ; in physics.asm
EXTERN keepOnScreen:PROC
EXTERN pet:ACTOR
EXTERN screenInfo:MONITORINFO
EXTERN closePortals:PROC                ; in portals.asm
EXTERN openPortals:PROC
EXTERN saveGame:PROC                    ; in save.asm
EXTERN spriteBin:BYTE                   ; in sprites.asm
EXTERN spriteSnack:BYTE
EXTERN spriteStars1:BYTE
EXTERN spriteStars2:BYTE
EXTERN spriteStars3:BYTE
EXTERN playSound:PROC                   ; in sound.asm
EXTERN hideStash:PROC                   ; in stash.asm
EXTERN showStash:PROC
EXTERN stashed:DWORD
EXTERN strollPet:PROC                   ; in stroll.asm
EXTERN dreamLeft:DWORD                  ; in touch.asm
EXTERN endDream:PROC
EXTERN startDream:PROC
EXTERN takeAway:PROC
EXTERN createActor:PROC                 ; in window.asm
EXTERN showActor:PROC
EXTERN __ImageBase:BYTE                 ; our first byte, see brain.asm

; Everything here is counted in steps, 60 to a second. These numbers decide
; whether the game is fun, so expect them to change.
ROUND_STEPS     EQU 60 * 60             ; a round lasts a minute
RESULT_STEPS    EQU 4 * 60              ; how long the bin stays after that
THREE_STARS     EQU 20 * 60             ; for so much time left at the end
TWO_STARS       EQU 10 * 60
SIT_STEPS       EQU 2 * 60              ; how long a raccoon sits on a box
BORED_STEPS     EQU 3 * 60              ; before it wants a box again by itself
MESSAGE_STEPS   EQU 90                  ; how long the sign says anything else
BELT_SPEED      EQU 4                   ; on top of that, on a wide window
SWIM_SPEED      EQU 1                   ; pixels per step. Raccoons can, but slowly
NAP_SOON        EQU 60                  ; steps it looks around before it naps
REACH           EQU 40                  ; pixels. Closer than this is touching
BIN_MARGIN      EQU 32                  ; from the bin to the side of the screen

.const

PUBLIC awwText, yayText

snackName       DB "RaxcoonSnack", 0
binName         DB "RaxcoonBin", 0

; What the sign can say: how many letters, then their numbers in the font.
yayText         DB 3, LETTER_Y, LETTER_A, LETTER_Y
awwText         DB 3, LETTER_A, LETTER_W, LETTER_W

; One, two and three stars, counted from the start of the program. See brain.asm.
ALIGN 4
starPictures    DD IMAGEREL spriteStars1, IMAGEREL spriteStars2, IMAGEREL spriteStars3

.data?

PUBLIC bin, boredLeft, flight, gameState, hasSnack, homeward, randomState
PUBLIC sitLeft, snack

ALIGN 8
snack           ACTOR <>
bin             ACTOR <>
gameState       DWORD ?                 ; NO_ROUND, PLAYING or ROUND_OVER
stepsLeft       DWORD ?                 ; until this round, or its result, ends
starsWon        QWORD ?                 ; their drawing. 0 when lost, or once shown
hasSnack        DWORD ?                 ; 1 while the raccoon carries the snack
snacksDone      DWORD ?                 ; how many are in the bin
homeward        DWORD ?                 ; 1 while it goes to a corner for a nap
flight          DWORD ?                 ; pixels to the side per step, in the air
messageLeft     DWORD ?                 ; steps until the countdown is back
sitLeft         DWORD ?                 ; steps until it leaves the box
boredLeft       DWORD ?                 ; steps until it wants a box again
shownSeconds    DWORD ?                 ; what the sign says now
randomState     DWORD ?
signText        BYTE 4 DUP (?)          ; like yayText, but it changes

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
    mov     bin.sinks, BIN_SINKS
    WINCALL createActor, ADDR bin, ADDR binName, ADDR propProc, ADDR spriteBin
done:
    add     rsp, 28h
    ret
createGame ENDP


; ----------------------------------------------------------------------------
; startRound - put out a snack, the bin and a new box, and start the clock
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
    xor     eax, eax
    mov     boredLeft, eax
    mov     snacksDone, eax
    mov     bin.top, rax                ; no stars yet,
    mov     starsWon, rax               ; and none left over from the last round
    mov     homeward, eax               ; whatever it had planned, it can wait
    call    takeAway                    ; no hands on the players, please
    call    startNight
    call    openFlood                   ; a dry floor, at least to begin with
    call    endDream                    ; this is real now
    call    hideStash
    call    seedRandom

    ; The bin stands on either side of the screen.
    mov     ecx, 2
    call    nextRandom
    mov     ecx, screenInfo.workLeft
    add     ecx, BIN_MARGIN
    mov     edx, screenInfo.workRight
    sub     edx, BIN_MARGIN + PET_SIZE
    test    eax, eax
    cmovnz  ecx, edx
    mov     bin.x, ecx
    mov     eax, floorY
    mov     bin.y, eax

    ; Say which night it is. People count from 1.
    mov     eax, night
    inc     eax
    mov     signText, 2
    mov     signText + 1, LETTER_N
    mov     signText + 2, al
    call    holdSign

    call    placeSnack
    WINCALL showActor, ADDR snack
    WINCALL ShowWindow, snack.window, SW_SHOWNOACTIVATE
    WINCALL showActor, ADDR bin
    WINCALL ShowWindow, bin.window, SW_SHOWNOACTIVATE

    call    openPortals                 ; if it is that kind of night
    call    bringBox                    ; a dry one, even with windows open
    mov     ecx, SOUND_PLAY
    call    playSound
    add     rsp, 28h
    ret
startRound ENDP


; ----------------------------------------------------------------------------
; placeSnack - hang a snack somewhere in the upper half, far from the bin
;
; Inputs:  bin
; Output:  snack
; Changes: rax, rcx, rdx, r8, flags, randomState, hasSnack, snackDrop
; ----------------------------------------------------------------------------
placeSnack PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    xor     eax, eax
    mov     hasSnack, eax
    mov     snackDrop, eax

    ; Anywhere in the left half, and if the bin is there, move over to the right.
    mov     ecx, screenInfo.workRight
    sub     ecx, screenInfo.workLeft
    sub     ecx, PET_SIZE
    shr     ecx, 1                      ; ecx = half the way across
    call    nextRandom
    add     eax, screenInfo.workLeft
    lea     r8d, [rax + rcx]            ; r8d = the same place in the other half
    add     ecx, screenInfo.workLeft
    cmp     bin.x, ecx
    cmovl   eax, r8d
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
    add     rsp, 28h
    ret
placeSnack ENDP


; ----------------------------------------------------------------------------
; seedRandom - roll the dice for the first time
;
; The time when someone first presses Play, or picks up the raccoon, is as good
; as any dice.
;
; Inputs:  now
; Output:  randomState
; Changes: rax, flags
; ----------------------------------------------------------------------------
seedRandom PROC
    cmp     randomState, 0
    jne     seeded
    mov     eax, dword ptr now
    or      eax, 1                      ; it must never be 0. See below
    mov     randomState, eax
seeded:
    ret
seedRandom ENDP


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
; walkPet - move the raccoon to the side, on its feet or in the air
;
; This only changes x. If that takes it past the edge of a window, updateActor
; notices that there is nothing under its feet.
;
; Inputs:  ecx = steps to take, petState
; Output:  pet
; Changes: rax, rcx, rdx, r8 to r11, flags, and what it is up to
; ----------------------------------------------------------------------------
walkPet PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    mov     ebx, ecx                    ; ebx = steps to take

    cmp     homeward, 0
    jne     goHome
    cmp     gameState, PLAYING
    jne     atLeisure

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
    mov     ecx, flight
    cmp     pet.resting, 0
    je      move                        ; in the air it only keeps going
    call    isWalking
    imul    r9d, eax, WALK_SPEED        ; 0 while landing, or getting over it
    cmp     petState, IS_SWIMMING
    jne     onFoot
    mov     r9d, SWIM_SPEED
onFoot:
    call    powerUnderfoot
    mov     ecx, r9d                    ; ecx = pixels per step
    cmp     ecx, 0
    je      standing

    ; YOUR TURN
    ; Make the raccoon run once it has the snack.
    ;   1. Compare hasSnack with 0. If they are equal, jump to a new label just
    ;      after this comment.
    ;   2. If not, double ecx. Adding it to itself is one way.
    ; Is the game more fun now, or less? You decide. It is your game.

standing:
    xor     edx, edx                    ; edx = what is left if the window ends
    cmp     eax, BELT
    jne     noBelt
    add     ecx, BELT_SPEED
    mov     edx, ecx
noBelt:
    cmp     pet.facingLeft, 0
    je      goRight
    neg     ecx
    neg     edx
goRight:
    mov     flight, edx

move:
    imul    ecx, ebx
    add     pet.x, ecx
    mov     edx, pet.x                  ; where it wants to be
    WINCALL keepOnScreen, ADDR pet      ; leaves edx alone
    cmp     pet.x, edx
    je      done
    xor     pet.facingLeft, 1           ; met the side of the screen: turn around
    neg     flight
    jmp     done

goHome:
    ; The round is over. Go to the nearer side of the screen, and be asleep soon.
    mov     flight, 0
    call    isWalking
    test    eax, eax
    jz      done
    mov     edx, screenInfo.workLeft
    mov     r8d, screenInfo.workRight
    sub     r8d, PET_SIZE
    lea     eax, [rdx + r8]             ; twice the middle, to avoid dividing
    mov     ecx, pet.x
    lea     r9d, [rcx + rcx]
    cmp     r9d, eax
    cmovg   edx, r8d                    ; edx = where to go
    cmp     ecx, edx
    je      home
    setg    al
    movzx   eax, al
    mov     pet.facingLeft, eax
    lea     r8d, [rbx * WALK_SPEED]
    call    moveToward
    mov     pet.x, eax
    jmp     done
home:
    mov     homeward, 0
    mov     quietTime, SLEEP_AFTER - NAP_SOON
    call    showStash
    jmp     done

atLeisure:
    call    strollPet                   ; if it is on a walk
done:
    add     rsp, 20h
    pop     rbx
    ret
walkPet ENDP


; ----------------------------------------------------------------------------
; updateGame - count down, and see who has the snack, and who has won
;
; Call this after think, which knows whether the raccoon is swimming.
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
    sub     stepsLeft, ecx
    sub     messageLeft, ecx
    WINCALL floorUnder, ADDR bin        ; the taskbar may have moved, or the water
    mov     bin.y, eax
    cmp     gameState, ROUND_OVER
    je      showResult

    cmp     stepsLeft, 0
    jle     lost
    call    showSeconds

    ; Swimming takes all four paws. And a wet doughnut falls apart, so there has to
    ; be another one.
    cmp     petState, IS_SWIMMING
    jne     dry
    cmp     hasSnack, 0
    je      show
    call    placeSnack
    jmp     show
dry:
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
    call    overHead
    WINCALL isNear, ADDR pet, ADDR bin
    test    eax, eax
    jz      show

    ; In the bin it goes. Is that enough for tonight?
    inc     stashed

    ; YOUR TURN
    ; In the fifth night, pull the plug a little with every doughnut.
    ;   1. seaDepth is in flood.asm. Add EXTERN seaDepth:DWORD at the top.
    ;   2. Compare seaDepth with 40 * 65536, which is 40 pixels of water. If it is
    ;      less, jump to a new label just after this comment.
    ;   3. If not, take that away from seaDepth. "sub" can do this in one line.
    ; Is that too easy now? Then look for RISING in flood.asm, and make it worse.

    mov     eax, snacksDone
    inc     eax
    mov     snacksDone, eax
    cmp     eax, snacksWanted
    jge     won
    mov     signText, 3
    mov     signText + 1, al
    mov     signText + 2, SLASH
    mov     eax, snacksWanted
    mov     signText + 3, al
    call    holdSign
    call    placeSnack
    mov     ecx, SOUND_NAP              ; a doughnut among old paper
    call    playSound
show:
    WINCALL showActor, ADDR snack
    WINCALL showActor, ADDR bin
    jmp     done

won:
    ; A comparison leaves a 1 in the "carry" flag if the first number is smaller, and
    ; sbb takes that away, too. So each of these is one star less.
    mov     ecx, 3
    cmp     stepsLeft, THREE_STARS
    sbb     ecx, 0
    cmp     stepsLeft, TWO_STARS
    sbb     ecx, 0                      ; ecx = the stars
    lea     rdx, starPictures
    mov     eax, [rdx + rcx * 4 - 4]
    lea     rdx, __ImageBase
    add     rax, rdx
    mov     starsWon, rax
    call    nextNight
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
    mov     messageLeft, MESSAGE_STEPS
    mov     nightRules, 0
    mov     boredLeft, 0
    mov     homeward, 1
    call    playSound
    WINCALL ShowWindow, snack.window, SW_HIDE
    call    foldBox
    call    closePortals
    call    saveGame                    ; won or lost, the doughnuts count
showResult:
    ; First the YAY, and then how well that went.
    cmp     messageLeft, 0
    jg      sameSign
    mov     rax, starsWon
    test    rax, rax
    jz      sameSign                    ; shown already, or there was no YAY
    mov     starsWon, 0
    mov     bin.top, rax
    mov     bin.text, 0
    mov     bin.shownSprite, 0          ; paint the sign again
sameSign:
    WINCALL showActor, ADDR bin
    cmp     stepsLeft, 0
    jg      done

    ; Clean up. Raccoons never do.
    mov     gameState, NO_ROUND
    WINCALL ShowWindow, bin.window, SW_HIDE
    call    startDream                  ; and it is hungry again
done:
    add     rsp, 28h
    ret
updateGame ENDP


; ----------------------------------------------------------------------------
; overHead - put the snack, or the dream of one, right above its head
;
; Inputs:  pet, headDrop
; Output:  the snack's x and y
; Changes: rax, rcx, flags
; ----------------------------------------------------------------------------
overHead PROC
    mov     eax, pet.x
    mov     snack.x, eax
    mov     eax, headDrop               ; some poses are lower than others
    sub     eax, PET_SIZE - 8
    shl     eax, PIXEL_SHIFT
    add     eax, pet.y
    mov     ecx, screenInfo.workTop
    shl     ecx, PIXEL_SHIFT
    cmp     eax, ecx
    cmovl   eax, ecx                    ; the sky is the limit
    mov     snack.y, eax
    ret
overHead ENDP


; ----------------------------------------------------------------------------
; holdSign - let the sign say what is in signText, for a moment
;
; Inputs:  signText
; Output:  bin
; Changes: rax, messageLeft, shownSeconds
; ----------------------------------------------------------------------------
holdSign PROC
    lea     rax, signText
    mov     bin.text, rax
    mov     bin.shownSprite, 0          ; paint the sign again
    mov     messageLeft, MESSAGE_STEPS
    mov     shownSeconds, -1            ; and again when the countdown is back
    ret
holdSign ENDP


; ----------------------------------------------------------------------------
; showSeconds - put the seconds that are left on the sign
;
; Inputs:  stepsLeft, messageLeft
; Output:  bin
; Changes: rax, rcx, rdx, flags, shownSeconds, signText
; ----------------------------------------------------------------------------
showSeconds PROC
    cmp     messageLeft, 0
    jg      same                        ; it has something else to say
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
; Click a dream, and it comes true.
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
    cmp     edx, WM_MOUSEACTIVATE
    je      stayBehind
    cmp     edx, WM_LBUTTONUP
    jne     notForUs
    cmp     rcx, snack.window
    jne     notForUs                    ; the bin is not a button
    cmp     dreamLeft, 0
    je      notForUs                    ; and neither is a real doughnut
    call    startRound
    xor     eax, eax
    add     rsp, 28h
    ret
notForUs:
    WINCALL DefWindowProcA
    add     rsp, 28h
    ret
stayBehind:
    mov     eax, MA_NOACTIVATE          ; behind the water. See petProc
    add     rsp, 28h
    ret
destroyed:
    WINCALL PostQuitMessage, 0
    xor     eax, eax
    add     rsp, 28h
    ret
propProc ENDP

END
