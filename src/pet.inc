; ============================================================================
; pet.inc - facts about the raccoon and its things that several files need
; ============================================================================

SPRITE_SIZE     EQU 32                  ; width and height as drawn, in pixels
PET_SIZE        EQU SPRITE_SIZE * 2     ; and on the screen
BOX_TOP         EQU 12 * 2              ; the box starts this far down its picture
PIXEL_SHIFT     EQU 16                  ; fixed point, see physics.asm
MAX_RIDE        EQU 100                 ; pull a window away faster, and it falls off
ANY_DISTANCE    EQU 100000              ; pixels. Further than any screen is wide
WALK_SPEED      EQU 2                   ; pixels per step
CRAWL_SIZE      EQU 17 * 2              ; how high it is when it crawls
NIGHT_ROOM      EQU 8                   ; nights that fit into the save file

; How many pixels of a thing are under water when it floats.
PET_SINKS       EQU PET_SIZE / 2        ; up to its chin
BOX_SINKS       EQU 20
BIN_SINKS       EQU 4                   ; it must stay within reach

; What gameState can be.
NO_ROUND        EQU 0
PLAYING         EQU 1
ROUND_OVER      EQU 2                   ; the sign shows how it went

; What can be different at night, one bit each. See nights.asm.
SOGGY           EQU 1                   ; boxes fall apart under a raccoon
POWERS          EQU 2                   ; windows do things
PORTALS         EQU 4                   ; there are two holes in the desktop
FLOOD           EQU 8                   ; somebody left the tap on

; What a window can do then.
TRAMPOLINE      EQU 1                   ; small ones throw the raccoon back up
BELT            EQU 2                   ; wide ones move it along

SLEEP_AFTER     EQU 2 * 60 * 60         ; steps. Two minutes without excitement

; What the raccoon can be doing. The tables in brain.asm use these numbers.
IS_IDLE         EQU 0
IS_WALKING      EQU 1
IS_FALLING      EQU 2
IS_LANDING      EQU 3
IS_SITTING      EQU 4
IS_SLEEPING     EQU 5
IS_PLEASED      EQU 6                   ; somebody is stroking it
IS_HELD         EQU 7                   ; it hangs from your hand
IS_HOPPING      EQU 8                   ; from one window to the next
IS_CRAWLING     EQU 9                   ; walking, with no room to stand up
IS_DUCKING      EQU 10                  ; and not even walking
IS_SWIMMING     EQU 11                  ; the water is too deep to stand in

; What petHeld can be, apart from 0. See touch.asm.
PRESSED         EQU 1                   ; the button is down. It may be just a click
CARRIED         EQU 2                   ; the mouse has moved, so it is not

; The font in sprites.asm. 0 to 9 are the digits.
LETTER_A        EQU 10
LETTER_W        EQU 11
LETTER_Y        EQU 12
LETTER_N        EQU 13
SLASH           EQU 14

STROKE_ENOUGH   EQU 100                 ; pixels of stroking until it is pleased

; What it can sound like. GRAB to PLAY are tunes. See sound.asm. The recordings
; have the same numbers in raxcoon.rc.
SOUND_STEP1     EQU 1
SOUND_STEP2     EQU 2
SOUND_NAP       EQU 3
SOUND_FALL      EQU 4
SOUND_BOX       EQU 5
SOUND_LAND      EQU 6
SOUND_HOP       EQU 7
SOUND_GRAB      EQU 8
SOUND_YAY       EQU 9
SOUND_AWW       EQU 10
SOUND_PLAY      EQU 11
SOUND_SPLASH    EQU 12
SOUNDS          EQU 13                  ; how many there are, with the silence

; One picture of a film. See brain.asm.
SHOT STRUCT
    drawing         DWORD ?             ; where it is, from the start of the program
    steps           WORD ?              ; how long to show it. 0 ends the film
    head            SBYTE ?             ; how many pixels lower the head is
    sound           BYTE ?              ; what to play when it appears, or 0
SHOT ENDS

; Something of ours on the desktop: the raccoon, the box, the snack or the bin.
; Each has its own window. The first two also fall, land and get carried along.
ACTOR STRUCT
    window          QWORD ?             ; the handle of its own window
    standingOn      QWORD ?             ; the window under its feet, 0 is the floor
    sprite          QWORD ?             ; what it should look like
    shownSprite     QWORD ?             ; what it looks like now. 0 means repaint
    text            QWORD ?             ; letters to paint on top, or 0
    top             QWORD ?             ; a sprite to paint on top, or 0
    x               DWORD ?             ; left edge, in whole pixels
    y               DWORD ?             ; top edge, in fixed point
    speed           DWORD ?             ; fixed point, per step. Down is positive
    resting         DWORD ?             ; 1 when standing, 0 when falling
    underLeft       DWORD ?             ; where the window under it was last time
    underTop        DWORD ?
    underRight      DWORD ?
    shownX          DWORD ?             ; where its own window is on the screen
    shownY          DWORD ?
    here            DWORD ?             ; 1 while it is on the desktop
    facingLeft      DWORD ?             ; 1 to draw it mirrored
    shownFacing     DWORD ?             ; how it is drawn now
    topDrop         DWORD ?             ; how many rows lower the one on top goes
    sinks           DWORD ?             ; how much of it is under water, afloat
ACTOR ENDS

; A window as the raccoon sees it: where it is, and whether to stand on it.
SURFACE STRUCT
    window          QWORD ?
    left            DWORD ?             ; these four in the order Windows uses
    top             DWORD ?
    right           DWORD ?
    bottom          DWORD ?
    counts          DWORD ?             ; 1 for a real window, 0 for menus and such
    standable       DWORD ?             ; 1 if there is room to stand on top
SURFACE ENDS
.ERRNZ SIZEOF SURFACE - 32
