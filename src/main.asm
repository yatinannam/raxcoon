; ============================================================================
; main.asm - where Raxcoon starts, and the loop it spends its life in
; ============================================================================

INCLUDE win64.inc

EXTERN createMainWindow:PROC            ; in window.asm
EXTERN createTray:PROC                  ; in tray.asm
EXTERN removeTray:PROC

LIFETIME_MS     EQU 60000               ; the emergency exit fires after this long

.const

; "Local\" means one per logged-in user, not one per computer.
onlyOneName     DB "Local\RaxcoonIsHome", 0

; .data? is memory that starts out as zeros. It takes no room in the .exe.
.data?

nextMessage     MSG <>

.code

; ----------------------------------------------------------------------------
; start - the first instruction Windows runs in our program
;
; Inputs:  none
; Output:  never returns. The process exit code is 0 after a normal close,
;          1 if something could not be set up or the message loop broke,
;          2 if the emergency exit ended the program,
;          3 if a raccoon was already running.
; Changes: everything, which is fine because nobody is waiting for us
; ----------------------------------------------------------------------------
start PROC FRAME
    ; CreateThread takes 6 arguments, so two go on the stack:
    ; 20h of shadow space + 2 * 8 = 30h, plus 8 for alignment.
    sub     rsp, 38h
    .allocstack 38h
    .endprolog

    ; Only one raccoon at a time. A mutex is an object with a name that every
    ; program can see. If ours exists already, another copy made it. Windows
    ; removes it when that copy ends, however it ends.
    WINCALL CreateMutexA, 0, 0, ADDR onlyOneName
    test    rax, rax
    jz      failed
    WINCALL GetLastError                ; must come straight after the call
    cmp     eax, ERROR_ALREADY_EXISTS
    je      alreadyHome

    ; The ways out come before the way in. If either cannot be set up, the
    ; raccoon never appears.
    WINCALL CreateThread, 0, 0, ADDR emergencyExit, 0, 0, 0
    test    rax, rax
    jz      failed
    call    createTray
    test    eax, eax
    jz      failed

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
    call    removeTray
    ; The number given to PostQuitMessage arrives here in wParam.
    WINCALL ExitProcess, nextMessage.wParam

failed:
    call    removeTray
    WINCALL ExitProcess, 1

alreadyHome:
    WINCALL ExitProcess, 3

    ; ExitProcess never comes back. If that were ever untrue, stop here instead
    ; of running whatever bytes come next.
    int     3
start ENDP


; ----------------------------------------------------------------------------
; emergencyExit - end the program after LIFETIME_MS, whatever else is going on
;
; This runs on its own thread: a second worker inside our program, with its own
; registers and its own stack. If the main thread gets stuck, this one still
; wakes up on time and ends the whole program.
;
; It stays until the tray icon has a Quit that is proven to work.
;
; Inputs:  none that we use
; Output:  never returns
; Changes: everything on its own thread, nothing on the main one
; ----------------------------------------------------------------------------
emergencyExit PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    WINCALL Sleep, LIFETIME_MS
    WINCALL ExitProcess, 2
    int     3
emergencyExit ENDP

END
