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
EXTERN boxProc:PROC
EXTERN dropBox:PROC
EXTERN moveToward:PROC
EXTERN headDrop:DWORD                   ; in brain.asm
EXTERN nowShowing:QWORD
EXTERN petState:DWORD
EXTERN quietTime:DWORD
EXTERN startFilm:PROC
EXTERN think:PROC
EXTERN awwText:BYTE                     ; in game.asm
EXTERN bin:ACTOR
EXTERN boredLeft:DWORD
EXTERN gameState:DWORD
EXTERN hasSnack:DWORD
EXTERN randomState:DWORD
EXTERN sitLeft:DWORD
EXTERN snack:ACTOR
EXTERN startRound:PROC
EXTERN updateGame:PROC
EXTERN walkPet:PROC
EXTERN yayText:BYTE
EXTERN floorY:DWORD                     ; in physics.asm
EXTERN followSurface:PROC
EXTERN hopOnBox:PROC
EXTERN pet:ACTOR
EXTERN physicsStep:PROC
EXTERN screenInfo:MONITORINFO
EXTERN drawSprite:PROC                  ; in sprites.asm
EXTERN palette:DWORD
EXTERN spriteBlink:BYTE
EXTERN awakeLeft:DWORD                  ; in sound.asm
EXTERN flopWave:BYTE
EXTERN keepAwake:PROC
EXTERN makeSounds:PROC
EXTERN openSounds:PROC
EXTERN otherStepWave:BYTE
EXTERN playSound:PROC
EXTERN soundOff:DWORD
EXTERN stepWave:BYTE
EXTERN switchSound:PROC
EXTERN createCanvas:PROC                ; in window.asm
EXTERN noteWindow:PROC                  ; in world.asm
EXTERN surfaceCount:DWORD
EXTERN surfaces:SURFACE
EXTERN __ImageBase:BYTE                 ; from the linker, see brain.asm

PIXEL           EQU 65536               ; one pixel, in fixed point
FULL_LIST       EQU 64                  ; MAX_SURFACES in world.asm

; Made-up window handles. Nothing here ever asks Windows about them.
OUR_PET         EQU 1
OUR_BOX         EQU 2
NOTEPAD         EQU 3
BROWSER         EQU 4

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

; Is this sound playing? 0 is the silence. Answers 1 or 0 in eax.
ISPLAYING MACRO sound
    mov     ecx, sound
    call    hasConnectionPlaying
ENDM

.const

; A sprite with colour 1 in its first pixel, colour 2 in its last, and 1022
; empty ones in between: 63 times 16, and 14 more.
testSprite      DB 10h, 63 DUP (0Fh), 0Dh, 20h

.data?

picture         DWORD PET_SIZE * PET_SIZE DUP (?)
afterPicture    DWORD ?                 ; must not be touched

; What the loudspeakers at the end of this file noticed. They note only sounds
; here, and not the silence.
ALIGN 8
soundsNow         QWORD 64 DUP (?)        ; the header each connection plays, or 0
connections     DWORD ?                 ; how many were ever opened
heard           DWORD ?                 ; the sound that started last
heardCount      DWORD ?                 ; how many started
broken          DWORD ?                 ; how many more times to fail

.code

start PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    mov     screenInfo.workRight, 1000
    mov     screenInfo.workBottom, 700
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
    WINCALL drawSprite, ADDR picture, ADDR testSprite, 0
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
    WINCALL drawSprite, ADDR picture, ADDR testSprite, 1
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
    EXPECT  108, connections, 2 * (SOUND_PLAY + 1)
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
    EXPECT  110, connections, 3 * (SOUND_PLAY + 1)
    EXPECT  111, heardCount, 1

    WINCALL ExitProcess, 0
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
    mov     ecx, SOUND_PLAY + 1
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
    add     ecx, SOUND_PLAY + 1
    cmp     ecx, LENGTHOF soundsNow
    jb      nextConnection
    ret
hasConnectionPlaying ENDP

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
