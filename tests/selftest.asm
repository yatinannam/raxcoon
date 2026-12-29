; ============================================================================
; selftest.asm - checks the parts that need no screen
;
; build.ps1 -Test links this with everything except main.asm, making a separate
; program. It opens no window. Its exit code is 0 if all is well, or the number
; of the first check that failed.
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN drawSprite:PROC                  ; in sprites.asm
EXTERN palette:DWORD
EXTERN physicsStep:PROC                 ; in physics.asm
EXTERN petY:DWORD
EXTERN petSpeed:DWORD
EXTERN petResting:DWORD
EXTERN floorY:DWORD

PIXEL           EQU 65536               ; one pixel, in fixed point

; Put the pet somewhere, moving at some speed, above some floor.
PLACE MACRO y, speed, floor
    mov     petY, y * PIXEL
    mov     petSpeed, speed * PIXEL
    mov     floorY, floor * PIXEL
    mov     petResting, 0
ENDM

; End the program with this number if the two are not equal.
EXPECT MACRO number, value, wanted
    LOCAL ok
    cmp     value, wanted
    je      ok
    WINCALL ExitProcess, number
  ok:
ENDM

.const

; A sprite with colour 1 in its first pixel, colour 2 in its last, and nothing
; in between.
testSprite      DB 10h, SPRITE_SIZE * SPRITE_SIZE / 2 - 2 DUP (0), 02h

.data?

picture         DWORD PET_SIZE * PET_SIZE DUP (?)
afterPicture    DWORD ?                 ; must not be touched

.code

start PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    ; 1 and 2: a long fall ends exactly on the floor.
    PLACE   0, 0, 500
    call    fallUntilResting
    EXPECT  1, eax, 1
    EXPECT  2, petY, 500 * PIXEL

    ; 3 and 4: a pet at rest stays at rest, without shaking.
    call    physicsStep
    EXPECT  3, petY, 500 * PIXEL
    EXPECT  4, petResting, 1

    ; 5: far too fast, and one step before the floor. It must not pass through.
    PLACE   499, 10000, 500
    call    physicsStep
    EXPECT  5, petY, 500 * PIXEL

    ; 6: one step of falling from rest moves it by GRAVITY, and no more.
    PLACE   0, 0, 500
    call    physicsStep
    EXPECT  6, petY, 0A000h

    ; 7 and 8: positions above the top of the main screen are negative.
    PLACE   -900, 0, -100
    call    fallUntilResting
    EXPECT  7, eax, 1
    EXPECT  8, petY, -100 * PIXEL

    ; 9: the floor rises past the pet, so the pet is lifted onto it.
    PLACE   500, 0, 300
    call    physicsStep
    EXPECT  9, petY, 300 * PIXEL

    ; 10 and 11: the floor drops away, so the pet falls again.
    PLACE   300, 0, 500
    call    fallUntilResting
    EXPECT  10, eax, 1
    EXPECT  11, petY, 500 * PIXEL

    ; 12 to 17: a sprite is drawn at twice its size, with the left and right
    ; pixels of a byte the right way round, and nothing past the end.
    mov     afterPicture, 12345678h
    WINCALL drawSprite, ADDR picture, ADDR testSprite
    mov     eax, palette + 4
    EXPECT  12, picture, eax
    mov     eax, palette + 4
    EXPECT  13, picture + (PET_SIZE + 1) * 4, eax
    EXPECT  14, picture + 2 * 4, 0
    EXPECT  15, picture + 2 * PET_SIZE * 4, 0
    mov     eax, palette + 8
    EXPECT  16, picture + (PET_SIZE * PET_SIZE - 1) * 4, eax
    EXPECT  17, afterPicture, 12345678h

    WINCALL ExitProcess, 0
    int     3
start ENDP

; ----------------------------------------------------------------------------
; fallUntilResting - take steps until the pet rests, but give up after 1000
;
; Inputs:  the pet
; Output:  eax = 1 if it came to rest, 0 if it never did
; Changes: rcx, rdx, r8, flags, and the pet
; ----------------------------------------------------------------------------
fallUntilResting PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     r8d, 1000                   ; physicsStep leaves r8 alone
again:
    call    physicsStep
    mov     eax, petResting
    test    eax, eax
    jnz     done
    dec     r8d
    jnz     again
done:
    add     rsp, 28h
    ret
fallUntilResting ENDP

END
