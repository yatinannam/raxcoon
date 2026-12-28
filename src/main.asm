; ============================================================================
; main.asm - where Raxcoon starts
;
; Milestone 0: prove the tools work by showing one message box.
; ============================================================================

INCLUDE win64.inc

; .const is read-only memory. Writing to it by accident crashes at once, which
; beats silently changing a string.
.const

; Windows expects text to end with a zero byte. Forget it and the message box
; keeps printing whatever happens to sit next in memory.
greetingTitle   DB "Raxcoon", 0
greetingText    DB "A raccoon has moved in.", 13, 10
                DB "It is still unpacking.", 0

.code

; ----------------------------------------------------------------------------
; start - the first instruction Windows runs in our program
;
; There is no main() and no C runtime, so nothing has run before this.
;
; Inputs:  none
; Output:  never returns. The process exit code is 0 if the box was shown,
;          1 if Windows could not show it.
; Changes: everything, which is fine because nobody is waiting for us
; ----------------------------------------------------------------------------
start PROC FRAME
    ; On entry rsp is 8 past a multiple of 16, because the call that got us
    ; here pushed an 8-byte return address. 28h (40) is 32 bytes of shadow
    ; space plus the 8 that brings rsp back to a multiple of 16.
    sub     rsp, 28h
    .allocstack 28h                 ; tells Windows how to undo the line above
    .endprolog

    ; The first argument is the owner window. We have none yet, so 0.
    WINCALL MessageBoxA, 0, ADDR greetingText, ADDR greetingTitle, MB_OK or MB_ICONINFORMATION

    ; MessageBoxA returns the button that was pressed, or 0 if it failed.
    test    eax, eax
    jz      failed

    ; YOUR TURN
    ; Give the raccoon an opinion.
    ;   1. Change MB_OK above to MB_YESNO, and make the text a question.
    ;   2. Right here, eax holds IDYES or IDNO. Compare it with IDNO, and if
    ;      it matches, show a second message box with a disappointed reply.
    ; You need: cmp, jne, a label, and two new strings in .const.
    ; Hint: "jne somewhere" jumps when the two things compared were different.

    WINCALL ExitProcess, 0

failed:
    WINCALL ExitProcess, 1

    ; ExitProcess never comes back. If that were ever untrue, stop here instead
    ; of running whatever bytes come next.
    int     3
start ENDP

END
