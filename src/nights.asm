; ============================================================================
; nights.asm - what is different every night
;
; A night is one line in a table: how many doughnuts, and which rules. Everybody
; else asks nightRules what is going on. Outside a round it is 0, and then a
; window is only a window.
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN box:ACTOR                        ; in box.asm
EXTERN boxHeld:DWORD
EXTERN flight:DWORD                     ; in game.asm
EXTERN snack:ACTOR
EXTERN floorY:DWORD                     ; in physics.asm
EXTERN pet:ACTOR
EXTERN screenInfo:MONITORINFO
EXTERN playSound:PROC                   ; in sound.asm
EXTERN spriteHatCaptain:BYTE            ; in sprites.asm
EXTERN spriteHatParty:BYTE
EXTERN spriteHatPropeller:BYTE
EXTERN spriteHatRain:BYTE
EXTERN spriteHatWizard:BYTE
EXTERN lookAt:PROC                      ; in world.asm
EXTERN surfaceCount:DWORD
EXTERN surfaces:SURFACE

; All speeds are in fixed point, per step. See physics.asm.
BOUNCE_LEAST    EQU 10 SHL PIXEL_SHIFT  ; 80 pixels high
BOUNCE_MORE     EQU 4 SHL PIXEL_SHIFT   ; faster than it came down
BOUNCE_MOST     EQU 22 SHL PIXEL_SHIFT  ; 390 pixels high
BOUNCE_ACROSS   EQU 3                   ; and pixels to the side, per step

TOSS_PET        EQU 14 SHL PIXEL_SHIFT  ; how hard an earthquake throws
TOSS_BOX        EQU 8 SHL PIXEL_SHIFT
QUAKE_REST      EQU 2 * 60              ; steps until the next one can happen
LOOSEN          EQU 120                 ; pixels the snack comes down each time
LOOSE_SPEED     EQU 4                   ; pixels per step

; Shaking is: this far one way, this far back, and so on, without a pause.
SWING_LEAST     EQU 30                  ; pixels
TURNS_NEEDED    EQU 4
TURN_PATIENCE   EQU 30                  ; steps from one turn to the next

TITLE_ROOM      EQU 80                  ; letters in the longest line of the menu

PLAN STRUCT
    caption         DWORD ?             ; the line in the menu, from the start of
                                        ; the program. See brain.asm
    snacks          WORD ?              ; how many the bin wants
    rules           WORD ?              ; one bit each. See pet.inc
    hat             DWORD ?             ; the prize, from the start of the program
PLAN ENDS

.const

title1          DB "Play night 1: one doughnut", 0
title2          DB "Play night 2: boxes get soggy", 0
title3          DB "Play night 3: windows have powers", 0
title4          DB "Play night 4: holes in the desktop", 0
title5          DB "Play night 5: who left the tap on?", 0
starsText       DB " (0 of 3 stars)", 0 ; goes after a title, with another digit
DIGIT_AT        EQU 2                   ; the 0 is the third letter

    ; YOUR TURN
    ; Make a night of your own. There is no code to write.
    ;   1. Add a title6 above, like the others.
    ;   2. Add a line below. Perhaps five doughnuts, windows with powers, and
    ;      boxes that never get soggy:
    ;          PLAN <IMAGEREL title6, 5, POWERS, IMAGEREL spriteHatParty>
    ;   3. The last one is the hat for winning it. Draw your own: see
    ;      sprites\hatParty.txt, and do not forget its EXTERN line above.
    ; The game counts the lines by itself. Win night 5, and yours comes next.

ALIGN 4
nights          PLAN <IMAGEREL title1, 1, 0, IMAGEREL spriteHatParty>
                PLAN <IMAGEREL title2, 2, SOGGY, IMAGEREL spriteHatRain>
                PLAN <IMAGEREL title3, 3, SOGGY or POWERS, IMAGEREL spriteHatPropeller>
                PLAN <IMAGEREL title4, 4, SOGGY or PORTALS, IMAGEREL spriteHatWizard>
                PLAN <IMAGEREL title5, 5, SOGGY or FLOOD, IMAGEREL spriteHatCaptain>
NIGHT_COUNT     EQU ($ - nights) / SIZEOF PLAN
.ERRE NIGHT_COUNT LE NIGHT_ROOM         ; or the save file is too small
nightCount      DD NIGHT_COUNT

.data?

PUBLIC nightCount                       ; for save.asm
PUBLIC bestStars, hatWon, night, nightRules, snackDrop, snacksWanted

ALIGN 8
frontWindow     QWORD ?                 ; the one that may be getting shaken
front           SURFACE <>              ; where it is now
lastLeft        DWORD ?                 ; and where it was a step ago
lastRight       DWORD ?
swing           DWORD ?                 ; how far it went since the last turn
turns           DWORD ?                 ; how many turns so far
turnLeft        DWORD ?                 ; steps left for the next one
quakeLeft       DWORD ?                 ; steps until there can be a quake
night           DWORD ?                 ; 0 is the first
nightRules      DWORD ?                 ; the rules that hold now
snacksWanted    DWORD ?
snackDrop       DWORD ?                 ; pixels the snack has yet to come down
hatWon          DWORD ?                 ; in which night, counted from 1. 0 is none
ALIGN 8
bestStars       BYTE NIGHT_ROOM DUP (?) ; for each night, or 0 if it was never won
titleText       BYTE TITLE_ROOM DUP (?) ; a title with its stars

.code

; ----------------------------------------------------------------------------
; startNight - look up what tonight is like
;
; Inputs:  night
; Output:  nightRules, snacksWanted
; Changes: rax, rcx, rdx, and what we know about shaking
; ----------------------------------------------------------------------------
startNight PROC
    imul    eax, night, SIZEOF PLAN
    lea     rdx, nights
    movzx   ecx, [rdx + rax].PLAN.rules
    mov     nightRules, ecx
    movzx   ecx, [rdx + rax].PLAN.snacks
    mov     snacksWanted, ecx
    xor     eax, eax
    mov     frontWindow, rax
    mov     quakeLeft, eax
    mov     snackDrop, eax
    ret
startNight ENDP


; ----------------------------------------------------------------------------
; nextNight - this one is won. Put on its hat. After the last comes the first
;
; Inputs:  ecx = how many stars that was worth
; Output:  night, bestStars, hatWon
; Changes: rax, rcx, rdx, flags, pet
; ----------------------------------------------------------------------------
nextNight PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     eax, night
    lea     rdx, bestStars
    cmp     [rdx + rax], cl
    jae     noRecord                    ; it has been better than that before
    mov     [rdx + rax], cl
noRecord:
    inc     eax
    xor     ecx, ecx
    cmp     eax, NIGHT_COUNT
    cmovb   ecx, eax
    mov     night, ecx
    mov     ecx, eax                    ; hats count from 1, so this is tonight's
    call    wearHat
    add     rsp, 28h
    ret
nextNight ENDP


; ----------------------------------------------------------------------------
; wearHat - put on the prize of some night
;
; Inputs:  ecx = the night, counted from 1, or 0 for no hat
; Output:  hatWon, pet.top
; Changes: rax, rcx, rdx, flags
; ----------------------------------------------------------------------------
wearHat PROC
    mov     hatWon, ecx
    xor     eax, eax
    test    ecx, ecx
    jz      bareheaded
    imul    ecx, ecx, SIZEOF PLAN
    lea     rdx, nights - SIZEOF PLAN   ; because 1 is the first line
    mov     eax, [rdx + rcx].PLAN.hat
    lea     rdx, __ImageBase
    add     rax, rdx
bareheaded:
    mov     pet.top, rax
    ret
wearHat ENDP


; ----------------------------------------------------------------------------
; nightTitle - what the menu should say
;
; If this night was won before, it also says how well that went.
;
; Inputs:  night, bestStars
; Output:  rax = address of the text
; Changes: rcx, rdx, r8, flags, titleText
; ----------------------------------------------------------------------------
nightTitle PROC
    mov     ecx, night
    lea     rdx, bestStars
    movzx   r8d, byte ptr [rdx + rcx]   ; r8d = the stars
    imul    ecx, ecx, SIZEOF PLAN
    lea     rdx, nights
    mov     eax, [rdx + rcx].PLAN.caption
    lea     rdx, __ImageBase
    add     rax, rdx                    ; rax = the title
    test    r8d, r8d
    jz      done                        ; nothing to add

    ; Copy the title, and then the other text right behind it.
    lea     rdx, titleText              ; rdx = where the next letter goes
nextLetter:
    mov     cl, [rax]
    test    cl, cl
    jz      titleEnds
    mov     [rdx], cl
    inc     rax
    inc     rdx
    jmp     nextLetter
titleEnds:
    add     r8b, "0"                    ; the digit as a letter
    lea     rax, starsText
    mov     rcx, [rax]                  ; its 16 letters, in two halves
    mov     [rdx], rcx
    mov     rcx, [rax + 8]
    mov     [rdx + 8], rcx
    mov     [rdx + DIGIT_AT], r8b
    lea     rax, titleText
done:
    ret
nightTitle ENDP


; ----------------------------------------------------------------------------
; powerUnderfoot - what can the window do that the raccoon stands on?
;
; Inputs:  pet, nightRules
; Output:  eax = TRAMPOLINE, BELT, or 0 for nothing special
; Changes: rcx, rdx, r8, flags
; ----------------------------------------------------------------------------
powerUnderfoot PROC
    xor     eax, eax
    test    nightRules, POWERS
    jz      done
    mov     rcx, pet.standingOn
    test    rcx, rcx
    jz      done                        ; the floor, or nothing at all
    cmp     rcx, box.window
    je      done                        ; boxes are only soft

    mov     ecx, pet.underRight
    sub     ecx, pet.underLeft          ; ecx = how wide it is
    mov     edx, screenInfo.workRight
    sub     edx, screenInfo.workLeft    ; edx = how wide the screen is
    lea     r8d, [rcx + rcx * 2]
    cmp     r8d, edx
    jg      notSmall
    mov     eax, TRAMPOLINE             ; at most a third of the screen
    ret
notSmall:
    add     ecx, ecx
    cmp     ecx, edx
    jl      done
    mov     eax, BELT                   ; at least half of it
done:
    ret
powerUnderfoot ENDP


; ----------------------------------------------------------------------------
; bounce - the raccoon has just landed. Was that a trampoline?
;
; Inputs:  ecx = how fast it came down
; Output:  pet, flight
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
bounce PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    lea     ebx, [rcx + BOUNCE_MORE]    ; ebx = how fast it goes up again
    call    powerUnderfoot
    cmp     eax, TRAMPOLINE
    jne     done

    mov     eax, BOUNCE_LEAST
    cmp     ebx, eax
    cmovl   ebx, eax
    mov     eax, BOUNCE_MOST
    cmp     ebx, eax
    cmovg   ebx, eax
    neg     ebx                         ; up is negative
    mov     pet.speed, ebx
    mov     pet.standingOn, 0
    mov     pet.resting, 0

    ; Straight up would mean straight down again, for ever.
    mov     eax, BOUNCE_ACROSS
    cmp     pet.facingLeft, 0
    je      toTheRight
    neg     eax
toTheRight:
    mov     flight, eax
    mov     ecx, SOUND_HOP
    call    playSound
done:
    add     rsp, 20h
    pop     rbx
    ret
bounce ENDP


; ----------------------------------------------------------------------------
; feelWindows - notice an earthquake, and let the snack come down after one
;
; Call this after scanWindows.
;
; Inputs:  ecx = steps taken
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, snack
; ----------------------------------------------------------------------------
feelWindows PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    test    nightRules, POWERS
    jz      done
    mov     ebx, ecx                    ; ebx = the steps

    imul    eax, ecx, LOOSE_SPEED
    cmp     eax, snackDrop
    cmovg   eax, snackDrop
    sub     snackDrop, eax
    shl     eax, PIXEL_SHIFT
    add     eax, snack.y
    cmp     eax, floorY
    cmovg   eax, floorY
    mov     snack.y, eax                ; if it is on a head, updateGame knows better

    ; Whoever drags a window has it in front. So it is the first real window in
    ; the list. The list can be old, so ask where the window is now.
    lea     rcx, surfaces
    mov     edx, surfaceCount
nextSurface:
    dec     edx
    js      done
    cmp     [rcx].SURFACE.counts, 0
    jne     found
    add     rcx, SIZEOF SURFACE
    jmp     nextSurface
found:
    WINCALL lookAt, [rcx].SURFACE.window, ADDR front
    test    rax, rax
    jz      done
    WINCALL feelShaking, rax, rbx
done:
    add     rsp, 20h
    pop     rbx
    ret
feelWindows ENDP


; ----------------------------------------------------------------------------
; feelShaking - is the player shaking this window?
;
; Inputs:  rcx = address of a SURFACE saying where the front window is now
;          edx = steps since the last time
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, the data above, and
;          everything on the desktop that is ours
; ----------------------------------------------------------------------------
feelShaking PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    sub     quakeLeft, edx
    sub     turnLeft, edx
    jns     stillShaking
    mov     turns, 0                    ; that took too long, so begin again
stillShaking:

    mov     r8d, [rcx].SURFACE.left
    mov     r9d, [rcx].SURFACE.right
    mov     r10d, r8d
    sub     r10d, lastLeft              ; r10d = how far the left side moved
    mov     r11d, r9d
    sub     r11d, lastRight             ; r11d = and the right side
    mov     lastLeft, r8d
    mov     lastRight, r9d

    mov     rax, [rcx].SURFACE.window
    cmp     rax, frontWindow
    mov     frontWindow, rax            ; mov leaves the flags alone
    jne     startOver                   ; another window
    cmp     r10d, r11d
    jne     startOver                   ; not moved, but resized
    test    r10d, r10d
    jz      done

    ; xor of two numbers is negative if exactly one of them is. So this asks
    ; "is it going the other way now?" without caring which way that is.
    mov     eax, r10d
    xor     eax, swing
    js      turned
    add     swing, r10d
    jmp     done

turned:
    mov     eax, swing
    mov     swing, r10d
    mov     edx, eax
    neg     edx
    cmovs   edx, eax                    ; edx = how far that was, never negative
    cmp     edx, SWING_LEAST
    jl      done                        ; a trembling hand is not an earthquake
    mov     turnLeft, TURN_PATIENCE
    inc     turns
    cmp     turns, TURNS_NEEDED
    jl      done
    cmp     quakeLeft, 0
    jg      done
    call    quake
    jmp     done

startOver:
    mov     turns, 0
    mov     swing, 0
done:
    add     rsp, 28h
    ret
feelShaking ENDP


; ----------------------------------------------------------------------------
; quake - everything that is ours jumps, and the snack comes loose
;
; Your windows are safe. They are the ones doing it.
;
; Inputs:  none
; Output:  pet, box, snackDrop
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
quake PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     quakeLeft, QUAKE_REST
    mov     turns, 0
    add     snackDrop, LOOSEN

    mov     pet.speed, -TOSS_PET
    mov     pet.standingOn, 0
    mov     pet.resting, 0
    cmp     box.here, 0
    je      noBox
    cmp     boxHeld, 0
    jne     noBox                       ; a hand is stronger
    mov     box.speed, -TOSS_BOX
    mov     box.standingOn, 0
    mov     box.resting, 0
noBox:
    mov     ecx, SOUND_BOX
    call    playSound
    add     rsp, 28h
    ret
quake ENDP

END
