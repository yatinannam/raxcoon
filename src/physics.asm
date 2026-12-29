; ============================================================================
; physics.asm - gravity, and the floor
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN movePet:PROC                     ; in window.asm
EXTERN petPosition:DWORD
EXTERN resetClock:PROC                  ; in clock.asm
EXTERN stepsDue:PROC
EXTERN wakeNextStep:PROC

; Speeds are often less than one pixel per step, and these registers only hold
; whole numbers. So positions and speeds here count in 65536ths of a pixel.
; This is called fixed point. Multiplying by 65536 is the same as shifting left
; by 16 bits, and dividing is shifting right.
PIXEL_SHIFT     EQU 16
GRAVITY         EQU 0A000h              ; 0.625 pixels per step, gained every step

START_LEFT      EQU 200                 ; pixels from the left of the main screen

.data?

PUBLIC petY, petSpeed, petResting, floorY       ; shared with the self-test

ALIGN 4
petX            DWORD ?                 ; whole pixels
petY            DWORD ?                 ; fixed point. The top edge of the pet
petSpeed        DWORD ?                 ; fixed point, per step. Down is positive
floorY          DWORD ?                 ; fixed point. petY when it stands there
petResting      DWORD ?                 ; 1 when standing still, otherwise 0
screenInfo      MONITORINFO <>

.code

; ----------------------------------------------------------------------------
; physicsStep - move the pet by one step, a 60th of a second
;
; It calls nothing and looks only at the four values below, so the self-test
; can try it out without a screen.
;
; Inputs:  petY, petSpeed, floorY
; Output:  petY, petSpeed, petResting
; Changes: rax, rcx, rdx, flags
; ----------------------------------------------------------------------------
physicsStep PROC
    mov     eax, petSpeed
    add     eax, GRAVITY
    mov     ecx, petY
    add     ecx, eax
    xor     edx, edx                    ; edx = resting? Not so far

    ; "At or below the floor", never "exactly at the floor". A fast pet moves
    ; many pixels in one step and would jump straight past an exact match.
    cmp     ecx, floorY
    jl      moved

    ; YOUR TURN
    ; Make the raccoon bounce.
    ;   1. Here, eax is the speed at which it hit the floor. Compare it with
    ;      4 * 65536, which is 4 pixels per step. If it is less, jump to a new
    ;      label in front of "xor eax, eax" below, and let it rest.
    ;   2. If not, turn the speed around with "neg eax" and halve it with
    ;      "sar eax, 1". Set ecx to floorY, and jump to "moved".
    ; The sandbox's Gravity check will complain that it does not lie still.
    ; That is its job, and it is right.

    mov     ecx, floorY                 ; stand exactly on it, not inside it
    xor     eax, eax
    mov     edx, 1
moved:
    mov     petSpeed, eax
    mov     petY, ecx
    mov     petResting, edx
    ret
physicsStep ENDP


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
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, petX, petY, petPosition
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
    mov     petX, eax
    mov     petPosition, eax
    mov     eax, screenInfo.workTop
    sub     eax, PET_SIZE
    mov     petPosition + 4, eax
    shl     eax, PIXEL_SHIFT
    mov     petY, eax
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
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, floorY, petResting
; ----------------------------------------------------------------------------
floorChanged PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    call    findFloor
    mov     petResting, 0               ; it may be standing on nothing now
    call    resetClock
    add     rsp, 28h
    ret
floorChanged ENDP


; ----------------------------------------------------------------------------
; updatePet - take the steps that are due, then move the window
;
; While the pet rests this does nothing and sets no timer, so the program
; sleeps until Windows has something to say.
;
; Inputs:  none
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and the pet
; ----------------------------------------------------------------------------
updatePet PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog

    cmp     petResting, 0
    jne     done

    call    stepsDue
    mov     ebx, eax                    ; ebx = steps still to take
nextStep:
    test    ebx, ebx
    jz      show
    call    physicsStep
    dec     ebx
    jmp     nextStep

show:
    mov     ecx, petX
    mov     edx, petY
    sar     edx, PIXEL_SHIFT            ; sar keeps the sign. shr would not
    call    movePet

    cmp     petResting, 0
    jne     done
    call    wakeNextStep
done:
    add     rsp, 20h
    pop     rbx
    ret
updatePet ENDP

END
