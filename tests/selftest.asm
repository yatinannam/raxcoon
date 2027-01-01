; ============================================================================
; selftest.asm - checks the parts that need no screen
;
; build.ps1 -Test links this with everything except main.asm, making a separate
; program. It opens no window. Its exit code is 0 if all is well, or the number
; of the first check that failed.
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN box:ACTOR                        ; in box.asm
EXTERN boxHeld:DWORD
EXTERN boxLife:DWORD
EXTERN boxProc:PROC
EXTERN changeBox:PROC
EXTERN dropBox:PROC
EXTERN moveToward:PROC
EXTERN tidyBox:PROC
EXTERN headDrop:DWORD                   ; in brain.asm
EXTERN nowShowing:QWORD
EXTERN petState:DWORD
EXTERN quietTime:DWORD
EXTERN startFilm:PROC
EXTERN think:PROC
EXTERN awwText:BYTE                     ; in game.asm
EXTERN bin:ACTOR
EXTERN boredLeft:DWORD
EXTERN flight:DWORD
EXTERN gameState:DWORD
EXTERN hasSnack:DWORD
EXTERN homeward:DWORD
EXTERN randomState:DWORD
EXTERN sitLeft:DWORD
EXTERN snack:ACTOR
EXTERN propProc:PROC
EXTERN startRound:PROC
EXTERN updateGame:PROC
EXTERN walkPet:PROC
EXTERN yayText:BYTE
EXTERN openFlood:PROC                   ; in flood.asm
EXTERN seaDepth:DWORD
EXTERN seaPixels:QWORD
EXTERN updateFlood:PROC
EXTERN bestStars:BYTE                   ; in nights.asm
EXTERN feelShaking:PROC
EXTERN feelWindows:PROC
EXTERN hatWon:DWORD
EXTERN night:DWORD
EXTERN nightTitle:PROC
EXTERN snackDrop:DWORD
EXTERN floorY:DWORD                     ; in physics.asm
EXTERN followSurface:PROC
EXTERN hopOnBox:PROC
EXTERN pet:ACTOR
EXTERN physicsStep:PROC
EXTERN screenInfo:MONITORINFO
EXTERN updateActor:PROC
EXTERN portalHeld:QWORD                ; in portals.asm
EXTERN portalProc:PROC
EXTERN portalPair:ACTOR
EXTERN updatePortals:PROC
EXTERN loadGame:PROC                    ; in save.asm
EXTERN saveGame:PROC
EXTERN clearPicture:PROC                ; in sprites.asm
EXTERN drawSprite:PROC
EXTERN palette:DWORD
EXTERN spriteBlink:BYTE
EXTERN spriteDream:BYTE
EXTERN spriteHatCaptain:BYTE
EXTERN spriteHatParty:BYTE
EXTERN spriteHatRain:BYTE
EXTERN spritePile1:BYTE
EXTERN spritePile2:BYTE
EXTERN spritePile3:BYTE
EXTERN spriteSnack:BYTE
EXTERN spriteStars1:BYTE
EXTERN spriteStars2:BYTE
EXTERN spriteStars3:BYTE
EXTERN awakeLeft:DWORD                  ; in sound.asm
EXTERN flopWave:BYTE
EXTERN keepAwake:PROC
EXTERN makeSounds:PROC
EXTERN openSounds:PROC
EXTERN otherStepWave:BYTE
EXTERN playSound:PROC
EXTERN soundOff:DWORD
EXTERN splashWave:BYTE
EXTERN stepWave:BYTE
EXTERN switchSound:PROC
EXTERN showStash:PROC                   ; in stash.asm
EXTERN stash:ACTOR
EXTERN stashed:DWORD
EXTERN endStroll:PROC                   ; in stroll.asm
EXTERN hopping:DWORD
EXTERN imagined:ACTOR
EXTERN movePet:PROC
EXTERN pacing:DWORD
EXTERN putDown:PROC
EXTERN strollLeft:DWORD
EXTERN dreamLeft:DWORD                  ; in touch.asm
EXTERN greeted:DWORD
EXTERN petHeld:DWORD
EXTERN touchPet:PROC
EXTERN updateTouch:PROC
EXTERN createCanvas:PROC                ; in window.asm
EXTERN noteWindow:PROC                  ; in world.asm
EXTERN surfaceCount:DWORD
EXTERN surfaces:SURFACE
EXTERN windowsOpen:DWORD
EXTERN __ImageBase:BYTE                 ; from the linker, see brain.asm

PIXEL           EQU 65536               ; one pixel, in fixed point
FULL_LIST       EQU 64                  ; MAX_SURFACES in world.asm

; Made-up window handles. The large part makes sure that no real window ever has
; one of them, because some of the code under test hands them to Windows.
OUR_PET         EQU 7FFF0001h
OUR_BOX         EQU 7FFF0002h
NOTEPAD         EQU 7FFF0003h
BROWSER         EQU 7FFF0004h
OUR_SNACK       EQU 7FFF0005h
SHELL           EQU 7FFF0006h

; Put the pet somewhere, moving at some speed, above some floor. x is 100, so
; its feet are at 132, and they are 64 pixels below y.
PLACE MACRO height, pace, ground
    mov     pet.window, OUR_PET
    mov     pet.standingOn, 0
    mov     pet.x, 100
    mov     pet.y, height * PIXEL
    mov     pet.speed, pace * PIXEL
    mov     pet.resting, 0
    mov     floorY, ground * PIXEL
ENDM

; Write down a window at some place in the list.
WINDOW MACRO index, handle, l, t, r, b, canStand
    mov     surfaces[index * SIZEOF SURFACE].window, handle
    mov     surfaces[index * SIZEOF SURFACE].left, l
    mov     surfaces[index * SIZEOF SURFACE].top, t
    mov     surfaces[index * SIZEOF SURFACE].right, r
    mov     surfaces[index * SIZEOF SURFACE].bottom, b
    mov     surfaces[index * SIZEOF SURFACE].standable, canStand
ENDM

; End the program with this number if the two are not equal.
EXPECT MACRO number, value, wanted
    LOCAL ok
    cmp     value, wanted
    je      ok
    WINCALL ExitProcess, number
  ok:
ENDM

; Let this many steps pass, for the brain only.
THINK_FOR MACRO count
    mov     ecx, count
    call    think
ENDM

; Let it live for this many steps between rounds.
WANDER_FOR MACRO count
    mov     ecx, count
    call    wander
ENDM

; End the program with this number if it does not get to this window within
; 4000 steps, or if it touches the floor on the way.
EXPECTVISIT MACRO number, handle
    mov     ecx, handle
    call    visit
    EXPECT  number, eax, 1
ENDM

; End the program with this number if it leaves its window in the next 1500 steps,
; even if it comes back. That is long enough to see both ends.
EXPECTSTAYS MACRO number
    mov     statesSeen, 0
    WANDER_FOR 1500
    mov     eax, statesSeen
    and     eax, 1 SHL IS_HOPPING + 1 SHL IS_FALLING
    EXPECT  number, eax, 0
ENDM

; Put the raccoon down with its feet at some height. The middle of them is at 132.
PUT_AT MACRO feet
    PLACE   (feet - PET_SIZE), 0, 636
    call    putDown
ENDM

; Let this many steps pass, for the water only.
SOAK_FOR MACRO count
    mov     ecx, count
    call    soak
ENDM

; Put the raccoon into the water, with its feet at 482. The screen is 700 high, and
; 250 of that are water.
SWIM MACRO
    PLACE   418, 0, 636
    mov     seaDepth, 250 * PIXEL
    mov     pet.resting, 1
ENDM

; Put a file on our disk: 24 good bytes.
INSERT_DISK MACRO
    lea     rsi, goodSave
    lea     rdi, diskFile
    mov     ecx, 24
    rep movsb
    mov     diskSize, 24
ENDM

; End the program with this number if the sign on the bin does not say this: how
; many letters, then their numbers in the font.
EXPECTSIGN MACRO number, count, first, second, third
    mov     rax, bin.text
    mov     eax, [rax]
    IF count EQ 2
        and     eax, 0FFFFFFh           ; the fourth byte is left over
    ENDIF
    EXPECT  number, eax, <count + first * 100h + second * 10000h + third * 1000000h>
ENDM

; Is this sound playing? 0 is the silence. Answers 1 or 0 in eax.
ISPLAYING MACRO sound
    mov     ecx, sound
    call    hasConnectionPlaying
ENDM

.const

; A sprite with colour 1 in its first pixel, colour 2 in its last, and 1022
; empty ones in between: 63 times 16, and 14 more.
testSprite      DB 10h, 63 DUP (0Fh), 0Dh, 20h

; What the save file should look like when the first night has been won with three
; stars, by a raccoon that had four doughnuts before. The night counts from 0.
ALIGN 4
firstSave       DB "Rax1"
                DD 1, 1, 5
                DB 3, 7 DUP (0)

; One with night 4 ahead, the hat of night 2, and 12 doughnuts.
goodSave        DB "Rax1"
                DD 3, 2, 12
                DB 3, 1, 2, 5 DUP (0)

; What can be wrong with it: which byte, and what it says.
badSaves        DB 0, "X"               ; it is not ours at all
                DB 4, 5                 ; there is no night 6
                DB 7, 0FFh              ; or a night before the first
                DB 8, 6                 ; so there are no hats for them
                DB 11, 80h
                DB 15, 80h              ; less than no doughnuts
                DB 16, 4                ; four stars out of three
                DB 23, 0FFh
BAD_SAVES       EQU ($ - badSaves) / 2

.data?

beforePicture   DWORD ?                 ; this must not be touched
picture         DWORD PET_SIZE * PET_SIZE DUP (?)
afterPicture    DWORD ?                 ; and neither must this

; What the loudspeakers at the end of this file noticed. They note only sounds
; here, and not the silence.
ALIGN 8
soundsNow         QWORD 64 DUP (?)        ; the header each connection plays, or 0
connections     DWORD ?                 ; how many were ever opened
heard           DWORD ?                 ; the sound that started last
heardCount      DWORD ?                 ; how many started
broken          DWORD ?                 ; how many more times to fail

statesSeen      DWORD ?                 ; what wander has seen it do, one bit each

; Our own disk, at the end of this file, too. There is room for one small file.
ALIGN 8
diskFile        BYTE 64 DUP (?)
diskSize        DWORD ?                 ; bytes in it, or 0 if there is no file
diskBroken      DWORD ?                 ; 1 if nothing can be opened
folderSize      DWORD ?                 ; letters in the name of the user's folder
filesOpened     DWORD ?                 ; how many ever
filesOpen       DWORD ?                 ; and how many right now
filesWritten    DWORD ?

.code

start PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    mov     screenInfo.workRight, 1000
    mov     screenInfo.workBottom, 700
    mov     folderSize, 40
    call    makeSounds                  ; before anything else, as in main.asm
    call    openSounds

    ; ---- Falling to the floor, with no windows ----

    ; 1 and 2: a long fall ends exactly on the floor.
    PLACE   0, 0, 500
    call    fallUntilResting
    EXPECT  1, eax, 1
    EXPECT  2, pet.y, 500 * PIXEL

    ; 3 and 4: a pet at rest stays at rest, without shaking.
    call    petStep
    EXPECT  3, pet.y, 500 * PIXEL
    EXPECT  4, pet.resting, 1

    ; 5: far too fast, and one step before the floor. It must not pass through.
    PLACE   499, 10000, 500
    call    petStep
    EXPECT  5, pet.y, 500 * PIXEL

    ; 6: one step of falling from rest moves it by GRAVITY, and no more.
    PLACE   0, 0, 500
    call    petStep
    EXPECT  6, pet.y, 0A000h

    ; 7 and 8: positions above the top of the main screen are negative.
    PLACE   -900, 0, -100
    call    fallUntilResting
    EXPECT  7, eax, 1
    EXPECT  8, pet.y, -100 * PIXEL

    ; 9: the floor rises past the pet, so the pet is lifted onto it.
    PLACE   500, 0, 300
    call    petStep
    EXPECT  9, pet.y, 300 * PIXEL

    ; 10 and 11: the floor drops away, so the pet falls again.
    PLACE   300, 0, 500
    call    fallUntilResting
    EXPECT  10, eax, 1
    EXPECT  11, pet.y, 500 * PIXEL

    ; ---- Drawing ----

    ; 12 to 17: a sprite is drawn at twice its size, with the left and right
    ; pixels of a byte the right way round, and nothing past the end.
    mov     afterPicture, 12345678h
    WINCALL drawSprite, ADDR picture, ADDR testSprite, 0, 0
    mov     eax, palette + 4
    EXPECT  12, picture, eax
    mov     eax, palette + 4
    EXPECT  13, picture + (PET_SIZE + 1) * 4, eax
    EXPECT  14, picture + 2 * 4, 0
    EXPECT  15, picture + 2 * PET_SIZE * 4, 0
    mov     eax, palette + 8
    EXPECT  16, picture + (PET_SIZE * PET_SIZE - 1) * 4, eax
    EXPECT  17, afterPicture, 12345678h

    ; ---- Landing on windows ----

    ; 18 and 19: feet land exactly on the top edge of a window.
    WINDOW  0, NOTEPAD, 0, 300, 400, 450, 1
    mov     surfaceCount, 1
    PLACE   0, 0, 500
    call    fallUntilResting
    EXPECT  18, pet.y, (300 - PET_SIZE) * PIXEL
    EXPECT  19, pet.standingOn, NOTEPAD

    ; 20: too fast to ever be near the edge at the end of a step.
    PLACE   0, 10000, 500
    call    petStep
    EXPECT  20, pet.y, (300 - PET_SIZE) * PIXEL

    ; 21: the window is next to the feet, not under them.
    WINDOW  0, NOTEPAD, 133, 300, 400, 450, 1
    PLACE   0, 0, 500
    call    fallUntilResting
    EXPECT  21, pet.y, 500 * PIXEL

    ; 22: the edge is hidden behind another window, so fall past it.
    WINDOW  0, BROWSER, 0, 10, 400, 460, 0
    WINDOW  1, NOTEPAD, 0, 300, 400, 450, 1
    mov     surfaceCount, 2
    PLACE   0, 0, 500
    call    fallUntilResting
    EXPECT  22, pet.y, 500 * PIXEL

    ; 23: the same two windows, but the other one is behind.
    WINDOW  0, NOTEPAD, 0, 300, 400, 450, 1
    WINDOW  1, BROWSER, 0, 10, 400, 460, 0
    PLACE   0, 0, 500
    call    fallUntilResting
    EXPECT  23, pet.y, (300 - PET_SIZE) * PIXEL

    ; 24: two edges within one step. The higher one is first, although it comes
    ; later in the list.
    WINDOW  0, NOTEPAD, 0, 300, 400, 450, 1
    WINDOW  1, BROWSER, 0, 200, 400, 290, 1
    PLACE   0, 400, 500
    call    petStep
    EXPECT  24, pet.standingOn, BROWSER

    ; 25: a window that reaches below the floor does not lead below the floor.
    WINDOW  0, NOTEPAD, 0, 600, 400, 800, 1
    mov     surfaceCount, 1
    PLACE   0, 10000, 500
    call    petStep
    EXPECT  25, pet.y, 500 * PIXEL

    ; ---- Riding ----

    ; 26 and 27: the window moves, and the pet moves with it.
    call    standOnNotepad
    WINDOW  0, NOTEPAD, 10, 295, 410, 445, 1
    call    follow
    EXPECT  26, pet.x, 110
    EXPECT  27, pet.y, (295 - PET_SIZE) * PIXEL

    ; 28: pulled away too fast.
    call    standOnNotepad
    WINDOW  0, NOTEPAD, 101, 300, 501, 450, 1
    call    follow
    EXPECT  28, pet.resting, 0

    ; 29: closed.
    call    standOnNotepad
    WINCALL followSurface, ADDR pet, 0
    EXPECT  29, pet.resting, 0

    ; 30 and 31: made wider on the left. The pet stays where it is.
    call    standOnNotepad
    WINDOW  0, NOTEPAD, -50, 300, 400, 450, 1
    call    follow
    EXPECT  30, pet.x, 100
    EXPECT  31, pet.resting, 1

    ; 32: made so narrow that it is no longer under the feet.
    call    standOnNotepad
    WINDOW  0, NOTEPAD, 0, 300, 132, 450, 1
    mov     pet.underRight, 200
    call    follow
    EXPECT  32, pet.resting, 0

    ; 33 and 34: dragged down past the floor. The pet stays on the floor.
    call    standOnNotepad
    mov     floorY, 250 * PIXEL
    WINDOW  0, NOTEPAD, 0, 390, 400, 540, 1
    call    follow
    EXPECT  33, pet.y, 250 * PIXEL
    EXPECT  34, pet.standingOn, 0

    ; 35 and 36: carried to the side of the screen. The pet stops there, and
    ; the window slides on below it.
    call    standOnNotepad
    mov     pet.x, 20
    WINDOW  0, NOTEPAD, -90, 300, 310, 450, 1
    call    follow
    EXPECT  35, pet.x, 0
    EXPECT  36, pet.resting, 1

    ; ---- The box ----

    ; 37 to 39: pushed into a pet on the floor, which hops onto the middle.
    mov     box.window, OUR_BOX
    mov     box.here, 1
    mov     box.x, 90
    mov     box.y, 500 * PIXEL
    PLACE   500, 0, 500
    mov     pet.resting, 1
    call    hopOnBox
    EXPECT  37, pet.standingOn, OUR_BOX
    EXPECT  38, pet.y, (500 + BOX_TOP - PET_SIZE) * PIXEL
    EXPECT  39, pet.x, 90

    ; 40: a box further away changes nothing.
    mov     box.x, 140
    PLACE   500, 0, 500
    call    hopOnBox
    EXPECT  40, pet.standingOn, 0

    ; ---- Too many windows ----

    ; 41 to 43: a full list says stop, and nothing is written past its end.
    mov     surfaceCount, FULL_LIST
    WINCALL noteWindow, OUR_BOX
    EXPECT  41, eax, 0
    EXPECT  42, surfaceCount, FULL_LIST
    mov     surfaceCount, FULL_LIST - 1
    WINCALL noteWindow, OUR_BOX
    EXPECT  43, surfaceCount, FULL_LIST

    ; ---- Mirroring ----

    ; 44 to 46: the first pixel of a row ends up last, and the last one first.
    WINCALL clearPicture, ADDR picture
    WINCALL drawSprite, ADDR picture, ADDR testSprite, 1, 0
    mov     eax, palette + 4
    EXPECT  44, picture + (PET_SIZE - 1) * 4, eax
    EXPECT  45, picture, 0
    mov     eax, palette + 8
    EXPECT  46, picture + (PET_SIZE - 1) * PET_SIZE * 4, eax

    ; ---- Walking ----

    ; Painting needs a canvas and pictures. The windows do not exist, so
    ; Windows refuses to show them, and that is fine here.
    call    createCanvas
    lea     rax, testSprite
    mov     snack.sprite, rax
    mov     bin.sprite, rax
    mov     box.sprite, rax
    mov     box.x, 600
    mov     surfaceCount, 0

    ; 47: without a round, it stays where it is.
    PLACE   500, 0, 500
    mov     pet.resting, 1
    mov     ecx, IS_IDLE
    call    startFilm
    mov     ecx, 1
    call    live
    EXPECT  47, pet.x, 100

    ; 48 and 49: in a round it walks, and turns around at the side.
    mov     randomState, 12345
    call    startRound
    mov     ecx, 1
    call    live                        ; it notices that the round has started
    mov     ecx, 3
    call    live
    EXPECT  48, pet.x, 106
    mov     pet.x, 1000 - PET_SIZE - 1
    mov     ecx, 1
    call    live
    EXPECT  49, pet.x, 1000 - PET_SIZE
    EXPECT  50, pet.facingLeft, 1
    mov     ecx, 1
    call    live
    EXPECT  51, pet.x, 1000 - PET_SIZE - 2

    ; 52: it walks off the edge of a window.
    mov     pet.facingLeft, 0
    call    standOnNotepad
    mov     pet.x, 400 - PET_SIZE / 2 - 1
    mov     ecx, 1
    call    live
    call    follow
    EXPECT  52, pet.resting, 0

    ; 53 to 55: it sits on a box that nobody holds for two seconds, then leaves,
    ; and does not want the box again right away.
    call    startRound
    PLACE   500, 0, 500
    mov     pet.resting, 1
    mov     pet.standingOn, OUR_BOX
    mov     ecx, IS_IDLE
    call    startFilm
    mov     ecx, 1
    call    live                        ; it notices the box
    mov     ecx, 119
    call    live
    EXPECT  53, petState, IS_SITTING
    mov     ecx, 1
    call    live
    mov     ecx, 1
    call    live
    EXPECT  54, pet.x, 102
    mov     box.x, 90
    mov     pet.standingOn, 0
    call    hopOnBox
    EXPECT  55, pet.standingOn, 0
    mov     box.x, 600

    ; 56 to 58: a heavy box goes only so far, in both directions, and does not
    ; overshoot.
    WINCALL moveToward, 0, 100, 8
    EXPECT  56, eax, 8
    WINCALL moveToward, 0, -100, 8
    EXPECT  57, eax, -8
    WINCALL moveToward, 0, 5, 8
    EXPECT  58, eax, 5

    ; ---- Rounds ----

    ; 59 to 62: win one. Touch the snack, then touch the bin.
    call    startRound
    PLACE   0, 0, 500
    mov     eax, snack.x
    mov     pet.x, eax
    mov     eax, snack.y
    mov     pet.y, eax
    mov     ecx, 1
    call    updateGame
    EXPECT  59, hasSnack, 1
    EXPECT  60, gameState, PLAYING
    mov     eax, bin.x
    mov     pet.x, eax
    mov     pet.y, 500 * PIXEL
    mov     ecx, 1
    call    updateGame
    EXPECT  61, gameState, ROUND_OVER
    lea     rax, yayText
    EXPECT  62, bin.text, rax

    ; 63: the result goes away by itself.
    mov     ecx, 240
    call    updateGame
    EXPECT  63, gameState, NO_ROUND

    ; 64 to 66: lose one, exactly when a minute is over.
    mov     night, 0
    call    startRound
    PLACE   500, 0, 500
    mov     ecx, 3599
    call    updateGame
    EXPECT  64, gameState, PLAYING
    mov     ecx, 1
    call    updateGame
    EXPECT  65, gameState, ROUND_OVER
    lea     rax, awwText
    EXPECT  66, bin.text, rax

    ; 67 to 69: in a thousand rounds, the snack is always on the screen, never
    ; too high for a raccoon, never too low, and always far from the bin.
    mov     ebx, 1000                   ; nobody is waiting for our rbx
anotherRound:
    call    startRound
    mov     eax, snack.x
    cmp     eax, 1000 - PET_SIZE
    ja      badX                        ; ja also catches negative numbers
    mov     eax, snack.y
    sar     eax, PIXEL_SHIFT
    sub     eax, PET_SIZE
    cmp     eax, 700 / 2 - PET_SIZE
    jae     badY
    mov     eax, snack.x
    sub     eax, bin.x
    add     eax, 400
    cmp     eax, 800
    jb      badBin
    dec     ebx
    jnz     anotherRound

    ; ---- The brain ----

    ; 70 to 73: it falls, lands, needs a fifth of a second to get over it, and
    ; then stands there as if nothing happened.
    mov     gameState, NO_ROUND
    mov     boredLeft, 0
    PLACE   500, 0, 500
    THINK_FOR 1
    EXPECT  70, petState, IS_FALLING
    mov     pet.resting, 1
    mov     pet.shownX, 100
    mov     pet.shownY, 500
    THINK_FOR 1
    EXPECT  71, petState, IS_LANDING
    THINK_FOR 11
    EXPECT  72, petState, IS_LANDING
    THINK_FOR 1
    EXPECT  73, petState, IS_IDLE

    ; 74: after three seconds, it blinks.
    THINK_FOR 179
    lea     rax, spriteBlink
    cmp     pet.sprite, rax
    je      blinkedTooEarly
    THINK_FOR 1
    lea     rax, spriteBlink
    EXPECT  74, pet.sprite, rax

    ; 75 to 77: it falls asleep after two quiet minutes and not before, and
    ; wakes up when something moves it.
    mov     quietTime, 0
    THINK_FOR 7199
    THINK_FOR 1
    EXPECT  75, petState, IS_IDLE
    THINK_FOR 1
    EXPECT  76, petState, IS_SLEEPING
    THINK_FOR 36000
    mov     pet.x, 101
    THINK_FOR 1
    EXPECT  77, petState, IS_IDLE

    ; 78 and 79: on a box it sits, and then its head is lower.
    mov     pet.standingOn, OUR_BOX
    THINK_FOR 1
    EXPECT  78, petState, IS_SITTING
    EXPECT  79, headDrop, 6

    ; 80: when it is bored of the box, it walks.
    mov     gameState, PLAYING
    mov     boredLeft, 1
    THINK_FOR 1
    EXPECT  80, petState, IS_WALKING

    ; 81 and 82: go through every film. In every picture the feet touch the
    ; ground, facing either way.
    mov     ebx, IS_SLEEPING            ; count down through the states
nextFilm:
    mov     ecx, ebx
    call    startFilm
nextPicture:
    mov     rax, nowShowing
    mov     esi, [rax].SHOT.drawing
    lea     rdx, __ImageBase
    add     rsi, rdx                    ; rsi = the drawing
    WINCALL drawSprite, ADDR picture, rsi, 0
    call    touchesGround
    EXPECT  81, eax, 1
    WINCALL drawSprite, ADDR picture, rsi, 1
    call    touchesGround
    EXPECT  82, eax, 1
    add     nowShowing, SIZEOF SHOT
    mov     rax, nowShowing
    cmp     [rax].SHOT.steps, 0
    jne     nextPicture
    dec     ebx
    jns     nextFilm

    ; ---- Sound ----

    ; 83 to 85: the home-made sounds are proper .wav files, neither silent nor
    ; too loud, and they have died away at the end.
    WINCALL isProper, ADDR stepWave
    EXPECT  83, eax, 1
    WINCALL isProper, ADDR otherStepWave
    EXPECT  84, eax, 1
    WINCALL isProper, ADDR flopWave
    EXPECT  85, eax, 1
    WINCALL isProper, ADDR splashWave
    EXPECT  263, eax, 1

    ; 86 to 88: it squeaks when it has fallen for 14 steps, not before, and only
    ; once.
    mov     gameState, NO_ROUND
    mov     boredLeft, 0
    PLACE   0, 0, 500
    mov     pet.resting, 1
    THINK_FOR 1
    mov     pet.resting, 0
    mov     heardCount, 0
    THINK_FOR 1
    THINK_FOR 13
    EXPECT  86, heardCount, 0
    THINK_FOR 1
    EXPECT  87, heard, SOUND_FALL
    mov     ebx, 200
stillInTheAir:
    THINK_FOR 1
    dec     ebx
    jnz     stillInTheAir
    EXPECT  88, heardCount, 1

    ; 89 and 90: then comes the flop, and it stops the squeak.
    mov     pet.resting, 1
    THINK_FOR 1
    EXPECT  89, heard, SOUND_LAND
    ISPLAYING SOUND_FALL
    EXPECT  90, eax, 0

    ; 91 and 92: a step does not disturb a tune, but the next tune ends it.
    mov     ecx, SOUND_YAY
    call    playSound
    mov     ecx, SOUND_STEP2
    call    playSound
    ISPLAYING SOUND_YAY
    EXPECT  91, eax, 1
    mov     ecx, SOUND_PLAY
    call    playSound
    ISPLAYING SOUND_YAY
    EXPECT  92, eax, 0

    ; 93 to 95: with the sound off, everything stops, even the silence, and
    ; nothing else starts. Switched on again, it plays something.
    mov     heardCount, 0
    call    switchSound
    xor     eax, eax
    mov     ecx, LENGTHOF soundsNow
    lea     rdx, soundsNow
anythingLeft:
    or      rax, [rdx]
    add     rdx, 8
    dec     ecx
    jnz     anythingLeft
    EXPECT  93, rax, 0
    mov     ecx, SOUND_YAY
    call    playSound
    EXPECT  94, heardCount, 0
    call    switchSound
    EXPECT  95, heard, SOUND_GRAB

    ; 96 and 97: it rustles when it falls asleep, and then sleeps in silence.
    mov     pet.shownX, 100
    mov     pet.shownY, 0
    THINK_FOR 12
    mov     quietTime, 0
    mov     heardCount, 0
    mov     ebx, 9000
untilAsleep:
    THINK_FOR 1
    dec     ebx
    jnz     untilAsleep
    EXPECT  96, heardCount, 1
    EXPECT  97, heard, SOUND_NAP

    ; ---- What a player asked for ----

    ; 98 and 99: it stays on the box for as long as someone holds it. The two
    ; seconds start when they let go.
    call    startRound
    PLACE   500, 0, 500
    mov     pet.resting, 1
    mov     pet.standingOn, OUR_BOX
    mov     boxHeld, 1
    mov     ebx, 600
stillHeld:
    mov     ecx, 1
    call    live
    dec     ebx
    jnz     stillHeld
    EXPECT  98, petState, IS_SITTING
    mov     boxHeld, 0
    mov     ecx, 119
    call    live
    mov     ecx, 1
    call    live
    mov     ecx, 1
    call    live
    EXPECT  99, petState, IS_WALKING

    ; 100: taking hold of the box makes it interesting again.
    WINCALL boxProc, 0, WM_LBUTTONDOWN, 0, 0
    EXPECT  100, boredLeft, 0
    mov     boxHeld, 0

    ; 101 and 102: a box that falls makes one noise, when it lands.
    mov     heardCount, 0
    mov     box.standingOn, 0
    mov     box.resting, 0
    mov     box.speed, 0
    mov     box.y, 300 * PIXEL
    call    dropAllTheWay
    EXPECT  101, heardCount, 1
    EXPECT  102, heard, SOUND_BOX

    ; 103: a box that is put down gently makes none.
    mov     box.resting, 0
    mov     box.y, 498 * PIXEL
    call    dropAllTheWay
    EXPECT  103, heardCount, 1

    ; 104 to 106: silence keeps the headphones awake for ten seconds after a
    ; sound, and then lets them sleep.
    mov     gameState, NO_ROUND
    mov     ecx, SOUND_BOX
    call    playSound
    mov     ecx, 599
    call    keepAwake
    ISPLAYING 0
    EXPECT  104, eax, 1
    mov     ecx, 1
    call    keepAwake
    ISPLAYING 0
    EXPECT  105, eax, 0
    EXPECT  106, awakeLeft, 0

    ; 107: during a round they never sleep, however quiet it gets.
    mov     gameState, PLAYING
    mov     ecx, 36000
    call    keepAwake
    mov     ecx, 36000
    call    keepAwake
    ISPLAYING 0
    EXPECT  107, eax, 1

    ; 108 and 109: when a connection breaks, it makes new ones, and the sound
    ; plays all the same.
    mov     heardCount, 0
    mov     broken, 1
    mov     ecx, SOUND_GRAB
    call    playSound
    EXPECT  108, connections, 2 * SOUNDS
    EXPECT  109, heardCount, 1

    ; 110 and 111: if that does not help either, it gives up on this sound, and
    ; does not try again and again.
    mov     ecx, 1
    call    keepAwake                   ; the new connection of the silence, too
    mov     broken, 2
    mov     ecx, SOUND_GRAB
    call    playSound
    mov     ecx, SOUND_GRAB
    call    playSound
    EXPECT  110, connections, 3 * SOUNDS
    EXPECT  111, heardCount, 1

    ; ---- When it is over, it is over ----

    ; 113 and 114: the box leaves with the round, and does not come back because
    ; no window happens to be open.
    mov     surfaceCount, 0
    mov     windowsOpen, 0
    mov     night, 0
    call    startRound
    PLACE   500, 0, 500
    mov     pet.resting, 1
    call    deliver
    EXPECT  113, box.here, 0
    mov     ecx, 10000
    call    changeBox
    call    tidyBox
    EXPECT  114, box.here, 0

    ; 115: but it does when someone closes their last window.
    mov     windowsOpen, 1
    call    tidyBox
    mov     windowsOpen, 0
    call    tidyBox
    EXPECT  115, box.here, 1

    ; 116 to 119: the raccoon goes to the nearer side of the screen and naps.
    mov     pet.x, 700
    mov     pet.y, 500 * PIXEL
    mov     ecx, IS_IDLE
    call    startFilm
    mov     ecx, 130
    call    liveOn
    EXPECT  116, pet.x, 1000 - PET_SIZE
    mov     ecx, 70
    call    liveOn
    EXPECT  117, petState, IS_SLEEPING
    EXPECT  118, homeward, 0
    mov     homeward, 1
    mov     pet.x, 300
    mov     ecx, 230
    call    liveOn
    EXPECT  119, pet.x, 0

    ; ---- Seven nights, so far four ----

    ; 120 and 121: winning leads to the next night. Losing does not.
    EXPECT  120, night, 1
    call    startRound
    PLACE   500, 0, 500
    mov     ecx, 3600
    call    updateGame
    EXPECT  121, night, 1

    ; 122 and 123: the sign says which night it is, and then counts down.
    call    startRound
    EXPECTSIGN 122, 2, LETTER_N, 2, 0
    mov     ecx, 90
    call    updateGame
    EXPECTSIGN 123, 2, 5, 9, 0

    ; 124 to 128: the second night wants two doughnuts. The second one hangs far
    ; from the bin, too.
    call    deliver
    EXPECT  124, gameState, PLAYING
    EXPECT  125, hasSnack, 0
    EXPECTSIGN 126, 3, 1, SLASH, 2
    mov     eax, snack.x
    sub     eax, bin.x
    add     eax, 400
    cmp     eax, 800
    jb      badSecond
    call    deliver
    EXPECT  128, gameState, ROUND_OVER

    ; 129 and 130: the third wants three, and after it comes the fourth.
    call    startRound
    call    deliver
    call    deliver
    EXPECT  129, gameState, PLAYING
    call    deliver
    EXPECT  130, night, 3

    ; ---- Soggy boxes ----

    ; 131 and 132: an empty box lasts. With a raccoon on it, for five seconds.
    mov     night, 1
    call    startRound
    PLACE   500, 0, 500
    mov     pet.resting, 1
    mov     ecx, 1000
    call    changeBox
    mov     pet.standingOn, OUR_BOX
    mov     ecx, 299
    call    changeBox
    EXPECT  131, box.here, 1
    mov     boxHeld, 1
    mov     ecx, 1
    call    changeBox
    EXPECT  132, box.here, 0

    ; 133 and 134: nobody can hold a box that is not there.
    EXPECT  133, boxHeld, 0
    WINCALL boxProc, 0, WM_LBUTTONDOWN, 0, 0
    EXPECT  134, boxHeld, 0

    ; 135 and 136: the next one takes five seconds.
    mov     ecx, 299
    call    changeBox
    call    tidyBox
    EXPECT  135, box.here, 0
    mov     ecx, 1
    call    changeBox
    call    tidyBox
    EXPECT  136, box.here, 1

    ; 137: in the first night, a box is a box.
    mov     night, 0
    call    startRound
    mov     pet.standingOn, OUR_BOX
    mov     ecx, 10000
    call    changeBox
    EXPECT  137, box.here, 1

    ; ---- Windows with powers ----

    ; 138 to 140: in the third night, a small window throws it back up, higher
    ; each time, but only so high.
    mov     night, 2
    call    startRound
    WINDOW  0, NOTEPAD, 0, 300, 300, 450, 1
    mov     surfaceCount, 1
    PLACE   220, 0, 500
    mov     pet.facingLeft, 0
    call    fallOnce
    EXPECT  138, pet.speed, -10 * PIXEL
    call    fallOnce
    cmp     pet.speed, -12 * PIXEL
    jg      notHigher
    PLACE   0, 1000, 500
    call    fallOnce
    EXPECT  140, pet.speed, -22 * PIXEL

    ; 141: and it does not go straight up, or it would never get anywhere.
    mov     ecx, 10
    call    walkPet
    EXPECT  141, pet.x, 130

    ; 142 to 145: other windows are too large for that. So is the floor, and a
    ; box is too soft. In the first night, everything is.
    WINDOW  0, NOTEPAD, 0, 300, 400, 450, 1
    PLACE   200, 0, 500
    call    fallOnce
    EXPECT  142, pet.resting, 1
    mov     surfaceCount, 0
    PLACE   200, 0, 500
    call    fallOnce
    EXPECT  143, pet.resting, 1
    WINDOW  0, OUR_BOX, 100, 300, 164, 340, 1
    mov     surfaceCount, 1
    PLACE   200, 0, 500
    call    fallOnce
    EXPECT  144, pet.resting, 1
    mov     night, 0
    call    startRound
    WINDOW  0, NOTEPAD, 0, 300, 300, 450, 1
    PLACE   200, 0, 500
    call    fallOnce
    EXPECT  145, pet.resting, 1

    ; 146 to 148: a wide window moves it along, and it flies off the end.
    mov     night, 2
    call    startRound
    WINDOW  0, NOTEPAD, 0, 300, 600, 450, 1
    PLACE   200, 0, 500
    call    fallOnce
    mov     ecx, IS_WALKING
    call    startFilm
    mov     ecx, 1
    call    walkPet
    EXPECT  146, pet.x, 106
    mov     pet.standingOn, 0
    mov     pet.resting, 0
    mov     ecx, 10
    call    walkPet
    EXPECT  147, pet.x, 166
    mov     pet.resting, 1              ; on the floor, it walks again
    mov     ecx, 1
    call    walkPet
    EXPECT  148, pet.x, 168

    ; 149 and 150: the side of the screen turns it around in the air.
    mov     pet.resting, 0
    mov     pet.x, 930
    mov     flight, 6
    mov     ecx, 5
    call    walkPet
    EXPECT  149, pet.x, 1000 - PET_SIZE
    mov     ecx, 1
    call    walkPet
    EXPECT  150, pet.x, 1000 - PET_SIZE - 6

    ; ---- Earthquakes ----

    ; 151 to 153: shake a window, and everything jumps. The doughnut comes loose.
    call    startRound
    call    layFlat
    WINCALL shake, 50, 50, 6
    EXPECT  151, pet.speed, -14 * PIXEL
    EXPECT  152, box.resting, 0
    mov     surfaceCount, 0
    mov     ebx, snack.y
    mov     ecx, 1000
    call    feelWindows
    sub     ebx, snack.y
    EXPECT  153, ebx, -120 * PIXEL

    ; 154: it never falls through the floor.
    mov     snackDrop, 5000
    mov     ecx, 1000
    call    feelWindows
    EXPECT  154, snack.y, 500 * PIXEL

    ; 155 and 156: the ground needs two seconds before it can do that again.
    call    startRound
    call    layFlat
    WINCALL shake, 50, 50, 6
    call    layFlat
    WINCALL shake, 50, 50, 6
    EXPECT  155, pet.resting, 1
    WINCALL shake, 50, 50, 24
    EXPECT  156, pet.resting, 0

    ; 157 to 159: moving a window far, trembling, and pulling at one side of it
    ; are not shaking.
    call    startRound
    call    layFlat
    WINCALL shake, 5000, 5000, 1
    EXPECT  157, pet.resting, 1
    WINCALL shake, 10, 10, 40
    EXPECT  158, pet.resting, 1
    WINCALL shake, 0, 50, 40
    EXPECT  159, pet.resting, 1

    ; ---- Touching the raccoon ----

    ; 160 to 163: click it between rounds, and it thinks of a doughnut, for ten
    ; seconds. The thought hangs over its head.
    mov     snack.window, OUR_SNACK
    mov     greeted, 1
    mov     gameState, NO_ROUND
    mov     surfaceCount, 0
    PLACE   500, 0, 500
    mov     pet.resting, 1
    mov     headDrop, 6
    WINCALL touchPet, 0, WM_LBUTTONUP, 0, 0
    EXPECT  160, dreamLeft, 600
    lea     rax, spriteDream
    EXPECT  161, snack.sprite, rax
    EXPECT  162, snack.x, 100
    EXPECT  163, snack.y, (500 - 56 + 6) * PIXEL

    ; 164 and 165: it follows the raccoon, but never leaves the screen.
    mov     pet.x, 300
    mov     pet.y, 10 * PIXEL
    mov     ecx, 599
    call    updateTouch
    EXPECT  164, snack.x, 300
    EXPECT  165, snack.y, 0

    ; 166 and 219: and then the thought is gone. The snack is a real one again.
    mov     ecx, 1
    call    updateTouch
    EXPECT  166, dreamLeft, 0
    lea     rax, spriteSnack
    EXPECT  219, snack.sprite, rax

    ; 167 to 169: click the thought, and there is a round. The doughnut in it is
    ; a real one.
    WINCALL touchPet, 0, WM_LBUTTONUP, 0, 0
    WINCALL propProc, OUR_SNACK, WM_LBUTTONUP, 0, 0
    EXPECT  167, gameState, PLAYING
    EXPECT  168, dreamLeft, 0
    lea     rax, spriteSnack
    EXPECT  169, snack.sprite, rax

    ; 170 and 171: during a round, a click on either changes nothing.
    mov     hasSnack, 1
    WINCALL touchPet, 0, WM_LBUTTONUP, 0, 0
    EXPECT  170, dreamLeft, 0
    WINCALL propProc, OUR_SNACK, WM_LBUTTONUP, 0, 0
    EXPECT  171, hasSnack, 1

    ; 172: when the bin has left, it thinks of the next one by itself.
    mov     night, 0
    call    startRound
    call    deliver
    mov     ecx, 240
    call    updateGame
    EXPECT  172, dreamLeft, 600

    ; 173 to 176: stroke it, and it is pleased, for a second and a half longer.
    mov     homeward, 0
    call    layFlat
    mov     ecx, IS_IDLE
    call    startFilm
    WINCALL strokes, 30, 3
    THINK_FOR 1
    EXPECT  173, petState, IS_IDLE
    WINCALL strokes, 30, 3
    THINK_FOR 1
    EXPECT  174, petState, IS_PLEASED
    mov     ecx, 89
    call    updateTouch
    THINK_FOR 1
    EXPECT  175, petState, IS_PLEASED
    mov     ecx, 1
    call    updateTouch
    THINK_FOR 1
    EXPECT  176, petState, IS_IDLE

    ; 177 and 178: a mouse that passes by now and then does not count, and neither
    ; does one that leaves on one side and comes back on the other.
    WINCALL strokes, 30, 2
    mov     ecx, 90
    call    updateTouch
    WINCALL strokes, 30, 3
    THINK_FOR 1
    EXPECT  177, petState, IS_IDLE
    mov     ecx, 90
    call    updateTouch
    WINCALL strokes, 60, 20
    THINK_FOR 1
    EXPECT  178, petState, IS_IDLE

    ; 179: during a round it has no time for this.
    call    startRound
    call    layFlat
    WINCALL strokes, 30, 20
    THINK_FOR 1
    EXPECT  179, petState, IS_WALKING
    mov     ecx, 90
    call    updateTouch

    ; ---- Stars ----

    ; 180 to 183: the sign says YAY, and then how well that went.
    mov     night, 0
    call    startRound
    call    deliver
    EXPECTSIGN 180, 3, LETTER_Y, LETTER_A, LETTER_Y
    mov     ecx, 90
    call    updateGame
    lea     rax, spriteStars3
    EXPECT  181, bin.top, rax
    WINCALL winAfter, 41 * 60
    lea     rax, spriteStars2
    EXPECT  182, bin.top, rax
    WINCALL winAfter, 51 * 60
    lea     rax, spriteStars1
    EXPECT  183, bin.top, rax

    ; 184: there are none for losing, not even if somebody pressed Play before the
    ; sign could show those of the round before.
    mov     night, 0
    call    startRound
    call    deliver
    call    startRound
    mov     ecx, 3600
    call    updateGame
    mov     ecx, 90
    call    updateGame
    mov     rax, bin.top
    or      eax, dword ptr bin.top + 4
    EXPECT  184, eax, 0

    ; ---- Hats ----

    ; 185 and 186: each night has a hat, for those who win it.
    mov     pet.top, 0
    mov     night, 0
    call    startRound
    mov     ecx, 3600
    call    updateGame
    EXPECT  185, pet.top, 0
    call    startRound
    call    deliver
    lea     rax, spriteHatParty
    EXPECT  186, pet.top, rax

    ; 187 to 189: a hat goes on top of what is there, and as low as we like.
    WINCALL clearPicture, ADDR picture
    mov     picture + 3 * PET_SIZE * 4, 7
    mov     afterPicture, 12345678h
    WINCALL drawSprite, ADDR picture, ADDR testSprite, 0, 1
    mov     eax, palette + 4
    EXPECT  187, picture + 2 * PET_SIZE * 4, eax
    EXPECT  188, picture + 3 * PET_SIZE * 4 + 8, 0
    mov     picture + 4 * PET_SIZE * 4, 7
    WINCALL drawSprite, ADDR picture, ADDR testSprite, 0, 1
    EXPECT  189, picture + 4 * PET_SIZE * 4, 7

    ; 190 and 191: and what does not fit into the picture is not drawn. Mirrored,
    ; the two pixels would end up exactly in front of it and behind it.
    WINCALL drawSprite, ADDR picture, ADDR testSprite, 1, 1
    EXPECT  190, afterPicture, 12345678h
    mov     beforePicture, 12345678h
    WINCALL drawSprite, ADDR picture, ADDR testSprite, 1, -1
    EXPECT  191, beforePicture, 12345678h

    ; ---- Portals ----

    ; 192 and 193: there are none in the first night, and two in the fourth.
    mov     night, 0
    call    startRound
    EXPECT  192, portalPair.here, 0
    mov     night, 3
    call    startRound
    EXPECT  193, portalPair[SIZEOF ACTOR].here, 1

    ; 194 to 196: go into one, and come out of the other, as fast as before.
    call    layFlat
    mov     surfaceCount, 0
    mov     portalPair.x, 120
    mov     portalPair.y, 490 * PIXEL
    mov     portalPair[SIZEOF ACTOR].x, 700
    mov     portalPair[SIZEOF ACTOR].y, 200 * PIXEL
    mov     pet.speed, 5 * PIXEL
    mov     ecx, 1
    call    updatePortals
    EXPECT  194, pet.x, 700
    EXPECT  195, pet.y, 200 * PIXEL
    EXPECT  196, pet.speed, 5 * PIXEL

    ; 197 and 198: it has nothing under its feet now, and does not go straight
    ; back.
    EXPECT  197, pet.resting, 0
    mov     ecx, 1
    call    updatePortals
    EXPECT  198, pet.x, 700

    ; 199: but it can go back once it has been away.
    mov     pet.y, 300 * PIXEL
    mov     ecx, 1
    call    updatePortals
    mov     pet.y, 220 * PIXEL
    mov     ecx, 1
    call    updatePortals
    EXPECT  199, pet.x, 120

    ; 200 and 201: hold one, and let go of it.
    WINCALL portalProc, portalPair.window, WM_LBUTTONDOWN, 0, 0
    lea     rax, portalPair
    EXPECT  200, portalHeld, rax
    WINCALL portalProc, portalPair.window, WM_CAPTURECHANGED, 0, 0
    EXPECT  201, portalHeld, 0

    ; 202 to 204: when the round is over, so are the holes, even in your hand.
    ; And there is one more night.
    WINCALL portalProc, portalPair.window, WM_LBUTTONDOWN, 0, 0
    call    deliver
    call    deliver
    call    deliver
    EXPECT  202, portalPair.here, 1
    call    deliver
    mov     eax, portalPair.here
    or      eax, portalPair[SIZEOF ACTOR].here
    or      eax, dword ptr portalHeld
    EXPECT  203, eax, 0
    EXPECT  204, night, 4

    ; ---- The stash ----

    ; 205 to 208: a raccoon with nothing to show has no stash. One that has won
    ; something piles it up next to its bed, away from the side of the screen.
    mov     stashed, 0
    mov     pet.x, 0
    call    showStash
    EXPECT  205, stash.here, 0
    mov     stashed, 2
    call    showStash
    EXPECT  206, stash.here, 1
    EXPECT  207, stash.x, 64
    mov     eax, screenInfo.workRight
    sub     eax, 64
    mov     pet.x, eax
    call    showStash
    mov     eax, screenInfo.workRight
    sub     eax, 128
    EXPECT  208, stash.x, eax

    ; 209 to 211: it grows.
    lea     rax, spritePile1
    EXPECT  209, stash.sprite, rax
    mov     stashed, 3
    call    showStash
    lea     rax, spritePile2
    EXPECT  210, stash.sprite, rax
    mov     stashed, 6
    call    showStash
    lea     rax, spritePile3
    EXPECT  211, stash.sprite, rax

    ; 212 and 213: every doughnut in the bin counts, even if the night is lost.
    ; And nothing lies about during a round.
    mov     stashed, 0
    mov     night, 1
    call    startRound
    EXPECT  212, stash.here, 0
    call    deliver
    mov     ecx, 3600
    call    updateGame
    EXPECT  213, stashed, 1

    ; 214: it brings them home, and there they are.
    call    layFlat
    mov     pet.x, 0
    mov     petState, IS_WALKING
    mov     ecx, 1
    call    walkPet
    EXPECT  214, stash.here, 1

    ; 215 and 216: a mouse that only lies there is not stroking. Neither is one
    ; that only goes up and down once.
    call    layFlat
    mov     ecx, IS_IDLE
    call    startFilm
    WINCALL strokes, 30, 6
    WINCALL strokes, 0, 1               ; back to 0, and there it stays
    mov     ecx, 89
    call    updateTouch
    WINCALL strokes, 0, 5
    mov     ecx, 1
    call    updateTouch
    THINK_FOR 1
    EXPECT  215, petState, IS_IDLE
    WINCALL touchPet, 0, WM_MOUSEMOVE, 0, 40 SHL 16
    WINCALL touchPet, 0, WM_MOUSEMOVE, 0, 0
    THINK_FOR 1
    EXPECT  216, petState, IS_IDLE

    ; 217: up and down is as good as to and fro.
    WINCALL touchPet, 0, WM_MOUSEMOVE, 0, 40 SHL 16
    THINK_FOR 1
    EXPECT  217, petState, IS_PLEASED

    ; 218: a pleased raccoon sits, and its hat goes down with its head.
    EXPECT  218, pet.topDrop, 3

    ; ---- In your hand ----

    ; 220 and 221: pressing and letting go in the same place is a click.
    mov     ecx, 90
    call    updateTouch                 ; no more stroking
    mov     gameState, NO_ROUND
    mov     homeward, 0
    mov     dreamLeft, 0
    call    layFlat
    WINCALL touchPet, 0, WM_LBUTTONDOWN, 0, 20 SHL 16 + 30
    WINCALL touchPet, 0, WM_LBUTTONUP, 0, 20 SHL 16 + 30
    EXPECT  220, dreamLeft, 600
    EXPECT  221, petHeld, 0

    ; 222 to 224: hands shake a little. But moving the mouse further than that
    ; picks it up.
    mov     dreamLeft, 0
    WINCALL touchPet, 0, WM_LBUTTONDOWN, 0, 20 SHL 16 + 30
    WINCALL touchPet, 0, WM_MOUSEMOVE, 0, 23 SHL 16 + 27
    EXPECT  222, petHeld, PRESSED
    WINCALL touchPet, 0, WM_MOUSEMOVE, 0, 15 SHL 16 + 30
    EXPECT  223, petHeld, CARRIED
    THINK_FOR 1
    EXPECT  224, petState, IS_HELD

    ; 225 to 228: letting go is not a click now. It falls.
    WINCALL touchPet, 0, WM_LBUTTONUP, 0, 15 SHL 16 + 30
    EXPECT  225, dreamLeft, 0
    WINCALL touchPet, 0, WM_CAPTURECHANGED, 0, 0
    EXPECT  226, petHeld, 0
    EXPECT  227, pet.resting, 0
    THINK_FOR 1
    EXPECT  228, petState, IS_FALLING

    ; 229 and 230: nobody puts a raccoon down to the pixel. With its feet a little
    ; too low, it still gets onto the window.
    WINDOW  0, NOTEPAD, 0, 300, 400, 450, 1
    mov     surfaceCount, 1
    PUT_AT  320
    mov     ecx, 1
    call    wander
    EXPECT  229, pet.standingOn, NOTEPAD
    EXPECT  230, petState, IS_LANDING

    ; 231: but not with half of it inside.
    PUT_AT  340
    WANDER_FOR 100
    EXPECT  231, pet.y, 636 * PIXEL

    ; 232: during a round, nobody can pick it up. That would be too easy.
    mov     night, 0
    call    startRound
    WINCALL touchPet, 0, WM_LBUTTONDOWN, 0, 0
    WINCALL touchPet, 0, WM_MOUSEMOVE, 0, 40
    EXPECT  232, petHeld, 0

    ; 233 to 235: pick it up on its way to bed, and it stays up. It drops its
    ; doughnuts right there.
    call    deliver
    mov     stash.here, 0
    EXPECT  233, homeward, 1
    WINCALL touchPet, 0, WM_LBUTTONDOWN, 0, 0
    WINCALL touchPet, 0, WM_MOUSEMOVE, 0, 40
    EXPECT  234, homeward, 0
    EXPECT  235, stash.here, 1

    ; 236: a round takes it out of your hand.
    mov     night, 0
    call    startRound
    EXPECT  236, petHeld, 0

    ; ---- Going for a walk ----

    ; 237 to 239: put down on three windows next to each other, like steps, it
    ; visits all of them, and comes back. It hops over the gaps.
    mov     gameState, NO_ROUND
    mov     homeward, 0
    mov     dreamLeft, 0
    WINDOW  0, NOTEPAD, 0, 200, 300, 650, 1
    WINDOW  1, BROWSER, 306, 251, 640, 650, 1
    WINDOW  2, SHELL, 648, 285, 1000, 650, 1
    mov     surfaceCount, 3
    PUT_AT  150
    WANDER_FOR 60
    mov     statesSeen, 0
    EXPECTVISIT 237, SHELL
    EXPECTVISIT 238, NOTEPAD
    mov     eax, statesSeen
    and     eax, 1 SHL IS_HOPPING + 1 SHL IS_FALLING + 1 SHL IS_LANDING
    EXPECT  239, eax, 1 SHL IS_HOPPING

    ; 258: and it landed exactly where it had imagined.
    mov     eax, imagined.x
    EXPECT  258, pet.x, eax

    ; 240: with nowhere to go, it turns around, and stays on its window.
    mov     surfaceCount, 1
    PUT_AT  200
    WANDER_FOR 60
    EXPECTSTAYS 240

    ; 259: the floor is no window, not even when it is close.
    WINDOW  0, NOTEPAD, 0, 600, 300, 650, 1
    PUT_AT  600
    WANDER_FOR 60
    EXPECTSTAYS 259

    ; 260: this window ends where the screen stops the raccoon. It must not jump up
    ; and down there for ever.
    WINDOW  0, NOTEPAD, 0, 300, 970, 650, 1
    PUT_AT  300
    WANDER_FOR 60
    EXPECTSTAYS 260

    ; 241 to 243: the same when the next one is too high, too low or too far.
    WINDOW  0, NOTEPAD, 0, 300, 300, 650, 1
    WINDOW  1, BROWSER, 306, 100, 640, 650, 1
    mov     surfaceCount, 2
    PUT_AT  300
    WANDER_FOR 60
    EXPECTSTAYS 241
    mov     surfaces[SIZEOF SURFACE].top, 500
    EXPECTSTAYS 242
    mov     surfaces[SIZEOF SURFACE].top, 300
    mov     surfaces[SIZEOF SURFACE].left, 550
    EXPECTSTAYS 243

    ; 244 and 245: a window in front hides the rest of this one. So climb that.
    WINDOW  0, BROWSER, 400, 250, 900, 650, 1
    WINDOW  1, NOTEPAD, 0, 300, 600, 650, 1
    PUT_AT  300
    EXPECTVISIT 244, BROWSER
    EXPECTVISIT 245, NOTEPAD

    ; 246 to 248: it stands still while it dreams, so that you can click that, and
    ; while you press the button. Then it goes on.
    mov     surfaceCount, 1
    WINDOW  0, NOTEPAD, 0, 300, 1000, 650, 1
    PUT_AT  300
    WANDER_FOR 200
    mov     dreamLeft, 600
    WANDER_FOR 2
    mov     ebx, pet.x
    WANDER_FOR 100
    EXPECT  246, pet.x, ebx
    mov     dreamLeft, 0
    mov     petHeld, PRESSED
    WANDER_FOR 100
    EXPECT  247, pet.x, ebx
    mov     petHeld, 0
    WANDER_FOR 100
    cmp     pet.x, ebx
    je      stoodStill

    ; 249 and 250: the walk takes three minutes. Two minutes later, it sleeps.
    PUT_AT  300
    WANDER_FOR 3 * 3600 + 60
    EXPECT  249, strollLeft, 0
    WANDER_FOR 2 * 3600 + 60
    EXPECT  250, petState, IS_SLEEPING

    ; 261: when the time is up, it stops in the middle of a step.
    PUT_AT  300
    WANDER_FOR 60
    mov     pacing, 1
    mov     strollLeft, 1
    WANDER_FOR 1
    EXPECT  261, pacing, 0

    ; 251: a round is more important than a walk.
    PUT_AT  300
    WANDER_FOR 100
    call    startRound
    mov     eax, strollLeft
    or      eax, pacing
    EXPECT  251, eax, 0
    mov     gameState, NO_ROUND

    ; 252 and 253: pull the window away while it is in the air, and it notices.
    WINDOW  0, NOTEPAD, 0, 200, 300, 650, 1
    WINDOW  1, BROWSER, 306, 251, 640, 650, 1
    mov     surfaceCount, 2
    PUT_AT  200
    mov     ebx, 4000
notYetHopping:
    dec     ebx
    jz      neverHopped
    WANDER_FOR 1
    cmp     hopping, 0
    je      notYetHopping
    mov     surfaceCount, 0
    mov     statesSeen, 0
    WANDER_FOR 100
    bt      statesSeen, IS_FALLING
    setc    al
    movzx   eax, al
    EXPECT  252, eax, 1
    EXPECT  253, pet.y, 636 * PIXEL

    ; 254 to 256: with no room to stand up, it ducks, and crawls. That is good
    ; enough for a round, too.
    call    endStroll
    WINDOW  0, NOTEPAD, 0, 37, 300, 650, 1
    mov     surfaceCount, 1
    PLACE   (37 - PET_SIZE), 0, 636
    mov     pet.resting, 1
    mov     pet.standingOn, NOTEPAD
    mov     ecx, IS_IDLE
    call    startFilm
    THINK_FOR 1
    EXPECT  254, petState, IS_DUCKING
    mov     gameState, PLAYING
    THINK_FOR 1
    EXPECT  255, petState, IS_CRAWLING
    mov     pet.facingLeft, 0
    mov     ecx, 1
    call    walkPet
    EXPECT  256, pet.x, 102
    mov     gameState, NO_ROUND

    ; 257: and it gets up there by itself.
    WINDOW  0, NOTEPAD, 0, 37, 459, 650, 1
    WINDOW  1, BROWSER, 463, 88, 1000, 650, 1
    mov     surfaceCount, 2
    PUT_AT  88
    mov     pet.x, 700
    EXPECTVISIT 257, NOTEPAD

    ; ---- The flood ----

    ; 264: most nights are dry.
    call    endStroll
    mov     homeward, 0
    mov     pet.sinks, PET_SINKS
    mov     box.sinks, BOX_SINKS
    mov     bin.sinks, BIN_SINKS
    mov     floorY, 636 * PIXEL
    mov     night, 3
    call    startRound
    SOAK_FOR 600
    EXPECT  264, seaDepth, 0

    ; 265 and 266: in the fifth, the water comes after three seconds. In each step
    ; it rises by 8 of 65536 parts of the screen, which is 700 pixels high.
    mov     night, 4
    call    startRound
    SOAK_FOR 180
    EXPECT  265, seaDepth, 0
    SOAK_FOR 600
    EXPECT  266, seaDepth, 600 * 8 * 700

    ; 267: it stops where its picture ends, at half of the screen.
    SOAK_FOR 5000
    EXPECT  267, seaDepth, (700 / 2 - 8) * PIXEL

    ; 268 to 272: the picture has see-through air, foam on the waves, light below
    ; that, and water down to the last pixel. It is one wave wider than the screen.
    mov     rbx, seaPixels
    EXPECT  268, <dword ptr [rbx]>, 0
    EXPECT  269, <dword ptr [rbx + 20 * 4]>, 0E6D2DEE6h
    EXPECT  270, <dword ptr [rbx + 6 * 1064 * 4]>, 0E6D2DEE6h
    EXPECT  271, <dword ptr [rbx + 8 * 1064 * 4]>, 0B463869Bh
    EXPECT  272, <dword ptr [rbx + (350 * 1064 - 1) * 4]>, 8C214263h
    EXPECT  344, <dword ptr [rbx + (16 * 1064 + 48) * 4]>, 0B463869Bh
    EXPECT  345, <dword ptr [rbx + 16 * 1064 * 4]>, 8C214263h

    ; 273 and 274: who falls into the water floats, the raccoon up to its chin.
    mov     surfaceCount, 0
    mov     seaDepth, 100 * PIXEL
    PLACE   0, 0, 636
    call    fallUntilResting
    EXPECT  273, pet.y, (636 - 100 + 32) * PIXEL
    mov     box.here, 1
    mov     box.standingOn, 0
    mov     box.y, 0
    mov     box.speed, 0
    mov     box.resting, 0
    call    dropAllTheWay
    EXPECT  274, box.y, (636 - 100 + 20) * PIXEL
    EXPECT  338, heard, SOUND_SPLASH

    ; 275 and 276: and goes up with it.
    add     seaDepth, PIXEL
    WINCALL updateActor, ADDR pet, 1, 1
    EXPECT  275, pet.y, (636 - 101 + 32) * PIXEL
    call    dropAllTheWay
    EXPECT  276, box.y, (636 - 101 + 20) * PIXEL

    ; 277: where it can stand, it stands.
    mov     seaDepth, 32 * PIXEL
    PLACE   0, 0, 636
    call    fallUntilResting
    WINCALL updateActor, ADDR pet, 1, 1
    EXPECT  277, pet.y, 636 * PIXEL

    ; 278 to 280: a window above the water is as good as ever. When the water has
    ; reached its belly, it swims.
    WINDOW  0, NOTEPAD, 0, 500, 1000, 650, 1
    mov     surfaceCount, 1
    mov     seaDepth, 100 * PIXEL
    PLACE   300, 0, 636
    call    fallUntilResting
    WINCALL updateActor, ADDR pet, 1, 1
    EXPECT  278, pet.standingOn, NOTEPAD
    mov     seaDepth, 250 * PIXEL
    WINCALL updateActor, ADDR pet, 1, 1
    EXPECT  279, pet.standingOn, 0
    EXPECT  280, pet.y, (636 - 250 + 32) * PIXEL

    ; 281 and 282: it climbs out, onto an edge that is between its head and its
    ; feet.
    mov     surfaces.top, 460
    WINCALL updateActor, ADDR pet, 1, 1
    EXPECT  281, pet.standingOn, NOTEPAD
    EXPECT  282, pet.y, (460 - PET_SIZE) * PIXEL
    EXPECT  339, heard, SOUND_HOP

    ; 283 and 284: it cannot reach one that is higher, and boxes do not climb.
    mov     surfaces.top, 417
    SWIM
    WINCALL updateActor, ADDR pet, 1, 1
    EXPECT  283, pet.y, 418 * PIXEL
    mov     surfaces.top, 440
    call    dropAllTheWay
    EXPECT  284, box.y, (636 - 250 + 20) * PIXEL

    ; 342 and 343: a floating box is no reason for the raccoon to climb, and it does
    ; not climb onto the box like that, either. It has other ways.
    mov     seaDepth, 25 * PIXEL
    mov     surfaces.top, 680           ; its feet are at 700
    PLACE   636, 0, 636
    mov     pet.resting, 1
    call    dropAllTheWay
    EXPECT  342, pet.y, 636 * PIXEL
    WINDOW  0, OUR_BOX, 0, 440, 1000, 504, 1
    SWIM
    WINCALL updateActor, ADDR pet, 1, 1
    EXPECT  343, pet.standingOn, 0

    ; 346: a box that lands on a window above the water goes thump, as always.
    WINDOW  0, NOTEPAD, 0, 300, 1000, 650, 1
    mov     box.y, 0
    mov     box.speed, 0
    mov     box.resting, 0
    call    dropAllTheWay
    EXPECT  346, heard, SOUND_BOX

    ; 285 to 288: there is one splash, and then it swims, half as fast as it
    ; walks. The splash ends the squeak of the fall, but no tune.
    mov     surfaceCount, 0
    mov     box.x, 600
    mov     gameState, PLAYING
    mov     boredLeft, 0
    SWIM
    mov     ecx, SOUND_YAY
    call    playSound
    mov     ecx, SOUND_FALL
    call    playSound
    mov     ecx, IS_FALLING
    call    startFilm
    mov     heardCount, 0
    THINK_FOR 1
    EXPECT  285, petState, IS_SWIMMING
    EXPECT  286, heard, SOUND_SPLASH
    ISPLAYING SOUND_FALL
    EXPECT  287, eax, 0
    ISPLAYING SOUND_YAY
    EXPECT  288, eax, 1
    mov     ebx, 100
paddling:
    THINK_FOR 1
    dec     ebx
    jnz     paddling
    EXPECT  289, heardCount, 1
    mov     pet.facingLeft, 0
    mov     ecx, 1
    call    walkPet
    EXPECT  290, pet.x, 101

    ; 347 and 348: it does not swim in a puddle, or on a window.
    PLACE   636, 0, 636
    mov     pet.resting, 1
    mov     seaDepth, 32 * PIXEL
    THINK_FOR 1
    EXPECT  347, petState, IS_WALKING
    SWIM
    mov     pet.standingOn, NOTEPAD
    THINK_FOR 1
    EXPECT  348, petState, IS_WALKING
    mov     pet.standingOn, 0

    ; 291 to 293: a wet doughnut falls apart. While it swims, it cannot take
    ; another one. Then it can.
    mov     night, 4
    call    startRound
    SWIM
    mov     petState, IS_SWIMMING
    mov     hasSnack, 1
    mov     ecx, 1
    call    updateGame
    EXPECT  291, hasSnack, 0
    mov     eax, pet.x
    mov     snack.x, eax
    mov     eax, pet.y
    mov     snack.y, eax
    mov     ecx, 1
    call    updateGame
    EXPECT  292, hasSnack, 0
    mov     petState, IS_SITTING
    mov     ecx, 1
    call    updateGame
    EXPECT  293, hasSnack, 1

    ; 294 to 296: the bin floats, and five doughnuts are enough.
    EXPECT  294, bin.y, (636 - 250 + 4) * PIXEL
    call    deliver
    EXPECTSIGN 295, 3, 1, SLASH, 5
    call    deliver
    call    deliver
    call    deliver
    EXPECT  296, gameState, PLAYING
    call    deliver
    EXPECT  297, gameState, ROUND_OVER
    lea     rax, spriteHatCaptain
    EXPECT  298, pet.top, rax

    ; 299: after the last night comes the first.
    EXPECT  299, night, 0

    ; 300 to 302: when the round is over, somebody pulls the plug. The raccoon
    ; goes down with the water, and lands on its feet.
    SWIM
    mov     ebx, 90
goingDown:
    SOAK_FOR 1
    mov     edx, pet.resting            ; it may let go only at the very end
    or      edx, seaDepth
    jnz     stillFloating
    mov     ebx, 1
stillFloating:
    WINCALL updateActor, ADDR pet, 1, 1
    EXPECT  300, pet.resting, 1
    dec     ebx
    jnz     goingDown
    EXPECT  301, seaDepth, 0
    EXPECT  302, pet.y, 636 * PIXEL

    ; 303 and 304: pressing Play in the middle of it does that at once. Then the
    ; raccoon is in the air.
    mov     night, 4
    call    startRound
    SWIM
    call    startRound
    EXPECT  303, seaDepth, 0
    EXPECT  304, pet.resting, 0

    ; 340 and 341: after a hiccup, the last of the water can go all at once. Whatever
    ; was floating on it must not stay in the air.
    mov     gameState, ROUND_OVER
    mov     seaDepth, 50 * PIXEL
    mov     box.here, 1
    mov     box.standingOn, 0
    mov     box.y, (636 - 50 + 20) * PIXEL
    mov     box.resting, 1
    mov     ecx, 20
    call    updateFlood
    EXPECT  340, seaDepth, 0
    EXPECT  341, box.resting, 0

    ; ---- The save file ----

    ; 305: no file, no change.
    mov     gameState, NO_ROUND
    mov     diskSize, 0
    mov     night, 2
    call    loadGame
    EXPECT  305, night, 2

    ; 306 to 312: it writes when a round is over, and not before. 24 bytes, and
    ; nothing stays open.
    mov     filesWritten, 0
    mov     night, 0
    mov     hatWon, 0
    mov     stashed, 4
    mov     qword ptr bestStars, 0
    call    startRound
    EXPECT  306, filesWritten, 0
    call    deliver
    EXPECT  307, filesWritten, 1
    EXPECT  308, diskSize, 24
    mov     rax, qword ptr firstSave
    EXPECT  309, <qword ptr diskFile>, rax
    mov     rax, qword ptr firstSave + 8
    EXPECT  310, <qword ptr diskFile + 8>, rax
    mov     rax, qword ptr firstSave + 16
    EXPECT  311, <qword ptr diskFile + 16>, rax
    EXPECT  312, filesOpen, 0

    ; 313 to 315: half a night is not worth writing down, but a lost one is. The
    ; doughnuts in it count.
    call    startRound
    call    deliver
    EXPECT  313, filesWritten, 1
    mov     ecx, 3600
    call    updateGame
    EXPECT  314, filesWritten, 2
    EXPECT  315, <dword ptr diskFile + 12>, 6

    ; 316 to 320: and then it is all there again.
    INSERT_DISK
    call    loadGame
    EXPECT  316, night, 3
    EXPECT  317, stashed, 12
    lea     rax, spriteHatRain
    EXPECT  318, pet.top, rax
    mov     rax, qword ptr goodSave + 16
    EXPECT  319, <qword ptr bestStars>, rax
    EXPECT  320, filesOpen, 0

    ; 350 to 357: one wrong byte, and it does not believe any of it.
    xor     ebx, ebx
nextBadOne:
    INSERT_DISK
    lea     rdx, badSaves
    movzx   ecx, byte ptr [rdx + rbx * 2]
    mov     al, [rdx + rbx * 2 + 1]
    lea     rdx, diskFile
    mov     [rdx + rcx], al
    mov     night, 2
    mov     stashed, 7
    mov     hatWon, 1
    mov     qword ptr bestStars, 0
    call    loadGame
    mov     eax, night
    shl     eax, 8
    or      eax, stashed
    shl     eax, 8
    or      eax, hatWon
    or      eax, dword ptr bestStars
    cmp     eax, 20701h
    jne     believedIt
    inc     ebx
    cmp     ebx, BAD_SAVES
    jb      nextBadOne

    ; 327: and neither if the end is missing. What it read before must not fill in
    ; for that.
    INSERT_DISK
    call    loadGame
    mov     diskSize, 23
    mov     night, 2
    call    loadGame
    EXPECT  327, night, 2

    ; 328 to 331: without a folder, or with one whose name is too long, it does not
    ; even try. If there is no way to open the file, it lives with that.
    mov     filesOpened, 0
    mov     folderSize, 0
    call    saveGame
    mov     folderSize, 261             ; one letter more than there is room for
    call    saveGame
    EXPECT  328, filesOpened, 0
    mov     folderSize, 40
    mov     filesWritten, 0
    mov     diskBroken, 1
    call    saveGame
    EXPECT  329, filesWritten, 0
    EXPECT  330, filesOpen, 0
    mov     diskBroken, 0
    call    saveGame
    EXPECT  331, filesWritten, 1

    ; 332 and 333: it remembers the best night, and not the last one.
    mov     qword ptr bestStars, 0
    WINCALL winAfter, 51 * 60
    EXPECT  332, bestStars, 1
    WINCALL winAfter, 1
    WINCALL winAfter, 41 * 60
    EXPECT  333, bestStars, 3

    ; 334 to 337: the menu says how well that went, if there is something to say.
    mov     night, 0
    mov     bestStars, 0
    call    nightTitle
    EXPECT  334, <dword ptr [rax]>, "yalP"
    EXPECT  335, <byte ptr [rax + 26]>, 0
    mov     bestStars, 2
    call    nightTitle
    EXPECT  336, <dword ptr [rax + 26]>, " 2( "
    EXPECT  337, <dword ptr [rax + 38]>, ")sr"

    WINCALL ExitProcess, 0
believedIt:
    lea     ecx, [rbx + 350]
    WINCALL ExitProcess, rcx
stoodStill:
    WINCALL ExitProcess, 248
neverHopped:
    WINCALL ExitProcess, 262
badSecond:
    WINCALL ExitProcess, 127
notHigher:
    WINCALL ExitProcess, 139
blinkedTooEarly:
    WINCALL ExitProcess, 74
badX:
    WINCALL ExitProcess, 67
badY:
    WINCALL ExitProcess, 68
badBin:
    WINCALL ExitProcess, 69
    int     3
start ENDP

; ----------------------------------------------------------------------------
; live - walk and think, the way updateWorld does it
;
; Inputs:  ecx = steps
; Output:  pet, petState
; Changes: rax, rcx, rdx, r8 to r11, flags, and what the brain remembers
; ----------------------------------------------------------------------------
live PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    mov     ebx, ecx
    call    walkPet
    mov     ecx, ebx
    call    think
    add     rsp, 20h
    pop     rbx
    ret
live ENDP

; ----------------------------------------------------------------------------
; liveOn - live for many steps, one at a time, as if we were watching
;
; Inputs:  ecx = steps
; Output:  pet, petState
; Changes: rax, rcx, rdx, r8 to r11, flags, and what the brain remembers
; ----------------------------------------------------------------------------
liveOn PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    mov     ebx, ecx
oneMore:
    mov     ecx, 1
    call    live
    mov     eax, pet.x                  ; showActor would do this
    mov     pet.shownX, eax
    mov     eax, pet.y
    sar     eax, PIXEL_SHIFT
    mov     pet.shownY, eax
    dec     ebx
    jnz     oneMore
    add     rsp, 20h
    pop     rbx
    ret
liveOn ENDP

; ----------------------------------------------------------------------------
; wander - live between rounds, one step at a time, the way updateWorld does it
;
; Inputs:  ecx = steps
; Output:  pet, petState, statesSeen
; Changes: rax, rcx, rdx, r8 to r11, flags, and what the brain remembers
; ----------------------------------------------------------------------------
wander PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    mov     ebx, ecx
oneMore:
    mov     ecx, 1
    mov     edx, 1                      ; the list is always fresh here
    call    movePet
    mov     ecx, 1
    call    think
    mov     eax, petState
    bts     statesSeen, eax
    mov     eax, pet.x                  ; showActor would do this
    mov     pet.shownX, eax
    mov     eax, pet.y
    sar     eax, PIXEL_SHIFT
    mov     pet.shownY, eax
    dec     ebx
    jnz     oneMore
    add     rsp, 20h
    pop     rbx
    ret
wander ENDP

; ----------------------------------------------------------------------------
; soak - let the water rise or fall, one step at a time
;
; Inputs:  ecx = steps
; Output:  seaDepth
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
soak PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    mov     ebx, ecx
oneMore:
    mov     ecx, 1
    call    updateFlood
    dec     ebx
    jnz     oneMore
    add     rsp, 20h
    pop     rbx
    ret
soak ENDP

; ----------------------------------------------------------------------------
; visit - live until it stands on some window
;
; Inputs:  ecx = the window
; Output:  eax = 1 if it got there, 0 if it touched the floor or took too long
; Changes: rcx, rdx, r8 to r11, flags, pet, and what the brain remembers
; ----------------------------------------------------------------------------
visit PROC FRAME
    push    rbx
    .pushreg rbx
    push    rsi
    .pushreg rsi
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     esi, ecx                    ; rsi = where it should go
    mov     ebx, 4000                   ; ebx = steps left
oneMore:
    WANDER_FOR 1
    cmp     pet.standingOn, rsi
    je      there
    cmp     pet.y, 636 * PIXEL
    jge     failed
    dec     ebx
    jnz     oneMore
failed:
    xor     eax, eax
    jmp     done
there:
    mov     eax, 1
done:
    add     rsp, 28h
    pop     rsi
    pop     rbx
    ret
visit ENDP

; ----------------------------------------------------------------------------
; deliver - take the pet to the snack, and then to the bin
;
; Inputs:  a round that is going on
; Output:  whatever the referee says
; Changes: rax, rcx, rdx, r8 to r11, flags, pet, and the game
; ----------------------------------------------------------------------------
deliver PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     eax, snack.x
    mov     pet.x, eax
    mov     eax, snack.y
    mov     pet.y, eax
    mov     ecx, 1
    call    updateGame
    mov     eax, bin.x
    mov     pet.x, eax
    mov     eax, bin.y
    mov     pet.y, eax
    mov     ecx, 1
    call    updateGame
    add     rsp, 28h
    ret
deliver ENDP

; ----------------------------------------------------------------------------
; winAfter - win the first night after so many steps, and wait for the stars
;
; Inputs:  ecx = steps
; Output:  whatever the sign says
; Changes: rax, rcx, rdx, r8 to r11, flags, pet, and the game
; ----------------------------------------------------------------------------
winAfter PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    mov     ebx, ecx
    mov     night, 0
    call    startRound
    PLACE   500, 0, 500
    mov     ecx, ebx
    call    updateGame
    call    deliver
    mov     ecx, 90
    call    updateGame
    add     rsp, 20h
    pop     rbx
    ret
winAfter ENDP

; ----------------------------------------------------------------------------
; strokes - move the mouse across the raccoon, to and fro
;
; Inputs:  ecx = how many pixels each time, edx = how many times
; Output:  whatever it makes of that
; Changes: rax, rcx, rdx, r8 to r11, flags
; ----------------------------------------------------------------------------
strokes PROC FRAME
    push    rbx
    .pushreg rbx
    push    rsi
    .pushreg rsi
    push    rdi
    .pushreg rdi
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    mov     esi, ecx                    ; esi = how far
    mov     ebx, edx                    ; ebx = strokes left
    xor     edi, edi                    ; edi = where the mouse is
nextStroke:
    WINCALL touchPet, 0, WM_MOUSEMOVE, 0, rdi
    xor     edi, esi                    ; from 0 to there, and back to 0
    dec     ebx
    jns     nextStroke
    add     rsp, 20h
    pop     rdi
    pop     rsi
    pop     rbx
    ret
strokes ENDP

; ----------------------------------------------------------------------------
; fallOnce - let the pet fall until it hits something, whatever happens then
;
; Inputs:  pet, and a list of windows
; Output:  pet, which now rests, or is on its way up again
; Changes: rax, rcx, rdx, r8 to r11, flags
; ----------------------------------------------------------------------------
fallOnce PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    mov     ebx, 1000                   ; it may be on its way up, still
goingUp:
    WINCALL updateActor, ADDR pet, 1, 1
    dec     ebx
    jz      done
    cmp     pet.speed, 0
    jl      goingUp
goingDown:
    WINCALL updateActor, ADDR pet, 1, 1
    dec     ebx
    jz      done
    cmp     pet.speed, 0
    jg      goingDown                   ; resting is 0, and a bounce is less
done:
    add     rsp, 20h
    pop     rbx
    ret
fallOnce ENDP

; ----------------------------------------------------------------------------
; layFlat - put the pet and the box on the floor, and one window on the desktop
;
; Inputs:  none
; Output:  pet, box and the list
; Changes: rax, flags
; ----------------------------------------------------------------------------
layFlat PROC
    PLACE   500, 0, 500
    mov     pet.resting, 1
    mov     box.resting, 1
    WINDOW  0, NOTEPAD, 100, 300, 500, 450, 1
    mov     surfaceCount, 1
    ret
layFlat ENDP

; ----------------------------------------------------------------------------
; shake - move the window in the list from side to side
;
; Each swing takes 5 steps.
;
; Inputs:  ecx = how far its left side goes in one swing
;          edx = and its right side
;          r8d = how many swings
; Output:  the list, and whatever happens because of it
; Changes: rax, rcx, rdx, r8 to r11, flags
; ----------------------------------------------------------------------------
shake PROC FRAME
    push    rbx
    .pushreg rbx
    push    rsi
    .pushreg rsi
    push    rdi
    .pushreg rdi
    push    r12
    .pushreg r12
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     r12d, r8d                   ; r12d = swings left
    mov     r8d, 5
    mov     esi, edx
    mov     eax, ecx
    cdq
    idiv    r8d
    mov     edi, eax                    ; edi = how far the left side goes per step
    mov     eax, esi
    cdq
    idiv    r8d
    mov     esi, eax                    ; esi = and the right side
nextSwing:
    mov     ebx, 5
nextStep:
    add     surfaces.left, edi
    add     surfaces.right, esi
    WINCALL feelShaking, ADDR surfaces, 1
    dec     ebx
    jnz     nextStep
    neg     edi
    neg     esi
    dec     r12d
    jnz     nextSwing
    add     rsp, 28h
    pop     r12
    pop     rdi
    pop     rsi
    pop     rbx
    ret
shake ENDP

; ----------------------------------------------------------------------------
; dropAllTheWay - let the box fall until it lies still, and a little longer
;
; Inputs:  box
; Output:  box
; Changes: rax, rcx, rdx, r8 to r11, flags, heard, heardCount
; ----------------------------------------------------------------------------
dropAllTheWay PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    mov     ebx, 100
oneMore:
    mov     edx, 1
    xor     r8d, r8d
    call    dropBox
    dec     ebx
    jnz     oneMore
    add     rsp, 20h
    pop     rbx
    ret
dropAllTheWay ENDP

; ----------------------------------------------------------------------------
; touchesGround - is there anything in the lowest row of the picture?
;
; Inputs:  picture
; Output:  eax = 1 if there is, otherwise 0
; Changes: rcx, rdx, flags
; ----------------------------------------------------------------------------
touchesGround PROC
    lea     rdx, picture + (PET_SIZE - 1) * PET_SIZE * 4
    mov     ecx, PET_SIZE
    xor     eax, eax
nextOne:
    or      eax, [rdx]                  ; see-through pixels are 0
    add     rdx, 4
    dec     ecx
    jnz     nextOne
    test    eax, eax
    jz      nothing
    mov     eax, 1
nothing:
    ret
touchesGround ENDP

; ----------------------------------------------------------------------------
; Our own loudspeakers. They take the place of the ones in Windows, and make no
; noise.
;
; The linker looks here first, so the real ones never get a chance. Otherwise
; the self-test would play a thousand rounds out loud.
;
; The sounds get connected in the order of their numbers. So connection 1 is
; sound 0, the silence. After connecting again, the numbers go on from there.
; ----------------------------------------------------------------------------
waveOutOpen PROC
    inc     connections
    mov     eax, connections
    mov     [rcx], rax
    xor     eax, eax                    ; 0 means that it worked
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

; Inputs:  rcx = the connection, rdx = address of a WAVEHDR
; Changes: rax, rcx, rdx, r8, flags, soundsNow, heard, heardCount, broken
waveOutWrite PROC
    cmp     broken, 0
    je      works
    dec     broken
    mov     eax, 6                      ; "there is no driver"
    ret
works:
    or      dword ptr [rdx + 24], WHDR_INQUEUE
    cmp     ecx, LENGTHOF soundsNow
    jae     tooMany
    lea     r8, soundsNow
    mov     [r8 + rcx * 8], rdx
    lea     eax, [rcx - 1]
    xor     edx, edx
    mov     ecx, SOUNDS
    div     ecx                         ; edx = the remainder: the sound
    test    edx, edx
    jz      onlySilence
    mov     heard, edx
    inc     heardCount
onlySilence:
    xor     eax, eax
    ret
tooMany:
    sub     rsp, 28h
    WINCALL ExitProcess, 112            ; 112: it connects over and over again
    int     3
waveOutWrite ENDP

; Inputs:  rcx = the connection
; Changes: rax, r8, flags, soundsNow
waveOutReset PROC
    lea     r8, soundsNow
    mov     rax, [r8 + rcx * 8]
    test    rax, rax
    jz      quietAlready
    and     dword ptr [rax + 24], NOT WHDR_INQUEUE
    mov     qword ptr [r8 + rcx * 8], 0
quietAlready:
    xor     eax, eax
    ret
waveOutReset ENDP

; Inputs:  ecx = a sound, or 0 for the silence
; Output:  eax = 1 if one of its connections is playing, otherwise 0
; Changes: rcx, rdx, flags
hasConnectionPlaying PROC
    lea     rdx, soundsNow
    xor     eax, eax
    inc     ecx                         ; the first of its connections
nextConnection:
    cmp     qword ptr [rdx + rcx * 8], 0
    je      notThisOne
    mov     eax, 1
notThisOne:
    add     ecx, SOUNDS
    cmp     ecx, LENGTHOF soundsNow
    jb      nextConnection
    ret
hasConnectionPlaying ENDP

; ----------------------------------------------------------------------------
; Our own disk. Like the loudspeakers, it takes the place of the one in Windows.
; The self-test never writes to yours.
; ----------------------------------------------------------------------------
ExpandEnvironmentStringsW PROC
    mov     eax, folderSize
    ret
ExpandEnvironmentStringsW ENDP

; Changes: rax, flags, filesOpened, filesOpen
CreateFileW PROC
    inc     filesOpened
    cmp     diskBroken, 0
    jne     cannot
    cmp     diskSize, 0
    jne     opened
    cmp     dword ptr [rsp + 28h], OPEN_EXISTING    ; the fifth argument
    je      cannot
opened:
    inc     filesOpen
    mov     eax, 77                     ; some handle
    ret
cannot:
    mov     rax, INVALID_HANDLE_VALUE
    ret
CreateFileW ENDP

CloseHandle PROC
    cmp     ecx, 77
    jne     notOurs
    dec     filesOpen
notOurs:
    ret
CloseHandle ENDP

; Inputs:  rcx = the handle, rdx = where to, r8d = how many bytes,
;          r9 = where to write how many there were
; Changes: rax, rcx, r8, r10, flags
ReadFile PROC
    cmp     r8d, diskSize
    cmova   r8d, diskSize
    mov     [r9], r8d
    lea     r10, diskFile
nextByte:
    dec     r8d
    js      done
    mov     al, [r10 + r8]
    mov     [rdx + r8], al
    jmp     nextByte
done:
    mov     eax, 1
    ret
ReadFile ENDP

; Like in Windows, writing does not make a file shorter.
WriteFile PROC
    inc     filesWritten
    mov     [r9], r8d
    cmp     r8d, diskSize
    jbe     longEnough
    mov     diskSize, r8d
longEnough:
    lea     r10, diskFile
nextByte:
    dec     r8d
    js      done
    mov     al, [rdx + r8]
    mov     [r10 + r8], al
    jmp     nextByte
done:
    mov     eax, 1
    ret
WriteFile ENDP

; ----------------------------------------------------------------------------
; isProper - is this a proper home-made sound?
;
; Inputs:  rcx = address of its .wav file
; Output:  eax = 1 if it is, otherwise 0
; Changes: rcx, rdx, r8, r9, flags
; ----------------------------------------------------------------------------
isProper PROC
    xor     eax, eax
    cmp     dword ptr [rcx], "FFIR"     ; backwards, as numbers are in memory
    jne     no
    mov     r8d, [rcx + 40]             ; bytes of samples
    lea     r8, [rcx + r8 + 44]         ; r8 = the end
    add     rcx, 44
    xor     edx, edx                    ; edx = the furthest from the middle
nextOne:
    movsx   r9d, word ptr [rcx]
    mov     eax, r9d
    neg     eax
    cmovs   eax, r9d                    ; eax = the distance, never negative
    cmp     eax, edx
    cmova   edx, eax
    add     rcx, 2
    cmp     rcx, r8
    jb      nextOne
    test    eax, eax
    mov     eax, 0
    jnz     no                          ; the last one should be silent
    sub     edx, 2000
    cmp     edx, 18000
    jae     no
    inc     eax
no:
    ret
isProper ENDP

; ----------------------------------------------------------------------------
; petStep - let the pet fall for one step
;
; Inputs:  pet
; Output:  pet
; Changes: rax, rcx, rdx, r8 to r11, flags
; ----------------------------------------------------------------------------
petStep PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    WINCALL physicsStep, ADDR pet
    add     rsp, 28h
    ret
petStep ENDP

; ----------------------------------------------------------------------------
; fallUntilResting - take steps until the pet rests, but give up after 1000
;
; Inputs:  the pet
; Output:  eax = 1 if it came to rest, 0 if it never did
; Changes: rcx, rdx, r8 to r11, flags, and the pet
; ----------------------------------------------------------------------------
fallUntilResting PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    mov     ebx, 1000
again:
    call    petStep
    mov     eax, pet.resting
    test    eax, eax
    jnz     done
    dec     ebx
    jnz     again
done:
    add     rsp, 20h
    pop     rbx
    ret
fallUntilResting ENDP

; ----------------------------------------------------------------------------
; standOnNotepad - put the pet on a window from 0 to 400, with its top at 300
;
; Inputs:  none
; Output:  the pet and the list
; Changes: rax, rcx, rdx, r8 to r11, flags
; ----------------------------------------------------------------------------
standOnNotepad PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    WINDOW  0, NOTEPAD, 0, 300, 400, 450, 1
    mov     surfaceCount, 1
    PLACE   (300 - PET_SIZE), 0, 500
    call    petStep
    add     rsp, 28h
    ret
standOnNotepad ENDP

; ----------------------------------------------------------------------------
; follow - tell the pet where the first window in the list is now
;
; Inputs:  the list
; Output:  the pet
; Changes: rax, rcx, rdx, r8, r9, flags
; ----------------------------------------------------------------------------
follow PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    WINCALL followSurface, ADDR pet, ADDR surfaces
    add     rsp, 28h
    ret
follow ENDP

END
