; ============================================================================
; sprites.asm - turns the packed drawings into pixels, and writes on them
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

.const

PUBLIC palette, spriteBin, spriteBox, spriteIdle, spriteSnack, spriteWalk

TEXT_COLOUR     EQU 7                   ; W in palette.txt
TEXT_TOP        EQU 2                   ; pixels from the top of the picture

; build.ps1 makes this file from the drawings in the sprites folder. It holds
; the colours, and one block of 512 bytes for each drawing.
INCLUDE sprites.inc

; Letters of 3 by 5 dots, row by row from the top. A 7 is 111 001 001 010 010:
; a bar on top, and a leg.
ALIGN 2
font            DW 111101101101111b     ; 0
                DW 010110010010111b     ; 1
                DW 111001111100111b     ; 2
                DW 111001111001111b     ; 3
                DW 101101111001001b     ; 4
                DW 111100111001111b     ; 5
                DW 111100111101111b     ; 6
                DW 111001001010010b     ; 7
                DW 111101111101111b     ; 8
                DW 111101111001111b     ; 9
                DW 010101111101101b     ; A
                DW 101101101111101b     ; W
                DW 101101010010010b     ; Y

.code

; ----------------------------------------------------------------------------
; drawSprite - unpack a sprite into a picture, at twice its size
;
; A sprite stores colour numbers from 0 to 15, not colours. Those fit in half a
; byte, so each byte holds two pixels. The left one is in the upper half.
;
; Inputs:  rcx = address of the picture's first pixel, PET_SIZE by PET_SIZE
;          rdx = address of the sprite
;          r8d = 1 to mirror it, otherwise 0
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, flags
; ----------------------------------------------------------------------------
drawSprite PROC FRAME
    push    rbx
    .pushreg rbx
    .endprolog

    ; To mirror a row, read column 31 - n in place of n. For numbers from 0 to
    ; 31 that is the same as flipping all five bits, and xor with 31 does so.
    ; xor with 0 changes nothing, so the loop can always do it.
    imul    ebx, r8d, SPRITE_SIZE - 1   ; ebx = 31 or 0
    lea     r8, palette
    mov     r9d, SPRITE_SIZE            ; r9d = rows left

nextRow:
    xor     r10d, r10d                  ; r10d = column, counting from the left

nextPixel:
    mov     r11d, r10d
    xor     r11d, ebx                   ; r11d = column in the sprite
    mov     eax, r11d
    shr     eax, 1                      ; two pixels per byte
    movzx   eax, byte ptr [rdx + rax]
    test    r11d, 1                     ; an odd column is the right one of a pair
    jnz     rightOne
    shr     eax, 4                      ; bring the upper half down
rightOne:
    and     eax, 0Fh                    ; keep one half only
    mov     eax, [r8 + rax * 4]         ; look up the colour, 4 bytes each

    ; YOUR TURN
    ; Make a ghost raccoon, half see-through.
    ;   1. Here, eax is a colour: alpha, red, green, blue, one byte each. Set
    ;      alpha to half with these two lines, then build and run:
    ;          and eax, 00FFFFFFh
    ;          or  eax, 80000000h
    ;      It comes out far too bright, and in a grey box.
    ;   2. Windows expects red, green and blue to be multiplied by alpha
    ;      already. Replace both lines with "shr eax, 1", which halves
    ;      everything, and "and eax, 7F7F7F7Fh", which removes the bits that
    ;      fell from each byte into the next.
    ; This is called premultiplied alpha. Forgetting it is the classic bug.

    ; Every pixel becomes a block of two by two.
    mov     [rcx], eax
    mov     [rcx + 4], eax
    mov     [rcx + PET_SIZE * 4], eax       ; one row further down
    mov     [rcx + PET_SIZE * 4 + 4], eax
    add     rcx, 8

    inc     r10d
    cmp     r10d, SPRITE_SIZE
    jl      nextPixel

    add     rcx, PET_SIZE * 4           ; the row below is already filled in
    add     rdx, SPRITE_SIZE / 2
    dec     r9d
    jnz     nextRow
    pop     rbx
    ret
drawSprite ENDP


; ----------------------------------------------------------------------------
; drawText - write a few big letters near the top of a picture
;
; Every dot becomes a block of 4 by 4 pixels. A letter is 3 dots wide, with one
; dot of space after it. So everything here moves in jumps of 4 pixels.
;
; Inputs:  rcx = address of the picture's first pixel, PET_SIZE by PET_SIZE
;          rdx = address of the text: how many letters, then their numbers
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0, flags
; ----------------------------------------------------------------------------
drawText PROC FRAME
    push    rbx
    .pushreg rbx
    push    rsi
    .pushreg rsi
    .endprolog

    ; Four pixels of 4 bytes are 16 bytes, which is exactly one xmm register.
    ; Fill one with the colour, and it paints a row of a block in one go.
    movd    xmm0, palette + TEXT_COLOUR * 4
    pshufd  xmm0, xmm0, 0               ; copy the first pixel to all four

    ; Centre it. n letters are 16n - 4 pixels wide, so start at 34 - 8n.
    movzx   r8d, byte ptr [rdx]         ; r8d = letters left
    mov     eax, r8d
    shl     eax, 3
    neg     eax
    add     eax, PET_SIZE / 2 + 2
    lea     rcx, [rcx + rax * 4 + TEXT_TOP * PET_SIZE * 4]
    lea     rbx, font

nextLetter:
    inc     rdx
    movzx   eax, byte ptr [rdx]
    movzx   eax, word ptr [rbx + rax * 2]
    shl     eax, 17                     ; move the first of 15 dots to the top bit
    mov     rsi, rcx                    ; rsi = where the next dot goes
    mov     r9d, 5                      ; r9d = rows left
nextDotRow:
    mov     r10d, 3                     ; r10d = dots left in this row
nextDot:
    ; Shifting pushes the top bit out, and it ends up in the carry flag. jnc
    ; jumps if that was a 0.
    shl     eax, 1
    jnc     noDot
    movups  xmmword ptr [rsi], xmm0
    movups  xmmword ptr [rsi + PET_SIZE * 4], xmm0
    movups  xmmword ptr [rsi + PET_SIZE * 8], xmm0
    movups  xmmword ptr [rsi + PET_SIZE * 12], xmm0
noDot:
    add     rsi, 16
    dec     r10d
    jnz     nextDot
    add     rsi, PET_SIZE * 16 - 48     ; four rows down, three dots back
    dec     r9d
    jnz     nextDotRow

    add     rcx, 64                     ; the next letter
    dec     r8d
    jnz     nextLetter
    pop     rsi
    pop     rbx
    ret
drawText ENDP

END
