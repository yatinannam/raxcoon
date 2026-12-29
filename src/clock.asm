; ============================================================================
; clock.asm - turns real time into steps
;
; The world moves in steps, exactly 60 for every second that passes. How often
; the screen is redrawn, or how fast the computer is, makes no difference.
; ============================================================================

INCLUDE win64.inc

STEPS_PER_SECOND EQU 60
MAX_CATCH_UP     EQU 6                  ; a tenth of a second
LONGEST_REST     EQU 10 * 60 * 60       ; ten minutes. Longer makes no difference

.data?

PUBLIC clockTimer                       ; main.asm waits for this
PUBLIC now, ticksPerSecond, ticksPerStep

ALIGN 8
clockTimer      QWORD ?
ticksPerSecond  QWORD ?                 ; how fast Windows' stopwatch counts
ticksPerStep    QWORD ?
lastStep        QWORD ?                 ; when the latest step was due
now             QWORD ?                 ; the last time anyone looked
wakeTime        QWORD ?

.code

; ----------------------------------------------------------------------------
; startClock - find out how fast the stopwatch runs, and create the timer
;
; Inputs:  none
; Output:  rax = 0 if it failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and the data above
; ----------------------------------------------------------------------------
startClock PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    WINCALL QueryPerformanceFrequency, ADDR ticksPerSecond

    ; div divides the 16-byte number in rdx:rax, so rdx must be cleared first.
    ; The answer goes to rax and the remainder to rdx.
    mov     rax, ticksPerSecond
    xor     edx, edx
    mov     ecx, STEPS_PER_SECOND
    div     rcx
    mov     ticksPerStep, rax

    ; An ordinary wait for 16 ms can take twice that. This kind of timer is
    ; accurate, and needs Windows 10 version 1803 (2018) or newer.
    WINCALL CreateWaitableTimerExW, 0, 0, CREATE_WAITABLE_TIMER_HIGH_RESOLUTION, TIMER_ALL_ACCESS
    mov     clockTimer, rax

    add     rsp, 28h
    ret
startClock ENDP


; ----------------------------------------------------------------------------
; resetClock - start counting from this moment
;
; Call this when the pet starts moving after a rest, or the whole rest would
; count as time spent falling.
;
; Inputs:  none
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, lastStep
; ----------------------------------------------------------------------------
resetClock PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    WINCALL QueryPerformanceCounter, ADDR lastStep
    add     rsp, 28h
    ret
resetClock ENDP


; ----------------------------------------------------------------------------
; stepsDue - how many steps should have happened since the last time we asked?
;
; There are two answers. The world must not jump, so it gets a few steps at the
; most. But when nothing moves we sleep for up to a second, and the raccoon has
; to know how long that was, or it would hardly ever blink.
;
; Inputs:  none
; Output:  eax = steps for the world to take, often 0 or 1
;          edx = steps that really passed
; Changes: rcx, r8 to r11, xmm0 to xmm5, flags, now, lastStep
; ----------------------------------------------------------------------------
stepsDue PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    WINCALL QueryPerformanceCounter, ADDR now
    mov     rax, now
    sub     rax, lastStep
    xor     edx, edx
    div     ticksPerStep

    cmp     rax, MAX_CATCH_UP
    ja      tooLate

    ; Move lastStep on by whole steps only. The part of a step left over stays
    ; on the clock, so no time is ever lost to rounding.
    mov     rcx, rax
    imul    rcx, ticksPerStep
    add     lastStep, rcx
    mov     edx, eax
    add     rsp, 28h
    ret

tooLate:
    ; We were asleep, or a menu was open. Carry on from here, instead of
    ; rushing through everything that was missed.
    mov     rcx, now
    mov     lastStep, rcx
    mov     edx, LONGEST_REST
    cmp     rax, rdx
    cmovb   edx, eax
    mov     eax, 1
    add     rsp, 28h
    ret
stepsDue ENDP


; ----------------------------------------------------------------------------
; wakeAfter - set the timer to go off when some more steps are due
;
; Aiming for the exact moment, and not just "16 ms from now", means that waking
; up slightly late once does not make every later step late as well.
;
; Inputs:  ecx = how many steps from the latest one
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, now, wakeTime
; ----------------------------------------------------------------------------
wakeAfter PROC FRAME
    ; SetWaitableTimer takes 6 arguments: 20h + 2 * 8 = 30h, plus 8 for
    ; alignment.
    sub     rsp, 38h
    .allocstack 38h
    .endprolog

    mov     eax, ecx
    imul    rax, ticksPerStep
    add     rax, lastStep
    mov     wakeTime, rax               ; when to wake up, on the stopwatch
    WINCALL QueryPerformanceCounter, ADDR now
    mov     rax, wakeTime
    sub     rax, now                    ; rax = ticks left until then
    jns     stillTime
    xor     eax, eax                    ; already late, so wake at once
stillTime:
    ; The timer counts in units of 100 nanoseconds, 10 million to a second. A
    ; negative number means "from now". A positive one would be a date.
    mov     ecx, 10000000
    mul     rcx
    div     ticksPerSecond
    neg     rax
    mov     wakeTime, rax
    WINCALL SetWaitableTimer, clockTimer, ADDR wakeTime, 0, 0, 0, 0

    add     rsp, 38h
    ret
wakeAfter ENDP

END
