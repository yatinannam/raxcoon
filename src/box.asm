; ============================================================================
; box.asm - a cardboard box for when there is nothing else to stand on
;
; It is a small window of our own. The player can drag it, and the raccoon can
; stand on it.
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN floorUnder:PROC                  ; in flood.asm
EXTERN floorY:DWORD                     ; in physics.asm
EXTERN keepOnScreen:PROC
EXTERN pet:ACTOR
EXTERN screenInfo:MONITORINFO
EXTERN updateActor:PROC
EXTERN now:QWORD                        ; in clock.asm
EXTERN ticksPerSecond:QWORD
EXTERN boredLeft:DWORD                  ; in game.asm
EXTERN gameState:DWORD
EXTERN hasSnack:DWORD
EXTERN nightRules:DWORD                 ; in nights.asm
EXTERN playSound:PROC                   ; in sound.asm
EXTERN createActor:PROC                 ; in window.asm
EXTERN showActor:PROC
EXTERN spriteBox:BYTE                   ; in sprites.asm
EXTERN spritePuff1:BYTE
EXTERN spritePuff2:BYTE
EXTERN spriteSoggy1:BYTE
EXTERN spriteSoggy2:BYTE
EXTERN windowsOpen:DWORD                ; in world.asm

BOX_DISTANCE    EQU 160                 ; how far from the raccoon it drops
BOX_PATIENCE    EQU 5                   ; seconds before an unneeded box leaves
CARRY_SPEED     EQU 40                  ; pixels per step with a raccoon on it
THUMP_SPEED     EQU 3 SHL PIXEL_SHIFT   ; falling slower than this, it lands softly
SOGGY_LIFE      EQU 5 * 60              ; steps a soggy box carries a raccoon
BOX_AWAY        EQU 5 * 60              ; steps until there is a new one
PUFF_STEPS      EQU 20                  ; how long the dust takes to settle

.const

boxName         DB "RaxcoonBox", 0

.data?

PUBLIC box, boxHeld, boxLife, boxPuff, grabX, grabY

ALIGN 8
box             ACTOR <>
notNeededSince  QWORD ?                 ; 0 while the box is needed
boxHeld         DWORD ?                 ; 1 while the player holds it
boxLife         DWORD ?                 ; steps until a soggy box falls apart
boxPuff         DWORD ?                 ; steps until its dust has settled
boxAway         DWORD ?                 ; steps until another one may come
mouseX          DWORD ?                 ; GetCursorPos fills in both of these
mouseY          DWORD ?
grabX           DWORD ?                 ; where on the box the player took hold
grabY           DWORD ?

.code

; ----------------------------------------------------------------------------
; createBox - prepare the box, but do not show it yet
;
; Inputs:  none
; Output:  rax = 0 if it failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, box
; ----------------------------------------------------------------------------
createBox PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     box.resting, 1              ; nothing to do until it arrives
    mov     box.sinks, BOX_SINKS
    WINCALL createActor, ADDR box, ADDR boxName, ADDR boxProc, ADDR spriteBox
    add     rsp, 28h
    ret
createBox ENDP


; ----------------------------------------------------------------------------
; tidyBox - bring the box when it is needed, and take it away later
;
; It is needed during a round, and whenever no window is open. But when one has
; just left, give it a rest. After a round, that rest lasts until a window has
; been open.
;
; Call this after scanWindows.
;
; Inputs:  windowsOpen, gameState
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, box
; ----------------------------------------------------------------------------
tidyBox PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    cmp     gameState, PLAYING
    je      needed
    cmp     windowsOpen, 0
    jne     notNeeded
needed:
    mov     notNeededSince, 0
    mov     eax, box.here
    or      eax, boxAway
    jnz     done
    call    bringBox
    jmp     done

notNeeded:
    mov     boxAway, 0
    cmp     box.here, 0
    je      done
    ; Never pull it out from under the raccoon, or out of the player's hand.
    cmp     boxHeld, 0
    jne     stillUsed
    mov     rax, box.window
    cmp     pet.standingOn, rax
    je      stillUsed

    ; Opening the Start menu for a moment counts as a window too. So wait a
    ; little, or the box would come and go all the time.
    mov     rax, now
    cmp     notNeededSince, 0
    jne     waiting
    mov     notNeededSince, rax
waiting:
    sub     rax, notNeededSince
    imul    rcx, ticksPerSecond, BOX_PATIENCE
    cmp     rax, rcx
    jl      done
    call    foldBox
    mov     boxAway, 0                  ; back as soon as the windows are gone
    jmp     done

stillUsed:
    mov     notNeededSince, 0
done:
    add     rsp, 28h
    ret
tidyBox ENDP


; ----------------------------------------------------------------------------
; bringBox - drop a new box from above the screen, next to the raccoon
;
; Inputs:  none
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, box
; ----------------------------------------------------------------------------
bringBox PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    mov     eax, pet.x
    lea     ecx, [rax + BOX_DISTANCE + PET_SIZE]
    add     eax, BOX_DISTANCE
    cmp     ecx, screenInfo.workRight
    jle     fits
    sub     eax, BOX_DISTANCE * 2       ; no room on the right, so use the left
fits:
    mov     box.x, eax
    mov     eax, screenInfo.workTop
    sub     eax, PET_SIZE
    shl     eax, PIXEL_SHIFT
    mov     box.y, eax
    mov     box.speed, 0
    mov     box.standingOn, 0
    mov     box.resting, 0
    mov     box.here, 1
    lea     rax, spriteBox
    mov     box.sprite, rax
    mov     boxLife, SOGGY_LIFE
    mov     boxPuff, 0
    mov     boxAway, 0

    ; Move it before showing it, or it would flash up in its old place.
    WINCALL showActor, ADDR box
    WINCALL ShowWindow, box.window, SW_SHOWNOACTIVATE
    add     rsp, 28h
    ret
bringBox ENDP


; ----------------------------------------------------------------------------
; foldBox - the box is gone. A little dust is left
;
; The window stays for a moment, for the dust. But nobody can stand on it any
; more, and nobody can hold it.
;
; Inputs:  none
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, box
; ----------------------------------------------------------------------------
foldBox PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    cmp     box.here, 0
    je      done
    mov     box.here, 0
    mov     box.resting, 1
    mov     box.standingOn, 0
    mov     notNeededSince, 0
    mov     boxPuff, PUFF_STEPS
    mov     boxAway, BOX_AWAY

    ; Out of the player's hand. ReleaseCapture calls boxProc before it returns,
    ; and boxProc would drop a box that is held. So say first that it is not.
    cmp     boxHeld, 0
    je      notHeld
    mov     boxHeld, 0
    call    ReleaseCapture
notHeld:
    mov     ecx, SOUND_NAP              ; the rustle suits cardboard, too
    call    playSound
done:
    add     rsp, 28h
    ret
foldBox ENDP


; ----------------------------------------------------------------------------
; changeBox - let time pass for the box: it gets soggy, folds, and stays away
;
; Inputs:  ecx = steps taken
; Output:  box.sprite, and what the box is up to
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, box
; ----------------------------------------------------------------------------
changeBox PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    ; ---- Waiting for a new one ----

    cmp     gameState, PLAYING
    jne     notYet                      ; see tidyBox
    sub     boxAway, ecx
    jns     notYet
    mov     boxAway, 0                  ; never below, because tidyBox asks for 0
notYet:

    ; ---- The dust ----

    cmp     boxPuff, 0
    je      noDust
    lea     rax, spritePuff1
    lea     rdx, spritePuff2
    cmp     boxPuff, PUFF_STEPS / 2
    cmovle  rax, rdx
    mov     box.sprite, rax
    sub     boxPuff, ecx
    jg      stillDusty
    mov     boxPuff, 0
    WINCALL ShowWindow, box.window, SW_HIDE
    jmp     done
stillDusty:
    WINCALL showActor, ADDR box
    jmp     done
noDust:

    ; ---- Getting soggy ----

    test    nightRules, SOGGY
    jz      done
    cmp     box.here, 0
    je      done
    mov     rax, box.window
    cmp     pet.standingOn, rax
    jne     done                        ; it is the raccoon that wears it out
    sub     boxLife, ecx
    jle     fallsApart
    lea     rax, spriteBox
    lea     rdx, spriteSoggy1
    cmp     boxLife, SOGGY_LIFE * 2 / 3
    cmovl   rax, rdx
    lea     rdx, spriteSoggy2
    cmp     boxLife, SOGGY_LIFE / 3
    cmovl   rax, rdx
    mov     box.sprite, rax
    jmp     done
fallsApart:
    call    foldBox
done:
    add     rsp, 28h
    ret
changeBox ENDP


; ----------------------------------------------------------------------------
; carryBox - bring the box to the mouse pointer while the player holds it
;
; An empty box is light and goes wherever the mouse goes. With a raccoon on it,
; there is a speed limit, or the raccoon would slip off. It is high enough that a
; hand hardly ever reaches it. It used to be 8, and that felt like mud.
;
; Inputs:  ecx = steps taken
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, box
; ----------------------------------------------------------------------------
carryBox PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog

    imul    ebx, ecx, CARRY_SPEED       ; ebx = how far it can go at most
    mov     eax, MAX_RIDE               ; many steps at once, after a hiccup, must
    cmp     ebx, eax                    ; not throw the raccoon off either
    cmovg   ebx, eax

    ; YOUR TURN
    ; A doughnut is heavy. Make the box slower while the raccoon carries one.
    ;   1. Compare hasSnack with 0. If they are equal, jump to a new label just
    ;      after this comment.
    ;   2. If not, divide ebx by 4. Shifting it right with "shr" by 2 does that.
    ; The box was this slow all the time once. A player hated it. Do you?

    mov     rax, box.window
    cmp     pet.standingOn, rax
    je      heavy
    mov     ebx, ANY_DISTANCE
heavy:

    WINCALL followMouse, ADDR box, rbx, BOX_TOP
    mov     box.speed, 0
    mov     box.standingOn, 0
    mov     box.resting, 1              ; held things do not fall
    add     rsp, 20h
    pop     rbx
    ret
carryBox ENDP


; ----------------------------------------------------------------------------
; takeHold - the player pressed the mouse button on something. Follow the mouse
;
; Only one thing can be in a hand at a time, so they all share grabX and grabY.
;
; Inputs:  rcx = its window handle, r9 = lParam of the message
; Output:  grabX, grabY
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
takeHold PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    ; lParam says where on the window the click was: x in its lower 2 bytes, y in
    ; the next 2. Asking for the mouse position now would be wrong, because a
    ; fast hand has already moved on.
    movsx   eax, r9w
    mov     grabX, eax
    sar     r9d, 16
    mov     grabY, r9d

    ; "Capture" keeps the mouse messages coming even when a fast hand leaves
    ; the thing behind. Without it, letting go outside of it would be missed.
    WINCALL SetCapture, rcx
    add     rsp, 28h
    ret
takeHold ENDP


; ----------------------------------------------------------------------------
; followMouse - bring what the player holds to the mouse pointer
;
; Inputs:  rcx = address of its ACTOR
;          edx = how far it can go at most, more than 0
;          r8d = how many pixels of its picture may be above the screen
; Output:  its x and y
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, mouseX, mouseY
; ----------------------------------------------------------------------------
followMouse PROC FRAME
    push    rbx
    .pushreg rbx
    push    rsi
    .pushreg rsi
    push    rdi
    .pushreg rdi
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    mov     rsi, rcx                    ; rsi = the thing
    mov     ebx, edx                    ; ebx = how far
    mov     edi, r8d                    ; edi = how much of it can stick out

    WINCALL GetCursorPos, ADDR mouseX
    mov     ecx, [rsi].ACTOR.x
    mov     edx, mouseX
    sub     edx, grabX
    mov     r8d, ebx
    call    moveToward
    mov     [rsi].ACTOR.x, eax
    WINCALL keepOnScreen, rsi

    mov     edx, mouseY
    sub     edx, grabY
    mov     eax, screenInfo.workTop
    sub     eax, edi
    cmp     edx, eax
    cmovl   edx, eax                    ; not above the top of the screen
    WINCALL floorUnder, rsi
    sar     eax, PIXEL_SHIFT
    cmp     edx, eax
    cmovg   edx, eax                    ; not through the floor, or under water
    mov     ecx, [rsi].ACTOR.y
    sar     ecx, PIXEL_SHIFT
    mov     r8d, ebx
    call    moveToward
    shl     eax, PIXEL_SHIFT
    mov     [rsi].ACTOR.y, eax
    add     rsp, 20h
    pop     rdi
    pop     rsi
    pop     rbx
    ret
followMouse ENDP


; ----------------------------------------------------------------------------
; dropBox - let the box fall or rest, now that nobody holds it
;
; Inputs:  edx = how many steps to take
;          r8d = 1 if the list of windows was made just now, otherwise 0
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, box
; ----------------------------------------------------------------------------
dropBox PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog

    ; Landing sets the speed to 0, so look at it before. A box that was put down
    ; gently has none, and that is why it lands in silence.
    mov     ebx, box.speed
    lea     rcx, box
    call    updateActor
    cmp     ebx, THUMP_SPEED
    jl      quiet
    cmp     box.resting, 0
    je      quiet                       ; still in the air
    mov     ecx, SOUND_BOX
    mov     eax, floorY
    cmp     box.y, eax
    jge     thump
    cmp     box.standingOn, 0
    jne     thump
    mov     ecx, SOUND_SPLASH           ; on nothing, above the floor: that is water
thump:
    call    playSound
quiet:
    add     rsp, 20h
    pop     rbx
    ret
dropBox ENDP


; ----------------------------------------------------------------------------
; moveToward - go from one number toward another, but only so far
;
; Inputs:  ecx = where we are, edx = where we want to be
;          r8d = how far we can go, more than 0
; Output:  eax = where we end up
; Changes: r8, flags
; ----------------------------------------------------------------------------
moveToward PROC
    mov     eax, edx
    sub     eax, ecx                    ; eax = the whole way
    cmp     eax, r8d
    cmovg   eax, r8d
    neg     r8d
    cmp     eax, r8d
    cmovl   eax, r8d
    add     eax, ecx
    ret
moveToward ENDP


; ----------------------------------------------------------------------------
; boxProc - Windows calls this for every message sent to the box
;
; It hears about the mouse only while the mouse is on the box, or while the
; player is dragging it.
;
; Inputs:  rcx = window handle, edx = message, r8 = wParam, r9 = lParam
; Output:  rax = the answer, usually 0 for a message we handled
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, box, boredLeft
; ----------------------------------------------------------------------------
boxProc PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    ; YOUR TURN
    ; Send the box away with a right click.
    ;   1. Compare edx with WM_RBUTTONUP, like the lines below do, and jump to
    ;      a new label.
    ;   2. There, call foldBox. Then answer 0, the way "grabbed" does.
    ; Now right-click the box during a round. It goes, but the raccoon still
    ; needs one. Count to five and watch the sky.

    cmp     edx, WM_LBUTTONDOWN
    je      grabbed
    cmp     edx, WM_LBUTTONUP
    je      letGo
    cmp     edx, WM_CAPTURECHANGED
    je      dropped
    cmp     edx, WM_MOUSEACTIVATE
    je      stayBehind
    cmp     edx, WM_DESTROY
    je      destroyed
    WINCALL DefWindowProcA
    add     rsp, 28h
    ret

grabbed:
    cmp     box.here, 0
    je      answered                    ; that is only dust
    mov     boxHeld, 1
    mov     boredLeft, 0                ; when someone offers it, any box is new
    call    takeHold
    jmp     answered

letGo:
    ; This makes Windows send WM_CAPTURECHANGED, which does the real work. It
    ; also comes when something else interrupts the drag, so the box can never
    ; stay stuck to the pointer.
    WINCALL ReleaseCapture
    jmp     answered

dropped:
    cmp     boxHeld, 0
    je      answered
    mov     boxHeld, 0
    mov     box.resting, 0              ; and down it goes
    jmp     answered

stayBehind:
    mov     eax, MA_NOACTIVATE          ; behind the water. See petProc
    add     rsp, 28h
    ret

destroyed:
    WINCALL PostQuitMessage, 0
answered:
    xor     eax, eax
    add     rsp, 28h
    ret
boxProc ENDP

END
