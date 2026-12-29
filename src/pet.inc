; ============================================================================
; pet.inc - facts about the raccoon and its box that several files need
; ============================================================================

SPRITE_SIZE     EQU 32                  ; width and height as drawn, in pixels
PET_SIZE        EQU SPRITE_SIZE * 2     ; and on the screen
BOX_TOP         EQU 12 * 2              ; the box starts this far down its picture
PIXEL_SHIFT     EQU 16                  ; fixed point, see physics.asm

; Something of ours that falls, lands and gets carried along. The raccoon is
; one and the box is another, so one set of rules moves both.
ACTOR STRUCT
    window          QWORD ?             ; the handle of its own window
    standingOn      QWORD ?             ; the window under its feet, 0 is the floor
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
