; ============================================================================
; win64.inc - constants and macros shared by every source file
; ============================================================================

; ---- MessageBox ------------------------------------------------------------
MB_OK               EQU 0
MB_YESNO            EQU 4
MB_ICONINFORMATION  EQU 40h
IDYES               EQU 6
IDNO                EQU 7

; ---- Windows functions -----------------------------------------------------
; EXTERN tells the assembler "this exists, the linker will find it".
; The linker finds it in kernel32.lib or user32.lib.
EXTERN ExitProcess:PROC
EXTERN MessageBoxA:PROC


; ----------------------------------------------------------------------------
; WINCALL function, arg1, arg2, ...
;
; Calls a Windows function using the x64 calling convention, so the rules are
; written down once instead of being retyped at every call.
;
;   Arguments 1 to 4 go in rcx, rdx, r8, r9.
;   Arguments 5 and up go on the stack, starting at [rsp+20h].
;   Write "ADDR name" to pass the address of something, not its value.
;
; Example:
;   WINCALL MessageBoxA, 0, ADDR text, ADDR title, MB_OK
;
; The macro never moves rsp. The procedure using it must reserve the space
; once, at its start: 32 bytes of shadow space, plus 8 for each argument past
; the fourth, plus whatever keeps rsp a multiple of 16.
;
; Three traps:
;   1. Arguments load left to right. If rcx holds something you want to pass
;      as argument 2, argument 1 has already overwritten it. Save it first.
;   2. Arguments 5 and up must be a register or a small number. x64 has no
;      instruction that copies memory straight to memory.
;   3. The function you call may destroy rax, rcx, rdx, r8 to r11 and
;      xmm0 to xmm5. Only the other registers survive.
;
; Output:  whatever the function returns, in rax
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
WINCALL MACRO function:REQ, args:VARARG
    LOCAL stackOk, argIndex

    argIndex = 0
    FOR arg, <args>
        argIndex = argIndex + 1
        IF argIndex EQ 1
            LOADARG rcx, <arg>
        ELSEIF argIndex EQ 2
            LOADARG rdx, <arg>
        ELSEIF argIndex EQ 3
            LOADARG r8, <arg>
        ELSEIF argIndex EQ 4
            LOADARG r9, <arg>
        ELSE
            mov     qword ptr [rsp + (argIndex - 1) * 8], arg
        ENDIF
    ENDM

    ; A misaligned stack often crashes much later, deep inside Windows, where
    ; the cause is hard to see. Debug builds stop right here instead.
    IFDEF DEBUG
        test    rsp, 0Fh
        jz      stackOk
        int     3
      stackOk:
    ENDIF

    call    function
ENDM


; ----------------------------------------------------------------------------
; LOADARG register, value
;
; Helper for WINCALL. Picks the right instruction for one argument:
;   ADDR name   lea, which computes an address without reading memory
;   0           xor, the shortest way to make a register zero
;   the rest    mov
; ----------------------------------------------------------------------------
LOADARG MACRO register:REQ, value:REQ
    LOCAL addrAt, target

    addrAt INSTR <value>, <ADDR >
    IF addrAt EQ 1
        target SUBSTR <value>, 6
        lea     register, target
    ELSE
        IFIDN <value>, <0>
            xor     register, register
        ELSE
            mov     register, value
        ENDIF
    ENDIF
ENDM
