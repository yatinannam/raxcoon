; ============================================================================
; ears.asm - writes down what the raccoon wants to play, and plays nothing
;
; The virtual machines that test the raccoon have no loudspeakers. So for some
; checks, tools\smoke.ps1 puts this next to the raccoon under the name
; winmm.dll, and Windows loads it in place of its own. Each sound that starts or
; gets stopped adds one line of three numbers to the file heard.bin in the
; current folder.
;
; The raccoon connects its sounds in the order of their numbers. So here, a
; connection is simply the number of the sound, plus 1.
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
heardWhat       QWORD ?                 ; the sound, plus 100h if it was stopped
heardWhere      QWORD ?                 ; the address of its samples
written         DWORD ?
connections     DWORD ?
ALIGN 8
looping         QWORD ?                 ; the WAVEHDR of the silence

.code

; ----------------------------------------------------------------------------
; note - add one line to the file
;
; Inputs:  rcx = the sound, plus 100h if it was stopped
;          rdx = the address of its samples
; Output:  eax = 0, as if everything went well
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
note PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 40h                    ; CreateFileA takes 7 arguments
    .allocstack 40h
    .endprolog
    mov     heardWhat, rcx
    mov     heardWhere, rdx
    WINCALL QueryPerformanceCounter, ADDR heardWhen
    WINCALL CreateFileA, ADDR fileName, FILE_APPEND_DATA, SHARE_ALL, 0, OPEN_ALWAYS, 0, 0
    mov     rbx, rax
    WINCALL WriteFile, rbx, ADDR heardWhen, 24, ADDR written, 0
    WINCALL CloseHandle, rbx
    xor     eax, eax
    add     rsp, 40h
    pop     rbx
    ret
note ENDP

; ----------------------------------------------------------------------------
; These look like the ones in Windows, from the outside. A WAVEHDR has the
; address of the samples at its start, and its flags 24 bytes further on.
; ----------------------------------------------------------------------------
waveOutOpen PROC
    inc     connections
    mov     eax, connections
    mov     [rcx], rax
    xor     eax, eax
    ret
waveOutOpen ENDP

waveOutPrepareHeader PROC
    xor     eax, eax
    ret
waveOutPrepareHeader ENDP

waveOutClose PROC
    xor     eax, eax
    ret
waveOutClose ENDP

; Only the silence loops, and it goes on until someone stops it. Everything else
; is over at once here.
waveOutWrite PROC
    mov     eax, [rdx + 24]
    test    eax, WHDR_LOOP
    jz      once
    or      dword ptr [rdx + 24], WHDR_INQUEUE
    mov     looping, rdx
once:
    dec     rcx
    mov     rdx, [rdx]
    jmp     note
waveOutWrite ENDP

waveOutReset PROC
    mov     rdx, looping
    and     dword ptr [rdx + 24], NOT WHDR_INQUEUE
    add     rcx, 100h - 1
    xor     edx, edx
    jmp     note
waveOutReset ENDP

END
