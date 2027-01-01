; ============================================================================
; brain.asm - decides what the raccoon is doing, and plays the film for it
;
; The raccoon is always in exactly one state, such as walking or asleep. Every
; state has a film: a few pictures, shown one after another. Which state comes
; next is written down in a table. To change its character, change the table.
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN box:ACTOR                        ; in box.asm
EXTERN boxHeld:DWORD
EXTERN seaDepth:DWORD                   ; in flood.asm
EXTERN boredLeft:DWORD                  ; in game.asm
EXTERN gameState:DWORD
EXTERN homeward:DWORD
EXTERN pet:ACTOR                        ; in physics.asm
EXTERN screenInfo:MONITORINFO
EXTERN spriteBlink:BYTE                 ; in sprites.asm
EXTERN spriteCrawl1:BYTE
EXTERN spriteCrawl2:BYTE
EXTERN spriteFall1:BYTE
EXTERN spriteFall2:BYTE
EXTERN spriteGlance:BYTE
EXTERN spriteHappy1:BYTE
EXTERN spriteHappy2:BYTE
EXTERN spriteHeld1:BYTE
EXTERN spriteHeld2:BYTE
EXTERN spriteIdle:BYTE
EXTERN spriteLand:BYTE
EXTERN spriteSit:BYTE
EXTERN spriteSleep1:BYTE
EXTERN spriteSleep2:BYTE
EXTERN spriteSwim1:BYTE
EXTERN spriteSwim2:BYTE
EXTERN spriteWalk1:BYTE
EXTERN spriteWalk2:BYTE
EXTERN playSound:PROC                   ; in sound.asm
EXTERN hopping:DWORD                    ; in stroll.asm
EXTERN pacing:DWORD
EXTERN petHeld:DWORD                    ; in touch.asm
EXTERN stroked:DWORD
EXTERN __ImageBase:BYTE                 ; the linker's name for our first byte

; What can be true about the raccoon right now. Each fact is one bit, so that
; all of them fit in one register.
IN_AIR          EQU 1
ON_BOX          EQU 2
BORED           EQU 4                   ; it has had enough of the box for now
ERRAND          EQU 8                   ; it has somewhere to go
QUIET           EQU 16                  ; nothing has happened for a long time
FILM_OVER       EQU 32                  ; the film got to its end just now
STROKED_ENOUGH  EQU 64                  ; somebody is being very nice to it
IN_HAND         EQU 128                 ; somebody has picked it up
HOPPING_NOW     EQU 256                 ; it is in the air, and it meant to be
LOW_CEILING     EQU 512                 ; standing up, it would bump its head
AFLOAT          EQU 1024                ; there is no floor within reach of its feet

ANY             EQU 0FFFFh              ; any state at all

; One line of the table below.
RULE STRUCT
    from            WORD ?              ; for which states, one bit each
    needs           WORD ?              ; facts that must all be true
    unless          WORD ?              ; facts that must all be false
    becomes         WORD ?              ; the next state
RULE ENDS

.const

; The whole mind of a raccoon. Read it from the top. The first line that fits
; wins, and the last line always fits.
rules           RULE <ANY, IN_HAND, 0, IS_HELD>
                RULE <ANY, HOPPING_NOW, LOW_CEILING, IS_HOPPING>
                RULE <ANY, HOPPING_NOW, 0, IS_CRAWLING>
                RULE <ANY, IN_AIR, 0, IS_FALLING>
                RULE <ANY, AFLOAT, 0, IS_SWIMMING>
                RULE <1 SHL IS_FALLING + 1 SHL IS_HELD, 0, 0, IS_LANDING>
                RULE <1 SHL IS_LANDING, 0, FILM_OVER, IS_LANDING>
                RULE <ANY, STROKED_ENOUGH, ERRAND + LOW_CEILING, IS_PLEASED>
                RULE <ANY, QUIET, 0, IS_SLEEPING>
                RULE <ANY, ON_BOX, BORED, IS_SITTING>
                RULE <ANY, ERRAND, LOW_CEILING, IS_WALKING>
                RULE <ANY, ERRAND, 0, IS_CRAWLING>
                RULE <ANY, LOW_CEILING, 0, IS_DUCKING>
                RULE <ANY, 0, 0, IS_IDLE>

; The films. Each line is a picture, how many steps to show it, how many pixels
; lower than usual the head is, and the sound it makes. The head is there for the
; doughnut. A line with 0 steps ends the film, and says where it goes on.
;
; IMAGEREL makes an address count from the start of the program. That fits in 4
; bytes. A full address takes 8, and Windows would have to correct every one of
; them when it loads the program.

    ; YOUR TURN
    ; Give the raccoon a habit of your own. There is no code to write.
    ;   1. Copy sprites\idle.txt to sprites\wink.txt and close one eye. Look at
    ;      sprites\blink.txt to see how that is done.
    ;   2. Add "EXTERN spriteWink:BYTE" to the list above.
    ;   3. Add two lines to idleFilm, just before its last one:
    ;          SHOT <IMAGEREL spriteWink, 20, 0, 0>
    ;          SHOT <IMAGEREL spriteIdle, 60, 0, 0>
    ; The build packs the new drawing, and the brain plays whatever it finds.

ALIGN 4
idleFilm        SHOT <IMAGEREL spriteIdle, 180, 0, 0>
                SHOT <IMAGEREL spriteBlink, 8, 0, 0>
                SHOT <IMAGEREL spriteIdle, 120, 0, 0>
                SHOT <IMAGEREL spriteGlance, 54, 0, 0>
                SHOT <IMAGEREL spriteIdle, 150, 0, 0>
                SHOT <IMAGEREL spriteBlink, 8, 0, 0>
                SHOT <IMAGEREL spriteIdle, 10, 0, 0>
                SHOT <IMAGEREL spriteBlink, 8, 0, 0>
                SHOT <IMAGEREL idleFilm, 0, 0, 0>

walkingFilm     SHOT <IMAGEREL spriteWalk1, 8, -2, SOUND_STEP1>
                SHOT <IMAGEREL spriteIdle, 8, 0, 0>
                SHOT <IMAGEREL spriteWalk2, 8, -2, SOUND_STEP2>
                SHOT <IMAGEREL spriteIdle, 8, 0, 0>
                SHOT <IMAGEREL walkingFilm, 0, 0, 0>

; A short drop is nothing. After a quarter of a second it notices that this is
; not a short drop, and says so, once.
fallingFilm     SHOT <IMAGEREL spriteFall1, 7, 0, 0>
                SHOT <IMAGEREL spriteFall2, 7, 0, 0>
                SHOT <IMAGEREL spriteFall1, 7, 0, SOUND_FALL>
stillFalling    SHOT <IMAGEREL spriteFall2, 7, 0, 0>
                SHOT <IMAGEREL spriteFall1, 7, 0, 0>
                SHOT <IMAGEREL stillFalling, 0, 0, 0>

landingFilm     SHOT <IMAGEREL spriteLand, 12, 16, SOUND_LAND>
                SHOT <IMAGEREL landingFilm, 0, 0, 0>

sittingFilm     SHOT <IMAGEREL spriteSit, 60, 6, SOUND_HOP>
                SHOT <IMAGEREL sittingFilm, 0, 0, 0>

; It rustles when it lies down, and not with every breath.
sleepingFilm    SHOT <IMAGEREL spriteSleep1, 54, 26, SOUND_NAP>
breathing       SHOT <IMAGEREL spriteSleep2, 54, 26, 0>
                SHOT <IMAGEREL spriteSleep1, 54, 26, 0>
                SHOT <IMAGEREL breathing, 0, 0, 0>

pleasedFilm     SHOT <IMAGEREL spriteHappy1, 30, 6, 0>
                SHOT <IMAGEREL spriteHappy2, 30, 6, 0>
                SHOT <IMAGEREL pleasedFilm, 0, 0, 0>

; It says "hup" when you pick it up. Then it hangs there, and swings its legs.
heldFilm        SHOT <IMAGEREL spriteHeld1, 18, 0, SOUND_HOP>
swinging        SHOT <IMAGEREL spriteHeld2, 18, 0, 0>
                SHOT <IMAGEREL spriteHeld1, 18, 0, 0>
                SHOT <IMAGEREL swinging, 0, 0, 0>

; One long stride, until it lands.
hoppingFilm     SHOT <IMAGEREL spriteWalk1, 60, -2, SOUND_HOP>
                SHOT <IMAGEREL spriteWalk1, 60, -2, 0>
                SHOT <IMAGEREL hoppingFilm, 0, 0, 0>

crawlingFilm    SHOT <IMAGEREL spriteCrawl1, 10, 26, SOUND_STEP1>
                SHOT <IMAGEREL spriteCrawl2, 10, 26, SOUND_STEP2>
                SHOT <IMAGEREL crawlingFilm, 0, 0, 0>

duckingFilm     SHOT <IMAGEREL spriteCrawl1, 60, 26, 0>
                SHOT <IMAGEREL duckingFilm, 0, 0, 0>

; One splash, and then it paddles.
swimmingFilm    SHOT <IMAGEREL spriteSwim1, 12, 4, SOUND_SPLASH>
paddling        SHOT <IMAGEREL spriteSwim2, 12, 6, 0>
                SHOT <IMAGEREL spriteSwim1, 12, 4, 0>
                SHOT <IMAGEREL paddling, 0, 0, 0>

; Which film belongs to which state, in the order of the numbers in pet.inc.
films           DD IMAGEREL idleFilm
                DD IMAGEREL walkingFilm
                DD IMAGEREL fallingFilm
                DD IMAGEREL landingFilm
                DD IMAGEREL sittingFilm
                DD IMAGEREL sleepingFilm
                DD IMAGEREL pleasedFilm
                DD IMAGEREL heldFilm
                DD IMAGEREL hoppingFilm
                DD IMAGEREL crawlingFilm
                DD IMAGEREL duckingFilm
                DD IMAGEREL swimmingFilm

.data?

PUBLIC filmLeft, headDrop, nowShowing, petState, quietTime

ALIGN 8
nowShowing      QWORD ?                 ; address of the SHOT on the screen
filmLeft        DWORD ?                 ; steps until the next one
petState        DWORD ?                 ; one of the states in pet.inc
quietTime       DWORD ?                 ; steps since something last happened
headDrop        DWORD ?                 ; how much lower the head is, in pixels

.code

; ----------------------------------------------------------------------------
; startFilm - go to another state, and play its film from the start
;
; Inputs:  ecx = the state
; Output:  petState, nowShowing, filmLeft
; Changes: rax, rcx, rdx
; ----------------------------------------------------------------------------
startFilm PROC
    mov     petState, ecx
    lea     rax, films
    mov     eax, [rax + rcx * 4]        ; so many bytes from the start
    lea     rdx, __ImageBase            ; and this is where the start is
    add     rax, rdx
    mov     nowShowing, rax
    movzx   ecx, [rax].SHOT.steps
    mov     filmLeft, ecx
    ret
startFilm ENDP


; ----------------------------------------------------------------------------
; isWalking - is it on its feet and on its way, standing up or not?
;
; Inputs:  petState
; Output:  eax = 1 if it is, otherwise 0
; Changes: flags
; ----------------------------------------------------------------------------
isWalking PROC
    mov     eax, 1
    cmp     petState, IS_WALKING
    je      done
    cmp     petState, IS_CRAWLING
    je      done
    xor     eax, eax
done:
    ret
isWalking ENDP


; ----------------------------------------------------------------------------
; think - look around, choose a state, and choose the picture for it
;
; Call this after the raccoon has moved, but before showing it.
;
; Inputs:  ecx = steps that passed since the last time. This can be a lot,
;                because we do not wake up while nothing happens
; Output:  petState, pet.sprite, headDrop
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and the data above
; ----------------------------------------------------------------------------
think PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    ; ---- Let the film run on ----

    mov     r11, nowShowing             ; r11 = the shot that is on the screen
    xor     r8d, r8d                    ; r8d = the facts. None yet
    mov     r9d, ecx                    ; r9d = steps that passed
    sub     filmLeft, ecx
    jg      lookAround                  ; the same picture for a little longer
nextShot:
    add     nowShowing, SIZEOF SHOT
    mov     rax, nowShowing
    movzx   edx, [rax].SHOT.steps
    test    edx, edx
    jz      atTheEnd
    add     filmLeft, edx
    jle     nextShot                    ; that one is over already, too
    jmp     lookAround
atTheEnd:
    or      r8d, FILM_OVER
    mov     eax, [rax].SHOT.drawing     ; not a picture, but the line to go on with
    lea     rdx, __ImageBase
    add     rax, rdx
    mov     nowShowing, rax
    movzx   edx, [rax].SHOT.steps
    mov     filmLeft, edx

    ; ---- Collect the facts ----

lookAround:
    cmp     pet.resting, 0
    jne     hasFooting
    or      r8d, IN_AIR
    cmp     hopping, 0
    je      notAfloat
    or      r8d, HOPPING_NOW
    jmp     notAfloat
hasFooting:
    cmp     pet.standingOn, 0
    jne     notAfloat
    cmp     seaDepth, PET_SINKS SHL PIXEL_SHIFT
    jle     notAfloat                   ; it can still stand
    or      r8d, AFLOAT
notAfloat:
    cmp     petHeld, CARRIED
    jne     notInHand
    or      r8d, IN_HAND
notInHand:
    mov     eax, pet.y
    sar     eax, PIXEL_SHIFT
    cmp     eax, screenInfo.workTop
    jge     enoughRoom
    or      r8d, LOW_CEILING
enoughRoom:
    mov     rax, box.window
    cmp     pet.standingOn, rax
    jne     notOnBox
    or      r8d, ON_BOX
notOnBox:
    cmp     boredLeft, 0
    jle     notBored
    or      r8d, BORED
notBored:
    mov     eax, homeward
    or      eax, pacing
    jnz     busy
    cmp     gameState, PLAYING
    jne     notBusy
busy:
    or      r8d, ERRAND
notBusy:

    ; Has anything happened? A hand on its fur, a round, a player with a box, or
    ; being somewhere else than the window on the screen says.
    cmp     stroked, STROKE_ENOUGH
    jl      notStroked
    or      r8d, STROKED_ENOUGH
    jmp     awake
notStroked:
    cmp     gameState, PLAYING
    je      awake
    cmp     boxHeld, 0
    jne     awake
    mov     eax, pet.x
    cmp     eax, pet.shownX
    jne     awake
    mov     eax, pet.y
    sar     eax, PIXEL_SHIFT
    cmp     eax, pet.shownY
    jne     awake
    ; Stop counting at the limit. Otherwise the number would, after a year of
    ; sleep, get too big for its register and turn negative.
    cmp     quietTime, SLEEP_AFTER
    jge     longQuiet
    add     quietTime, r9d
    jmp     decide
longQuiet:
    or      r8d, QUIET
    jmp     decide
awake:
    mov     quietTime, 0

    ; ---- Find the first rule that fits ----

decide:
    mov     ecx, petState
    mov     eax, 1
    shl     eax, cl                     ; eax = the bit of the state we are in
    mov     r9d, r8d
    not     r9d                         ; r9d = everything that is not true
    lea     r10, rules - SIZEOF RULE
nextRule:
    add     r10, SIZEOF RULE
    test    [r10].RULE.from, ax
    jz      nextRule                    ; not for this state
    test    [r10].RULE.needs, r9w
    jnz     nextRule                    ; it needs something that is not true
    test    [r10].RULE.unless, r8w
    jnz     nextRule

    movzx   ecx, [r10].RULE.becomes
    cmp     ecx, petState
    je      sameState                   ; and the film goes on
    call    startFilm
sameState:

    mov     r8, nowShowing
    movsx   ecx, [r8].SHOT.head
    mov     headDrop, ecx
    ; Hats are drawn for a raccoon that stands up straight, so they go down with
    ; the head. That is in pixels of the screen, and two of them make one row.
    sar     ecx, 1
    mov     pet.topDrop, ecx
    mov     eax, [r8].SHOT.drawing
    lea     rdx, __ImageBase
    add     rax, rdx
    mov     pet.sprite, rax

    ; A picture makes its sound when it appears, and not for as long as it stays.
    cmp     r8, r11
    je      done
    movzx   ecx, [r8].SHOT.sound
    call    playSound
done:
    add     rsp, 28h
    ret
think ENDP

END
