; ============================================================================
; save.asm - the one thing Raxcoon writes to your PC
;
; One file of 24 bytes, in your own folder for program data. It says which night
; comes next, which hat the raccoon wears, how many doughnuts it has, and how many
; stars. Delete it to start over. Nothing else is in it, and there is no other file.
;
; If anything goes wrong here, nobody hears about it. A raccoon that forgets is
; better than one that complains.
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN bestStars:BYTE                   ; in nights.asm
EXTERN hatWon:DWORD
EXTERN night:DWORD
EXTERN nightCount:DWORD
EXTERN wearHat:PROC
EXTERN stashed:DWORD                    ; in stash.asm

NAME_ROOM       EQU 260                 ; letters. Windows allows no more in a path
MARKER          EQU "1xaR"              ; "Rax1", the way numbers are in memory. If
                                        ; the file ever changes, make it a 2
ALL_STARS       EQU 3

; What is in the file.
PROGRESS STRUCT
    mark            DWORD ?             ; MARKER, or it is not ours
    nextNight       DWORD ?             ; 0 is the first
    hat             DWORD ?             ; the night it was won in, from 1. 0 is none
    doughnuts       DWORD ?
    stars           BYTE NIGHT_ROOM DUP (?)
PROGRESS ENDS
.ERRNZ SIZEOF PROGRESS - 24

.const

; Windows replaces the part between the percent signs by the folder that it keeps
; for programs like us. Two bytes for each letter, because a user can be called
; anything, in any language.
ALIGN 2
saveName        DW "%","L","O","C","A","L","A","P","P","D","A","T","A","%"
                DW "\","R","a","x","c","o","o","n",".","s","a","v","e",0

.data?

ALIGN 8
savePath        WORD NAME_ROOM DUP (?)
saved           PROGRESS <>
moved           DWORD ?                 ; how many bytes Windows read or wrote

.code

; ----------------------------------------------------------------------------
; openSave - open the save file
;
; Inputs:  ecx = what we want to do with it
;          edx = what to do if it is not there
; Output:  rax = its handle, or 0 if it failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, savePath
; ----------------------------------------------------------------------------
openSave PROC FRAME
    push    rbx
    .pushreg rbx
    push    rsi
    .pushreg rsi
    sub     rsp, 48h                    ; CreateFileW takes 7 arguments
    .allocstack 48h
    .endprolog
    mov     ebx, ecx                    ; ebx = what we want to do
    mov     esi, edx                    ; esi = what if

    ; This answers with the number of letters, counting the 0 at the end. If there is
    ; not enough room, it says how many it would need, and the path is no good.
    WINCALL ExpandEnvironmentStringsW, ADDR saveName, ADDR savePath, NAME_ROOM
    dec     eax                         ; now "failed" is the largest number of all
    cmp     eax, NAME_ROOM
    jae     failed
    WINCALL CreateFileW, ADDR savePath, rbx, FILE_SHARE_READ, 0, rsi, FILE_ATTRIBUTE_NORMAL, 0
    cmp     rax, INVALID_HANDLE_VALUE
    jne     done
failed:
    xor     eax, eax
done:
    add     rsp, 48h
    pop     rsi
    pop     rbx
    ret
openSave ENDP


; ----------------------------------------------------------------------------
; loadGame - remember the last time, if there was one
;
; Anybody can write to that file. So believe nothing in it before all of it makes
; sense. A night that does not exist would make us read past the end of a table.
;
; Inputs:  none
; Output:  night, hatWon, stashed, bestStars, pet.top, or no change at all
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
loadGame PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 30h                    ; ReadFile takes 5 arguments
    .allocstack 30h
    .endprolog
    mov     ecx, GENERIC_READ
    mov     edx, OPEN_EXISTING
    call    openSave
    test    rax, rax
    jz      done                        ; this is the first time
    mov     rbx, rax
    mov     moved, 0
    WINCALL ReadFile, rbx, ADDR saved, SIZEOF PROGRESS, ADDR moved, 0
    WINCALL CloseHandle, rbx

    cmp     moved, SIZEOF PROGRESS
    jne     done
    cmp     saved.mark, MARKER
    jne     done
    mov     eax, nightCount
    cmp     saved.nextNight, eax
    jae     done                        ; this also catches negative numbers
    cmp     saved.hat, eax
    ja      done
    cmp     saved.doughnuts, 0
    jl      done
    lea     rdx, saved.stars
    mov     ecx, NIGHT_ROOM
nextStars:
    cmp     byte ptr [rdx + rcx - 1], ALL_STARS
    ja      done
    dec     ecx
    jnz     nextStars

    mov     eax, saved.nextNight
    mov     night, eax
    mov     eax, saved.doughnuts
    mov     stashed, eax
    mov     rax, qword ptr saved.stars  ; all eight at once
    mov     qword ptr bestStars, rax
    mov     ecx, saved.hat
    call    wearHat
done:
    add     rsp, 30h
    pop     rbx
    ret
loadGame ENDP


; ----------------------------------------------------------------------------
; saveGame - write it all down
;
; Call this when a night is over, and never on the way out. Programs do not always
; get to say goodbye.
;
; Inputs:  night, hatWon, stashed, bestStars
; Output:  the file
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
saveGame PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 30h                    ; WriteFile takes 5 arguments
    .allocstack 30h
    .endprolog
    mov     saved.mark, MARKER
    mov     eax, night
    mov     saved.nextNight, eax
    mov     eax, hatWon
    mov     saved.hat, eax
    mov     eax, stashed
    mov     saved.doughnuts, eax
    mov     rax, qword ptr bestStars
    mov     qword ptr saved.stars, rax

    ; The file always has the same size. So write over the old one, and never empty it
    ; first. Then there is no moment at which a power cut would take everything.
    mov     ecx, GENERIC_WRITE
    mov     edx, OPEN_ALWAYS
    call    openSave
    test    rax, rax
    jz      done                        ; a full disk, for example. So be it
    mov     rbx, rax
    WINCALL WriteFile, rbx, ADDR saved, SIZEOF PROGRESS, ADDR moved, 0
    WINCALL CloseHandle, rbx
done:
    add     rsp, 30h
    pop     rbx
    ret
saveGame ENDP

END
