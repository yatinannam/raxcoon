; ============================================================================
; touch.asm - what the raccoon makes of your mouse
;
; Click it, and it thinks of a doughnut. Click the thought, and there is a round.
; Stroke it, and it is pleased. Right-click it for the menu. Press and move, and
; it hangs from your hand until you let go. See stroll.asm for what it does then.
;
; The thought borrows the snack's window, because there is never a snack and a
; thought of one at the same time.
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN followMouse:PROC                 ; in box.asm
EXTERN grabX:DWORD
EXTERN grabY:DWORD
EXTERN takeHold:PROC
EXTERN gameState:DWORD                  ; in game.asm
EXTERN homeward:DWORD
EXTERN overHead:PROC
EXTERN snack:ACTOR
EXTERN pet:ACTOR                        ; in physics.asm
EXTERN spriteDream:BYTE                 ; in sprites.asm
EXTERN spriteSnack:BYTE
EXTERN showStash:PROC                   ; in stash.asm
EXTERN endStroll:PROC                   ; in stroll.asm
EXTERN putDown:PROC
EXTERN showMenu:PROC                    ; in tray.asm
EXTERN showActor:PROC                   ; in window.asm

DREAM_STEPS     EQU 10 * 60             ; how long it thinks of a doughnut
STROKE_PATIENCE EQU 90                  ; steps from one stroke to the next
STROKE_JUMP     EQU 48                  ; pixels. No hand strokes in steps this big
SHAKY_HAND      EQU 4                   ; pixels a mouse moves during a mere click

.data?

PUBLIC dreamLeft, greeted, petHeld, stroked

dreamLeft       DWORD ?                 ; steps until the thought is gone
greeted         DWORD ?                 ; 1 once it has had its first thought
petHeld         DWORD ?                 ; 0, PRESSED or CARRIED
stroked         DWORD ?                 ; pixels of stroking so far
strokeLeft      DWORD ?                 ; steps until it forgets about them
lastX           DWORD ?                 ; where the mouse was on the raccoon
lastY           DWORD ?

.code

; ----------------------------------------------------------------------------
; touchPet - the mouse did something on the raccoon
;
; Inputs:  rcx = window handle, edx = message, r8 = wParam, r9 = lParam
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and the data above
; ----------------------------------------------------------------------------
touchPet PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    cmp     edx, WM_RBUTTONUP
    je      menu
    cmp     edx, WM_CAPTURECHANGED
    je      outOfHand
    cmp     gameState, PLAYING
    je      done                        ; it has no time for you now
    cmp     edx, WM_LBUTTONDOWN
    je      buttonDown
    cmp     edx, WM_LBUTTONUP
    je      released
    cmp     edx, WM_MOUSEMOVE
    jne     done
    cmp     petHeld, 0
    jne     moved

    ; lParam says where on the raccoon the mouse is: x in its lower 2 bytes, y in
    ; the next 2. How far is that from the last place?
    movsx   eax, r9w
    sar     r9d, 16
    mov     ecx, eax
    sub     ecx, lastX
    mov     edx, r9d
    sub     edx, lastY
    mov     lastX, eax
    mov     lastY, r9d
    mov     eax, ecx
    neg     eax
    cmovs   eax, ecx                    ; eax = how far to the side, never negative
    mov     ecx, edx
    neg     ecx
    cmovs   ecx, edx                    ; ecx = how far up or down
    add     eax, ecx

    ; Windows also sends this message when the picture under a sleeping mouse
    ; changes. That is not stroking.
    jz      done
    ; A mouse that left on one side and came back on the other did not touch any
    ; fur in between.
    cmp     eax, STROKE_JUMP
    jg      done
    add     stroked, eax                ; brain.asm takes it from here
    mov     strokeLeft, STROKE_PATIENCE
    jmp     done

buttonDown:
    ; A click, or the start of something bigger? That depends on what the mouse
    ; does next.
    mov     petHeld, PRESSED
    call    takeHold
    jmp     done

moved:
    cmp     petHeld, CARRIED
    je      done                        ; carryPet takes care of it
    ; Adding SHAKY_HAND first turns "between -4 and 4" into "between 0 and 8", and
    ; ja sees negative numbers as huge ones.
    movsx   eax, r9w
    sub     eax, grabX
    add     eax, SHAKY_HAND
    cmp     eax, SHAKY_HAND * 2
    ja      pickUp
    sar     r9d, 16
    sub     r9d, grabY
    add     r9d, SHAKY_HAND
    cmp     r9d, SHAKY_HAND * 2
    jbe     done
pickUp:
    mov     petHeld, CARRIED
    mov     pet.standingOn, 0
    mov     pet.resting, 0
    mov     pet.speed, 0
    call    endStroll
    cmp     homeward, 0
    je      done
    mov     homeward, 0                 ; no bed for now,
    call    showStash                   ; and it drops what it was carrying home
    jmp     done

released:
    cmp     petHeld, CARRIED
    je      release
    mov     petHeld, 0                  ; so there is nothing to put down
    call    startDream
release:
    ; This makes Windows send WM_CAPTURECHANGED. It also comes when something
    ; else interrupts us, so the raccoon can never stay stuck to the pointer.
    WINCALL ReleaseCapture
    jmp     done

outOfHand:
    cmp     petHeld, CARRIED
    mov     petHeld, 0                  ; leaves the flags alone
    jne     done
    call    putDown
    jmp     done

menu:
    ; Somebody may be typing right now. Their window gets the keyboard back.
    WINCALL GetForegroundWindow
    mov     rcx, rax
    call    showMenu
done:
    add     rsp, 28h
    ret
touchPet ENDP


; ----------------------------------------------------------------------------
; carryPet - bring the raccoon to the mouse pointer
;
; It is in the air all the time, but it does not fall.
;
; Inputs:  petHeld is CARRIED
; Output:  pet
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
carryPet PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    ; Its head may leave the screen, or its feet would never get onto a window
    ; close to the top.
    WINCALL followMouse, ADDR pet, ANY_DISTANCE, PET_SIZE - CRAWL_SIZE
    add     rsp, 28h
    ret
carryPet ENDP


; ----------------------------------------------------------------------------
; takeAway - take the raccoon out of the player's hand, because a round begins
;
; Inputs:  none
; Output:  petHeld
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
takeAway PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    call    endStroll
    cmp     petHeld, 0
    je      done
    ; ReleaseCapture calls touchPet before it returns, and that would put the
    ; raccoon down for a walk. So say first that nobody holds it.
    mov     petHeld, 0
    call    ReleaseCapture
done:
    add     rsp, 28h
    ret
takeAway ENDP


; ----------------------------------------------------------------------------
; updateTouch - let time pass for the thought, and for the stroking
;
; Call this after think, which says how low the head is.
;
; Inputs:  ecx = steps that passed
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and the data above
; ----------------------------------------------------------------------------
updateTouch PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    sub     strokeLeft, ecx
    jg      stillNice
    xor     eax, eax
    mov     strokeLeft, eax
    mov     stroked, eax
stillNice:

    ; Nobody reads instructions. So when it has landed for the first time, it
    ; shows what there is to click.
    cmp     greeted, 0
    jne     noGreeting
    cmp     pet.resting, 0
    je      done
    call    startDream
    jmp     done
noGreeting:

    cmp     dreamLeft, 0
    je      done
    sub     dreamLeft, ecx
    jg      dreaming
    call    endDream
    WINCALL ShowWindow, snack.window, SW_HIDE
    jmp     done
dreaming:
    call    showDream
done:
    add     rsp, 28h
    ret
updateTouch ENDP


; ----------------------------------------------------------------------------
; startDream - let it think of a doughnut, or go on thinking of it
;
; Inputs:  none
; Output:  dreamLeft, snack
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
startDream PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     greeted, 1
    mov     dreamLeft, DREAM_STEPS
    lea     rax, spriteDream
    mov     snack.sprite, rax
    call    showDream                   ; move it before showing it
    WINCALL ShowWindow, snack.window, SW_SHOWNOACTIVATE
    add     rsp, 28h
    ret
startDream ENDP


; ----------------------------------------------------------------------------
; showDream - keep the thought above its head, whatever the head does
;
; Inputs:  none
; Output:  snack
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
showDream PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     eax, pet.facingLeft         ; the small bubbles lead to the head
    mov     snack.facingLeft, eax
    call    overHead
    WINCALL showActor, ADDR snack
    add     rsp, 28h
    ret
showDream ENDP


; ----------------------------------------------------------------------------
; endDream - from now on, the snack is a real one again
;
; Inputs:  none
; Output:  dreamLeft, snack
; Changes: rax, flags
; ----------------------------------------------------------------------------
endDream PROC
    mov     greeted, 1                  ; a round tells you even more
    xor     eax, eax
    mov     dreamLeft, eax
    mov     snack.facingLeft, eax
    lea     rax, spriteSnack
    mov     snack.sprite, rax
    ret
endDream ENDP

END
