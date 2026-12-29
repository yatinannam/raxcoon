; ============================================================================
; ears.asm - writes down what the raccoon wants to play, and plays nothing
;
; The virtual machines that test the raccoon have no loudspeakers. So for some
; checks, tools\smoke.ps1 puts this next to the raccoon under the name
; winmm.dll, and Windows loads it in place of its own. Each call adds one line
; of three numbers to the file heard.bin in the current folder.
; ============================================================================

INCLUDE win64.inc

EXTERN CloseHandle:PROC
EXTERN CreateFileA:PROC
EXTERN WriteFile:PROC

FILE_APPEND_DATA EQU 4
SHARE_ALL        EQU 7                  ; let the test read it meanwhile
OPEN_ALWAYS      EQU 4                  ; and create it if it is not there

.const

fileName        DB "heard.bin", 0

.data?

ALIGN 8
heardWhen       QWORD ?                 ; the stopwatch
heardWhat       QWORD ?                 ; the number of a recording, or an address
heardHow        QWORD ?                 ; the flags
written         DWORD ?

.code

; ----------------------------------------------------------------------------
; PlaySoundA - looks like the one in Windows, from the outside
;
; Inputs:  rcx = the sound, rdx = whose, r8d = flags
; Output:  eax = 1, as if it were playing now
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
PlaySoundA PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 40h                    ; CreateFileA takes 7 arguments
    .allocstack 40h
    .endprolog
    mov     heardWhat, rcx
    mov     r8d, r8d                    ; the upper half may hold anything
    mov     heardHow, r8
    WINCALL QueryPerformanceCounter, ADDR heardWhen
    WINCALL CreateFileA, ADDR fileName, FILE_APPEND_DATA, SHARE_ALL, 0, OPEN_ALWAYS, 0, 0
    mov     rbx, rax
    WINCALL WriteFile, rbx, ADDR heardWhen, 24, ADDR written, 0
    WINCALL CloseHandle, rbx
    mov     eax, 1
    add     rsp, 40h
    pop     rbx
    ret
PlaySoundA ENDP

END
