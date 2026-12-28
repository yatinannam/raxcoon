; ============================================================================
; main.asm - where Raxcoon starts, and the loop it spends its life in
; ============================================================================

INCLUDE win64.inc

EXTERN createMainWindow:PROC            ; in window.asm

; .data? is memory that starts out as zeros. It takes no room in the .exe.
.data?

nextMessage     MSG <>

.code

; ----------------------------------------------------------------------------
; start - the first instruction Windows runs in our program
;
; Inputs:  none
; Output:  never returns. The process exit code is 0 after a normal close,
;          1 if the window could not be opened or the message loop broke.
; Changes: everything, which is fine because nobody is waiting for us
; ----------------------------------------------------------------------------
start PROC FRAME
    ; 20h of shadow space, plus 8 to bring rsp back to a multiple of 16.
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    call    createMainWindow
    test    rax, rax
    jz      failed

messageLoop:
    ; GetMessageA sleeps until there is a message, so an idle raccoon costs
    ; nothing. The three zeros mean: any window, any kind of message.
    WINCALL GetMessageA, ADDR nextMessage, 0, 0, 0

    ; It has three kinds of answer, not two. Treating -1 as "there is a
    ; message" would loop forever on an error, at full speed.
    test    eax, eax
    jz      quit                        ; 0: time to quit
    js      failed                      ; negative: something went wrong

    WINCALL DispatchMessageA, ADDR nextMessage
    jmp     messageLoop

quit:
    ; The number given to PostQuitMessage arrives here in wParam.
    WINCALL ExitProcess, nextMessage.wParam

failed:
    WINCALL ExitProcess, 1

    ; ExitProcess never comes back. If that were ever untrue, stop here instead
    ; of running whatever bytes come next.
    int     3
start ENDP

END
