; ============================================================================
; physics.asm - gravity, landing, and riding on windows
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN box:ACTOR                        ; in box.asm
EXTERN boxHeld:DWORD
EXTERN boxPuff:DWORD
EXTERN carryBox:PROC
EXTERN changeBox:PROC
EXTERN dropBox:PROC
EXTERN tidyBox:PROC
EXTERN filmLeft:DWORD                   ; in brain.asm
EXTERN petState:DWORD
EXTERN startFilm:PROC
EXTERN think:PROC
EXTERN now:QWORD                        ; in clock.asm
EXTERN stepsDue:PROC
EXTERN ticksPerStep:QWORD
EXTERN wakeAfter:PROC
EXTERN floorUnder:PROC                  ; in flood.asm
EXTERN seaDepth:DWORD
EXTERN updateFlood:PROC
EXTERN boredLeft:DWORD                  ; in game.asm
EXTERN gameState:DWORD
EXTERN homeward:DWORD
EXTERN updateGame:PROC
EXTERN walkPet:PROC
EXTERN bounce:PROC                      ; in nights.asm
EXTERN feelWindows:PROC
EXTERN updatePortals:PROC               ; in portals.asm
EXTERN keepAwake:PROC                   ; in sound.asm
EXTERN playSound:PROC
EXTERN stash:ACTOR                      ; in stash.asm
EXTERN strollLeft:DWORD                 ; in stroll.asm
EXTERN carryPet:PROC                    ; in touch.asm
EXTERN petHeld:DWORD
EXTERN updateTouch:PROC
EXTERN showActor:PROC                   ; in window.asm
EXTERN findEntry:PROC                   ; in world.asm
EXTERN findSurface:PROC
EXTERN isCovered:PROC
EXTERN lookAt:PROC
EXTERN scanWindows:PROC

; Speeds are often less than one pixel per step, and these registers only hold
; whole numbers. So heights and speeds here count in 65536ths of a pixel. This
; is called fixed point. Multiplying by 65536 is the same as shifting left by
; 16 bits, which is PIXEL_SHIFT, and dividing is shifting right.
GRAVITY         EQU 0A000h              ; 0.625 pixels per step, gained every step

START_LEFT      EQU 200                 ; pixels from the left of the main screen

; How many steps may pass before we look for windows again.
SCAN_ON_WINDOW  EQU 6                   ; standing on one: 10 times per second
SCAN_ON_FLOOR   EQU 30                  ; on the floor there is no hurry
WAKE_ON_FLOOR   EQU 60

; Nobody drags a box along the taskbar without lifting it a little. So its bottom
; may be this many pixels above the feet, and the raccoon still steps on.
STEP_UP         EQU 32

.data?

PUBLIC pet, floorY, screenInfo

ALIGN 8
pet             ACTOR <>
under           SURFACE <>              ; the window under someone's feet, just now
lastScan        QWORD ?                 ; when we last looked for windows
floorY          DWORD ?                 ; fixed point. y of an actor on the floor
screenInfo      MONITORINFO <>

.code

; ----------------------------------------------------------------------------
; physicsStep - let something fall for one step, a 60th of a second
;
; It calls no Windows functions and uses only what is in memory, so the
; self-test can try it out without a screen.
;
; Inputs:  rcx = address of an ACTOR, plus the floor and the list of surfaces
; Output:  the actor's y, speed, resting and standingOn
; Changes: rax, rcx, rdx, r8 to r11, flags
; ----------------------------------------------------------------------------
physicsStep PROC FRAME
    push    rbx
    .pushreg rbx
    push    rsi
    .pushreg rsi
    push    rdi
    .pushreg rdi
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    mov     rbx, rcx
    call    floorUnder
    mov     edi, eax                    ; edi = the floor, or the water

    mov     eax, [rbx].ACTOR.speed
    add     eax, GRAVITY
    mov     [rbx].ACTOR.speed, eax
    mov     edx, [rbx].ACTOR.y
    lea     esi, [rdx + rax]            ; esi = the new y, if nothing is in the way

    ; Did the feet pass an edge on the way? Look at the whole distance, and
    ; never only at the place where they end up. A fast raccoon moves many
    ; pixels in one step and would jump straight past an edge.
    sar     edx, PIXEL_SHIFT
    add     edx, PET_SIZE               ; edx = where the feet were
    mov     r8d, esi
    sar     r8d, PIXEL_SHIFT
    add     r8d, PET_SIZE               ; r8d = where they would be
    mov     ecx, [rbx].ACTOR.x
    add     ecx, PET_SIZE / 2           ; past the middle, you topple off
    mov     r9, [rbx].ACTOR.window
    call    findSurface

    xor     ecx, ecx                    ; rcx = what we stand on. 0 is the floor
    test    rax, rax
    jz      tryFloor
    mov     edx, [rax].SURFACE.top
    sub     edx, PET_SIZE
    shl     edx, PIXEL_SHIFT
    cmp     edx, edi
    jge     tryFloor                    ; this edge is below the floor

    ; Remember where the window is, to notice when it moves.
    mov     esi, edx
    mov     rcx, [rax].SURFACE.window
    mov     edx, [rax].SURFACE.left
    mov     [rbx].ACTOR.underLeft, edx
    mov     edx, [rax].SURFACE.top
    mov     [rbx].ACTOR.underTop, edx
    mov     edx, [rax].SURFACE.right
    mov     [rbx].ACTOR.underRight, edx
    jmp     landed

tryFloor:
    ; "At or below the floor", never "exactly at the floor".
    cmp     esi, edi
    jl      moved
    mov     esi, edi                    ; stand exactly on it, not inside it

landed:
    ; YOUR TURN
    ; Make everything bounce.
    ;   1. Compare [rbx].ACTOR.speed with 4 * 65536, which is 4 pixels per
    ;      step. If it is less, jump to a new label in front of the next line
    ;      of code, and let it rest.
    ;   2. If not, turn the speed around with "neg" and halve it with "sar" by
    ;      1. Both can work on [rbx].ACTOR.speed directly. Then jump to "moved".
    ; The sandbox's Gravity check will complain that it does not lie still.
    ; That is its job, and it is right.

    mov     [rbx].ACTOR.speed, 0
    mov     [rbx].ACTOR.standingOn, rcx
    mov     [rbx].ACTOR.resting, 1
moved:
    mov     [rbx].ACTOR.y, esi
    add     rsp, 20h
    pop     rdi
    pop     rsi
    pop     rbx
    ret
physicsStep ENDP


; ----------------------------------------------------------------------------
; followSurface - move along with the window under your feet, or fall off
;
; Inputs:  rcx = address of an ACTOR that is standing on a window
;          rdx = address of a SURFACE saying where that window is now, or 0 if
;                it is gone
; Output:  the actor's place. resting becomes 0 if it lost its footing
; Changes: rax, r8, r9, flags
; ----------------------------------------------------------------------------
followSurface PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    test    rdx, rdx
    jz      fall                        ; closed, hidden or minimised
    cmp     [rdx].SURFACE.standable, 0
    je      fall                        ; no room left above it

    ; Pull the rug out fast enough, and it stays behind. Adding MAX_RIDE first
    ; turns "between -100 and 100" into "between 0 and 200", and ja sees
    ; negative numbers as huge ones. So one comparison checks both ends.
    mov     eax, [rdx].SURFACE.top
    sub     eax, [rcx].ACTOR.underTop
    add     eax, MAX_RIDE
    cmp     eax, MAX_RIDE * 2
    ja      fall
    mov     eax, [rdx].SURFACE.left
    sub     eax, [rcx].ACTOR.underLeft  ; eax = how far the left side moved
    lea     r8d, [rax + MAX_RIDE]
    cmp     r8d, MAX_RIDE * 2
    ja      fall

    ; If the right side did not move as far, the window was not moved but
    ; resized. Then stay where you are.
    mov     r8d, [rdx].SURFACE.right
    sub     r8d, [rcx].ACTOR.underRight
    cmp     r8d, eax
    jne     resized
    add     [rcx].ACTOR.x, eax
    call    keepOnScreen
resized:
    mov     eax, [rdx].SURFACE.left
    mov     [rcx].ACTOR.underLeft, eax
    mov     eax, [rdx].SURFACE.right
    mov     [rcx].ACTOR.underRight, eax
    mov     eax, [rdx].SURFACE.top
    mov     [rcx].ACTOR.underTop, eax

    ; Still above the window?
    mov     r8d, [rcx].ACTOR.x
    add     r8d, PET_SIZE / 2
    cmp     r8d, [rdx].SURFACE.left
    jl      fall
    cmp     r8d, [rdx].SURFACE.right
    jge     fall

    sub     eax, PET_SIZE
    shl     eax, PIXEL_SHIFT
    mov     r9d, eax
    call    floorUnder
    cmp     r9d, eax
    cmovl   eax, r9d                    ; cmov leaves the flags alone
    jl      follow
    mov     [rcx].ACTOR.standingOn, 0   ; the window sank below the floor, or the
follow:                                 ; water has come up to its belly
    mov     [rcx].ACTOR.y, eax
    add     rsp, 28h
    ret

fall:
    mov     [rcx].ACTOR.standingOn, 0
    mov     [rcx].ACTOR.speed, 0
    mov     [rcx].ACTOR.resting, 0
    add     rsp, 28h
    ret
followSurface ENDP


; ----------------------------------------------------------------------------
; keepOnScreen - stop at the left and right edges of the main screen
;
; Inputs:  rcx = address of an ACTOR
; Output:  the actor's x
; Changes: rax, r8, flags
; ----------------------------------------------------------------------------
keepOnScreen PROC
    mov     eax, [rcx].ACTOR.x
    cmp     eax, screenInfo.workLeft
    cmovl   eax, screenInfo.workLeft
    mov     r8d, screenInfo.workRight
    sub     r8d, PET_SIZE
    cmp     eax, r8d
    cmovg   eax, r8d
    mov     [rcx].ACTOR.x, eax
    ret
keepOnScreen ENDP


; ----------------------------------------------------------------------------
; hopOnBox - climb onto the box when it gets pushed into the raccoon
;
; Inputs:  none
; Output:  pet
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, under
; ----------------------------------------------------------------------------
hopOnBox PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    cmp     boredLeft, 0
    jg      done                        ; it has seen enough of that box for now
    mov     rax, box.window
    cmp     pet.standingOn, rax
    je      done                        ; already on it
    WINCALL lookAt, rax, ADDR under
    test    rax, rax
    jz      done                        ; there is no box
    cmp     under.standable, 0
    je      done

    ; Are the feet inside the box?
    mov     ecx, pet.x
    add     ecx, PET_SIZE / 2
    cmp     ecx, under.left
    jl      done
    cmp     ecx, under.right
    jge     done
    mov     ecx, pet.y
    sar     ecx, PIXEL_SHIFT
    add     ecx, PET_SIZE
    cmp     ecx, under.top
    jle     done
    sub     ecx, STEP_UP
    cmp     ecx, under.bottom
    jg      done

    mov     rax, box.window
    mov     pet.standingOn, rax
    mov     pet.resting, 1
    mov     pet.speed, 0
    mov     eax, under.left
    mov     pet.x, eax                  ; both are equally wide: stand in the middle
    mov     pet.underLeft, eax
    mov     eax, under.right
    mov     pet.underRight, eax
    mov     eax, under.top
    mov     pet.underTop, eax
    sub     eax, PET_SIZE
    shl     eax, PIXEL_SHIFT
    mov     pet.y, eax
done:
    add     rsp, 28h
    ret
hopOnBox ENDP


; ----------------------------------------------------------------------------
; findFloor - look up where the taskbar starts
;
; The "work area" is the part of the main screen that the taskbar leaves free.
; Its bottom edge is our floor.
;
; Inputs:  none
; Output:  eax = 0 if it failed, and then the floor stays where it was
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, floorY, screenInfo
; ----------------------------------------------------------------------------
findFloor PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    WINCALL MonitorFromWindow, 0, MONITOR_DEFAULTTOPRIMARY
    mov     screenInfo.cbSize, SIZEOF MONITORINFO
    WINCALL GetMonitorInfoA, rax, ADDR screenInfo
    test    eax, eax
    jz      done

    mov     ecx, screenInfo.workBottom
    sub     ecx, PET_SIZE               ; we track the top of the pet, not its feet
    shl     ecx, PIXEL_SHIFT
    mov     floorY, ecx
done:
    add     rsp, 28h
    ret
findFloor ENDP


; ----------------------------------------------------------------------------
; startPhysics - find the floor, and put the pet just above the screen
;
; Inputs:  none
; Output:  eax = 0 if it failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, pet
; ----------------------------------------------------------------------------
startPhysics PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    call    findFloor
    test    eax, eax
    jz      done

    mov     eax, screenInfo.workLeft
    add     eax, START_LEFT
    mov     pet.x, eax
    mov     pet.shownX, eax
    mov     eax, screenInfo.workTop
    sub     eax, PET_SIZE
    mov     pet.shownY, eax
    shl     eax, PIXEL_SHIFT
    mov     pet.y, eax
    mov     pet.here, 1
    mov     ecx, IS_FALLING
    call    startFilm
    mov     eax, 1
done:
    add     rsp, 28h
    ret
startPhysics ENDP


; ----------------------------------------------------------------------------
; floorChanged - the taskbar or the screen changed, so look again
;
; Inputs:  none
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, floorY, pet, box
; ----------------------------------------------------------------------------
floorChanged PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    call    findFloor
    WINCALL keepOnScreen, ADDR pet
    WINCALL keepOnScreen, ADDR box
    WINCALL keepOnScreen, ADDR stash
    mov     eax, floorY
    mov     stash.y, eax                ; doughnuts do not fall, they are too lazy
    WINCALL showActor, ADDR stash

    ; Whoever was on the floor may be standing on nothing now. Those on a
    ; window are fine, as the window did not go anywhere.
    cmp     pet.standingOn, 0
    jne     petFine
    mov     pet.resting, 0
petFine:
    cmp     box.here, 0
    je      boxFine
    cmp     box.standingOn, 0
    jne     boxFine
    mov     box.resting, 0
boxFine:
    mov     lastScan, 0                 ; look for windows again right away
    add     rsp, 28h
    ret
floorChanged ENDP


; ----------------------------------------------------------------------------
; updateActor - ride along, or fall
;
; Inputs:  rcx = address of an ACTOR
;          edx = how many steps to take
;          r8d = 1 if the list of windows was made just now, otherwise 0
; Output:  the actor
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, under
; ----------------------------------------------------------------------------
updateActor PROC FRAME
    push    rbx
    .pushreg rbx
    push    rsi
    .pushreg rsi
    push    rdi
    .pushreg rdi
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    mov     rbx, rcx                    ; rbx = the actor
    mov     esi, edx                    ; esi = steps left
    mov     edi, r8d                    ; edi = is the list fresh?

    cmp     [rbx].ACTOR.resting, 0
    je      falling
    mov     rcx, [rbx].ACTOR.standingOn
    test    rcx, rcx
    jz      onTheFloor

    ; Where is that window now? A fresh list knows. If the list is old, ask
    ; about this one window only. The box has moved since the list was made, so
    ; always ask about that.
    cmp     rcx, box.window
    je      ask
    test    edi, edi
    jz      ask
    call    findEntry
    mov     rdi, rax                    ; rdi = its place in the list
    WINCALL followSurface, rbx, rax

    ; Has another window slid over the edge we stand on?
    cmp     [rbx].ACTOR.standingOn, 0
    je      done
    mov     ecx, [rbx].ACTOR.x
    add     ecx, PET_SIZE / 2
    mov     edx, [rbx].ACTOR.underTop
    mov     r8, rdi
    mov     r9, [rbx].ACTOR.window
    call    isCovered
    test    eax, eax
    jz      done
    WINCALL followSurface, rbx, 0       ; as good as gone
    jmp     done

    ; If it lost its footing, it starts falling on the next step and not on this
    ; one. By then there is a fresh list. In an old list the window may still
    ; be where it was, and the raccoon would land on thin air.
ask:
    WINCALL lookAt, rcx, ADDR under
    WINCALL followSurface, rbx, rax
    jmp     done

onTheFloor:
    cmp     seaDepth, 0
    je      done                        ; the floor goes nowhere
    WINCALL floorUnder, rbx
    mov     [rbx].ACTOR.y, eax          ; but the water does
    cmp     eax, floorY
    jge     done                        ; not deep enough to float
    lea     rax, pet
    cmp     rbx, rax
    jne     done                        ; boxes have no ambitions
    call    climbOut
    cmp     pet.resting, 0
    jne     done

falling:
    test    esi, esi
    jz      done
    mov     edi, [rbx].ACTOR.speed      ; landing will set it to 0
    WINCALL physicsStep, rbx
    dec     esi
    cmp     [rbx].ACTOR.resting, 0
    je      falling

    ; Some nights, landing is not the end of it. Not for the box, though.
    lea     rax, pet
    cmp     rbx, rax
    jne     done
    mov     ecx, edi
    call    bounce
    cmp     pet.resting, 0
    je      falling

done:
    add     rsp, 20h
    pop     rdi
    pop     rsi
    pop     rbx
    ret
updateActor ENDP


; ----------------------------------------------------------------------------
; climbOut - get out of the water, if there is a window to hold on to
;
; Its front paws reach any edge between its head and its feet. So the player can
; fish it out, by pulling a window up through it.
;
; Inputs:  pet, afloat, and the list of windows
; Output:  pet. If it found an edge, it is in the air just above that, and lands on
;          it in the next step
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
climbOut PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     ecx, pet.x
    add     ecx, PET_SIZE / 2
    mov     edx, pet.y
    sar     edx, PIXEL_SHIFT            ; edx = its head
    lea     r8d, [rdx + PET_SIZE - 1]   ; r8d = almost its feet. An edge below them
    mov     r9, pet.window              ; has only just gone under
    call    findSurface
    test    rax, rax
    jz      done
    mov     rcx, [rax].SURFACE.window
    cmp     rcx, box.window
    je      done                        ; hopOnBox knows when it wants a box
    mov     eax, [rax].SURFACE.top
    sub     eax, PET_SIZE
    shl     eax, PIXEL_SHIFT
    mov     pet.y, eax
    mov     pet.speed, 0
    mov     pet.resting, 0
    mov     ecx, SOUND_HOP
    call    playSound
done:
    add     rsp, 28h
    ret
climbOut ENDP


; ----------------------------------------------------------------------------
; movePet - let the raccoon walk, hop, ride and fall, or hang from a hand
;
; It goes to the side and down in turns, one step at a time. After a hiccup there
; are several steps to take. All to the side first, and then all down, would be a
; different hop from the one it imagined.
;
; Inputs:  ecx = steps to take
;          edx = 1 if the list of windows was made just now, otherwise 0
; Output:  pet
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and what it is up to
; ----------------------------------------------------------------------------
movePet PROC FRAME
    push    rbx
    .pushreg rbx
    push    rsi
    .pushreg rsi
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     ebx, ecx                    ; ebx = steps left
    mov     esi, edx                    ; esi = is the list fresh?
    cmp     petHeld, CARRIED
    je      inHand
oneStep:
    mov     ecx, 1
    call    walkPet
    WINCALL updateActor, ADDR pet, 1, rsi
    dec     ebx
    jnz     oneStep
    jmp     done
inHand:
    call    carryPet
done:
    add     rsp, 28h
    pop     rsi
    pop     rbx
    ret
movePet ENDP


; ----------------------------------------------------------------------------
; updateWorld - bring everything up to date, and set the timer for next time
;
; The less there is to do, the less we do. While something falls, look for
; windows on every step. The same goes for a raccoon in the water, and for a box in
; your hand. While something stands on a window, check that one
; window on every step and look for others 10 times per second. While all is
; still on the floor, wake up once a second, or when it is time to blink. During
; a round, on a walk, on the way to bed, or while there is dust in the air, never
; sleep in.
;
; Inputs:  none
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and the world
; ----------------------------------------------------------------------------
updateWorld PROC FRAME
    push    rbx
    .pushreg rbx
    push    rsi
    .pushreg rsi
    push    rdi
    .pushreg rdi
    sub     rsp, 20h
    .allocstack 20h
    .endprolog

    call    stepsDue
    mov     ebx, eax                    ; ebx = steps to take
    mov     edi, edx                    ; edi = steps that really passed
    test    ebx, ebx
    jz      sleepAgain

    xor     esi, esi                    ; esi = did we look for windows?
    mov     eax, pet.resting
    and     eax, box.resting
    jz      look                        ; something is falling
    cmp     boxHeld, 0
    jne     look
    cmp     petState, IS_SWIMMING
    je      look                        ; do not miss a window that comes past
    mov     ecx, SCAN_ON_WINDOW
    mov     rax, pet.standingOn
    or      rax, box.standingOn
    jnz     onWindow
    mov     ecx, SCAN_ON_FLOOR
onWindow:
    imul    rcx, ticksPerStep
    mov     rax, now
    sub     rax, lastScan
    cmp     rax, rcx
    jl      looked
look:
    mov     rax, now
    mov     lastScan, rax
    call    scanWindows
    call    tidyBox
    mov     esi, 1
looked:

    mov     ecx, ebx
    call    feelWindows
    mov     ecx, ebx
    call    updateFlood                 ; this says where the floor is

    ; The box goes first, because the raccoon may be standing on it.
    mov     ecx, ebx
    call    changeBox
    cmp     boxHeld, 0
    je      boxIsFree
    mov     ecx, ebx
    call    carryBox
    jmp     showBox
boxIsFree:
    cmp     box.here, 0
    je      boxDone
    mov     edx, ebx
    mov     r8d, esi
    call    dropBox
showBox:
    WINCALL showActor, ADDR box
boxDone:
    mov     ecx, ebx
    mov     edx, esi
    call    movePet
    call    hopOnBox
    mov     ecx, ebx
    call    updatePortals
    mov     ecx, edi
    call    think
    mov     ecx, ebx
    call    updateGame
    mov     ecx, edi
    call    updateTouch
    mov     ecx, edi
    call    keepAwake
    WINCALL showActor, ADDR pet

sleepAgain:
    mov     ecx, 1
    mov     eax, gameState              ; NO_ROUND is 0
    or      eax, boxHeld
    or      eax, boxPuff
    or      eax, homeward
    or      eax, strollLeft
    jnz     setTimer
    mov     eax, pet.resting
    and     eax, box.resting
    jz      setTimer
    mov     rax, pet.standingOn
    or      rax, box.standingOn
    jnz     setTimer
    mov     ecx, WAKE_ON_FLOOR
    cmp     filmLeft, ecx
    cmovl   ecx, filmLeft               ; the next picture comes first
setTimer:
    call    wakeAfter
    add     rsp, 20h
    pop     rdi
    pop     rsi
    pop     rbx
    ret
updateWorld ENDP

END
