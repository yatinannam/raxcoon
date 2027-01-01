; ============================================================================
; main.asm - where Raxcoon starts, and the loop it spends its life in
; ============================================================================

INCLUDE win64.inc

EXTERN clockTimer:QWORD                 ; in clock.asm
EXTERN resetClock:PROC
EXTERN startClock:PROC
EXTERN startPhysics:PROC                ; in physics.asm
EXTERN updateWorld:PROC
EXTERN createBox:PROC                   ; in box.asm
EXTERN createFlood:PROC                 ; in flood.asm
EXTERN createGame:PROC                  ; in game.asm
EXTERN makeSounds:PROC                  ; in sound.asm
EXTERN openSounds:PROC
EXTERN createPortals:PROC               ; in portals.asm
EXTERN loadGame:PROC                    ; in save.asm
EXTERN createStash:PROC                 ; in stash.asm
EXTERN showStash:PROC
EXTERN createCanvas:PROC                ; in window.asm
EXTERN createPet:PROC
EXTERN createTray:PROC                  ; in tray.asm
EXTERN removeTray:PROC
EXTERN trayIcon:NOTIFYICONDATA

CHECK_EVERY_MS  EQU 5000                ; how often the watchdog looks
PATIENCE_MS     EQU 10000               ; how long it waits for an answer
LOAD_CONFIG_SIZE EQU 148                ; Windows ignores a shorter one. We tried 112

.const

; "Local\" means one per logged-in user, not one per computer.
onlyOneName     DB "Local\RaxcoonIsHome", 0

; Windows looks for the DLLs of a program next to the .exe first. In a downloads
; folder, that could be anybody's DLL. The linker looks for this name, and
; build.ps1 lets it fill in "only from the Windows folder". The rest stays 0.
PUBLIC _load_config_used
ALIGN 8
_load_config_used DD LOAD_CONFIG_SIZE
                DB LOAD_CONFIG_SIZE - 4 DUP (0)

; .data? is memory that starts out as zeros. It takes no room in the .exe.
.data?

nextMessage     MSG <>

.code

; ----------------------------------------------------------------------------
; start - the first instruction Windows runs in our program
;
; Inputs:  none
; Output:  never returns. The process exit code is 0 after a normal close,
;          1 if something could not be set up or the main loop broke,
;          2 if the watchdog ended the program because it was stuck,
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

    ; The ways out come before the way in: Quit for you, and the watchdog in
    ; case Quit is stuck. If either cannot be set up, the raccoon never appears.
    call    createTray
    test    eax, eax
    jz      failed
    WINCALL CreateThread, 0, 0, ADDR watchdog, 0, 0, 0
    test    rax, rax
    jz      failed

    call    startClock
    test    rax, rax
    jz      failed
    call    makeSounds
    call    openSounds
    call    startPhysics
    test    eax, eax
    jz      failed
    call    loadGame                    ; before anybody gets painted, for the hat
    call    createCanvas
    test    rax, rax
    jz      failed
    ; A new window goes in front of the older ones. The raccoon has to come after
    ; the portals, or they would hide it. And the bin has to come after the
    ; raccoon, or a big furry head would hide the countdown. And the water comes last,
    ; because everybody gets wet.
    call    createBox
    test    rax, rax
    jz      failed
    call    createPortals
    test    rax, rax
    jz      failed
    call    createStash
    test    rax, rax
    jz      failed
    call    createPet
    test    rax, rax
    jz      failed
    call    createGame
    test    rax, rax
    jz      failed
    call    createFlood
    test    rax, rax
    jz      failed
    call    showStash                   ; what it has won the last time, if anything
    call    resetClock

mainLoop:
    ; First deal with every message that is waiting. PeekMessageA does not wait
    ; for one. It returns 0 when there are none left.
    WINCALL PeekMessageA, ADDR nextMessage, 0, 0, 0, PM_REMOVE
    test    eax, eax
    jz      allRead
    cmp     nextMessage.message, WM_QUIT
    je      quit
    WINCALL DispatchMessageA, ADDR nextMessage
    jmp     mainLoop

allRead:
    call    updateWorld

    ; Sleep until the timer says a step is due, or a message arrives, whichever
    ; comes first. When all is still, the timer is a whole second away.
    WINCALL MsgWaitForMultipleObjectsEx, 1, ADDR clockTimer, INFINITE, QS_ALLINPUT, MWMO_INPUTAVAILABLE
    ; If waiting fails, going round again would mean spinning at full speed.
    cmp     eax, WAIT_FAILED
    jne     mainLoop
    jmp     failed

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
; watchdog - end the program if it gets stuck
;
; This runs on its own thread: a second worker inside our program, with its own
; registers and its own stack. Every few seconds it sends the main thread an
; empty message. A healthy main thread answers at once. One that is stuck does
; not, and then neither the raccoon nor Quit would work, so end everything.
;
; Inputs:  none that we use
; Output:  never returns
; Changes: everything on its own thread, nothing on the main one
; ----------------------------------------------------------------------------
watchdog PROC FRAME
    ; SendMessageTimeoutA takes 7 arguments: 20h + 3 * 8 = 38h, which already
    ; ends in the 8 we need.
    sub     rsp, 38h
    .allocstack 38h
    .endprolog

lookAgain:
    WINCALL Sleep, CHECK_EVERY_MS
    ; Returns 0 if no answer came in time. An open menu is not a problem,
    ; because Windows keeps answering messages while it waits for a choice.
    WINCALL SendMessageTimeoutA, trayIcon.hWnd, WM_NULL, 0, 0, SMTO_NORMAL, PATIENCE_MS, 0
    test    rax, rax
    jnz     lookAgain

    WINCALL ExitProcess, 2
    int     3
watchdog ENDP

END
