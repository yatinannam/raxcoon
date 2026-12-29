; ============================================================================
; sprites.asm - turns the packed drawings into pixels
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

.const

PUBLIC palette, spriteBox, spriteIdle

; build.ps1 makes this file from the drawings in the sprites folder. It holds
; the colours, and one block of 512 bytes for each drawing.
INCLUDE sprites.inc

.code

; ----------------------------------------------------------------------------
; drawSprite - unpack a sprite into a picture, at twice its size
;
; A sprite stores colour numbers from 0 to 15, not colours. Those fit in half a
; byte, so each byte holds two pixels. The left one is in the upper half.
;
; Calls nothing and uses no stack, so it needs no setup at the start.
;
; Inputs:  rcx = address of the picture's first pixel, PET_SIZE by PET_SIZE
;          rdx = address of the sprite
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, flags
; ----------------------------------------------------------------------------
drawSprite PROC
    lea     r8, palette
    mov     r9d, SPRITE_SIZE            ; r9d = rows left

nextRow:
    xor     r10d, r10d                  ; r10d = column, counting from the left

nextPixel:
    mov     r11d, r10d
    shr     r11d, 1                     ; two pixels per byte
    movzx   eax, byte ptr [rdx + r11]
    test    r10d, 1                     ; an odd column is the right one of a pair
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
    ret
drawSprite ENDP

END
