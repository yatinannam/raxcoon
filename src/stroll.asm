; ============================================================================
; stroll.asm - what the raccoon does after you have put it somewhere
;
; It goes for a walk. Along the edge of a window, over the gap to the next one,
; and back. Before it jumps, it imagines the jump, with the same physics as the
; real one. If it would not land on a window, it turns around instead.
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN seedRandom:PROC                  ; in game.asm
EXTERN nextRandom:PROC
EXTERN isWalking:PROC                   ; in brain.asm
EXTERN keepOnScreen:PROC                ; in physics.asm
EXTERN pet:ACTOR
EXTERN physicsStep:PROC
EXTERN dreamLeft:DWORD                  ; in touch.asm
EXTERN petHeld:DWORD
EXTERN stroked:DWORD
EXTERN findEntry:PROC                   ; in world.asm
EXTERN findSurface:PROC
EXTERN isCovered:PROC

STROLL_STEPS    EQU 3 * 60 * 60         ; how long it stays curious
LOOK_STEPS      EQU 45                  ; before it goes, it has a look around
WALK_LEAST      EQU 4 * 60              ; then it walks for so many steps,
WALK_MORE       EQU 6 * 60              ; and up to so many more,
REST_LEAST      EQU 1 * 60              ; and stands still for so many
REST_MORE       EQU 3 * 60
SLACK           EQU 32                  ; pixels. Feet this far inside a window get out

; How it hops. With the weakest hop it rises 11 pixels, with the strongest 150.
HOP_LEAST       EQU 4 SHL PIXEL_SHIFT   ; upward speed
HOP_MORE        EQU 2 SHL PIXEL_SHIFT   ; if that was not enough, add this
HOP_MOST        EQU 14 SHL PIXEL_SHIFT  ; and falling faster than this is no hop
HOP_ACROSS      EQU 3                   ; pixels to the side per step

.data?

PUBLIC hopping, imagined, pacing, strollLeft

ALIGN 8
imagined        ACTOR <>                ; a raccoon that exists only in its head
hopping         DWORD ?                 ; 1 from the jump to the landing
pacing          DWORD ?                 ; 1 while it wants to walk, 0 while it rests
paceLeft        DWORD ?                 ; steps until it changes its mind
strollLeft      DWORD ?                 ; steps until it has seen enough

.code

; ----------------------------------------------------------------------------
; putDown - the player lets go of the raccoon
;
; It falls, and when it has landed, it goes for a walk.
;
; Inputs:  pet, and a fresh list of windows
; Output:  pet, strollLeft
; Changes: rax, rcx, rdx, r8 to r11, flags, paceLeft, pacing, randomState
; ----------------------------------------------------------------------------
putDown PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    call    seedRandom
    mov     strollLeft, STROLL_STEPS
    mov     paceLeft, LOOK_STEPS
    mov     pacing, 0
    mov     hopping, 0
    mov     pet.standingOn, 0
    mov     pet.resting, 0
    mov     pet.speed, 0

    ; Nobody puts a raccoon down to the pixel. If its feet are a little below the
    ; edge of a window, it was meant to stand on that, so lift it up there.
    mov     ecx, pet.x
    add     ecx, PET_SIZE / 2
    mov     r8d, pet.y
    sar     r8d, PIXEL_SHIFT
    add     r8d, PET_SIZE               ; r8d = the feet
    lea     edx, [r8 - SLACK]
    mov     r9, pet.window
    call    findSurface
    test    rax, rax
    jz      done
    mov     eax, [rax].SURFACE.top
    sub     eax, PET_SIZE
    shl     eax, PIXEL_SHIFT
    mov     pet.y, eax
done:
    add     rsp, 28h
    ret
putDown ENDP


; ----------------------------------------------------------------------------
; endStroll - no more walking about
;
; Inputs:  none
; Output:  hopping, pacing, strollLeft
; Changes: rax, flags
; ----------------------------------------------------------------------------
endStroll PROC
    xor     eax, eax
    mov     hopping, eax
    mov     pacing, eax
    mov     strollLeft, eax
    ret
endStroll ENDP


; ----------------------------------------------------------------------------
; strollPet - one step of the walk, on its feet or in the air
;
; This only changes x, and the speed for a hop. updateActor does the rest.
;
; Inputs:  the raccoon between rounds, and the list of windows
; Output:  pet
; Changes: rax, rcx, rdx, r8 to r11, flags, and the data above
; ----------------------------------------------------------------------------
strollPet PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog

    cmp     strollLeft, 0
    je      done                        ; it is not on a walk
    cmp     hopping, 0
    je      notHopping
    cmp     pet.resting, 0
    je      inTheAir
    mov     hopping, 0                  ; made it
notHopping:
    cmp     pet.resting, 0
    je      done                        ; first it has to land

    dec     strollLeft
    jnz     stillCurious
    mov     pacing, 0
    jmp     done
stillCurious:

    ; Somebody wants something: a hand on its fur, a click, or an answer to its
    ; dream. None of that is easy with a raccoon that walks away.
    mov     eax, stroked
    or      eax, petHeld
    or      eax, dreamLeft
    jz      nobodyThere
    mov     pacing, 0
    mov     paceLeft, LOOK_STEPS
    jmp     done
nobodyThere:

    dec     paceLeft
    jg      samePace
    xor     pacing, 1
    mov     ecx, WALK_MORE
    mov     ebx, WALK_LEAST
    jnz     walkNow                     ; still about the xor. mov leaves flags alone
    mov     ecx, REST_MORE
    mov     ebx, REST_LEAST
walkNow:
    call    nextRandom
    add     eax, ebx
    mov     paceLeft, eax

    ; YOUR TURN
    ; Now and then, let it change its mind and go back the way it came.
    ;   1. Put 3 into ecx and call nextRandom. It answers 0, 1 or 2 in eax.
    ;   2. Compare eax with 0. If they are not equal, jump to samePace.
    ;   3. If they are, turn the raccoon around: the line at "turn" below does it.
    ; Does it still get to all of your windows? Does it look more like an animal?

samePace:
    cmp     pacing, 0
    je      done
    call    isWalking
    test    eax, eax
    jz      done                        ; lying flat after a fall, for example

    mov     ebx, WALK_SPEED
    cmp     pet.facingLeft, 0
    je      goRight
    neg     ebx
goRight:
    add     ebx, pet.x                  ; ebx = where it wants to be

    ; Is there still something under its feet?
    mov     rcx, pet.standingOn
    test    rcx, rcx
    jz      solid                       ; the floor does not end
    lea     r11d, [rbx + PET_SIZE / 2]
    cmp     r11d, pet.underLeft
    jl      atTheEdge
    cmp     r11d, pet.underRight
    jge     atTheEdge
    call    findEntry
    test    rax, rax
    jz      solid                       ; too new for the list. Trust it
    mov     r8, rax
    mov     ecx, r11d
    mov     edx, pet.underTop
    mov     r9, pet.window
    call    isCovered                   ; the next window can also be in the way
    test    eax, eax
    jnz     atTheEdge
solid:
    mov     pet.x, ebx
    WINCALL keepOnScreen, ADDR pet
    cmp     pet.x, ebx
    je      done
    jmp     turn                        ; the side of the screen

atTheEdge:
    call    tryHop
    test    eax, eax
    jnz     inTheAir                    ; and the first step belongs to the hop
turn:
    xor     pet.facingLeft, 1
    jmp     done

inTheAir:
    ; Somebody may have taken the window away, or put another one in between.
    cmp     pet.speed, HOP_MOST
    jg      missed
    WINCALL glide, ADDR pet
    jmp     done
missed:
    mov     hopping, 0                  ; brain.asm sees a fall now
done:
    add     rsp, 20h
    pop     rbx
    ret
strollPet ENDP


; ----------------------------------------------------------------------------
; glide - move to the side by one step of a hop
;
; The raccoon and the one it imagines both use this, so they end up in the same
; place.
;
; Inputs:  rcx = address of an ACTOR, pet.facingLeft
; Output:  its x
; Changes: rax, r8, flags
; ----------------------------------------------------------------------------
glide PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     eax, HOP_ACROSS
    cmp     pet.facingLeft, 0
    je      goRight
    neg     eax
goRight:
    add     [rcx].ACTOR.x, eax
    call    keepOnScreen
    add     rsp, 28h
    ret
glide ENDP


; ----------------------------------------------------------------------------
; tryHop - jump to another window, if there is a jump that gets there
;
; It imagines a weak jump, then a stronger one, and so on. The first one that
; lands on another window is the one it takes.
;
; Inputs:  pet, standing at the end of something, and the list of windows
; Output:  eax = 1 if it jumped, 0 if it thought better of it
; Changes: rcx, rdx, r8 to r11, flags, pet, hopping, imagined
; ----------------------------------------------------------------------------
tryHop PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    mov     ebx, HOP_LEAST              ; ebx = how hard it pushes off

imagine:
    mov     rax, pet.window
    mov     imagined.window, rax
    mov     eax, pet.x
    mov     imagined.x, eax
    mov     eax, pet.y
    mov     imagined.y, eax
    mov     imagined.speed, ebx
    neg     imagined.speed              ; up is negative
    mov     imagined.resting, 0
nextStep:
    WINCALL glide, ADDR imagined
    WINCALL physicsStep, ADDR imagined
    cmp     imagined.resting, 0
    jne     landed
    cmp     imagined.speed, HOP_MOST
    jle     nextStep
    jmp     notLikeThat                 ; too deep

landed:
    mov     rax, imagined.standingOn
    test    rax, rax
    jz      notLikeThat                 ; the floor. It wants a window
    cmp     rax, pet.standingOn
    jne     jump
notLikeThat:
    add     ebx, HOP_MORE
    cmp     ebx, HOP_MOST
    jle     imagine
    xor     eax, eax
    jmp     done

jump:
    neg     ebx
    mov     pet.speed, ebx
    mov     pet.standingOn, 0
    mov     pet.resting, 0
    mov     hopping, 1
    mov     eax, 1
done:
    add     rsp, 20h
    pop     rbx
    ret
tryHop ENDP

END
