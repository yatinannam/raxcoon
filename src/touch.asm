; ============================================================================
; touch.asm - what the raccoon makes of your mouse
;
; Click it, and it thinks of a doughnut. Click the thought, and there is a round.
; Stroke it, and it is pleased. Right-click it for the menu.
;
; The thought borrows the snack's window, because there is never a snack and a
; thought of one at the same time.
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN gameState:DWORD                  ; in game.asm
EXTERN overHead:PROC
EXTERN snack:ACTOR
EXTERN pet:ACTOR                        ; in physics.asm
EXTERN spriteDream:BYTE                 ; in sprites.asm
EXTERN spriteSnack:BYTE
EXTERN showMenu:PROC                    ; in tray.asm
EXTERN showActor:PROC                   ; in window.asm

DREAM_STEPS     EQU 10 * 60             ; how long it thinks of a doughnut
STROKE_PATIENCE EQU 90                  ; steps from one stroke to the next
STROKE_JUMP     EQU 48                  ; pixels. No hand strokes in steps this big

.data?

PUBLIC dreamLeft, greeted, stroked

dreamLeft       DWORD ?                 ; steps until the thought is gone
greeted         DWORD ?                 ; 1 once it has had its first thought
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
    cmp     gameState, PLAYING
    je      done                        ; it has no time for you now
    cmp     edx, WM_LBUTTONUP
    je      clicked
    cmp     edx, WM_MOUSEMOVE
    jne     done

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

clicked:
    call    startDream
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
