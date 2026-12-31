; ============================================================================
; tray.asm - the icon near the clock, and its menu
;
; Quit in this menu is the way out of the program. So the rule here is: no icon,
; no raccoon. If the icon cannot be shown, the program ends.
; ============================================================================

INCLUDE win64.inc

EXTERN startRound:PROC                  ; in game.asm
EXTERN nightTitle:PROC                  ; in nights.asm
EXTERN soundOff:DWORD                   ; in sound.asm
EXTERN switchSound:PROC
EXTERN openWindow:PROC                  ; in window.asm

WM_TRAYICON     EQU WM_APP + 1          ; our own message: the icon was used
MENU_QUIT       EQU 1                   ; our own numbers for the menu's lines
MENU_PLAY       EQU 2
MENU_SOUND      EQU 3
OUR_ICON        EQU 1                   ; its number in raxcoon.rc

.const

trayName        DB "RaxcoonTray", 0     ; the class name of the hidden window
taskbarMessage  DB "TaskbarCreated", 0  ; Windows defines this exact text
soundText       DB "Sound", 0
quitText        DB "Quit", 0
iconTip         DB "Raxcoon", 0         ; exactly 8 bytes, counting the zero

.data?

PUBLIC trayIcon                         ; the watchdog in main.asm needs hWnd

ALIGN 8
trayIcon        NOTIFYICONDATA <>
trayMenu        QWORD ?
taskbarCreated  DWORD ?                 ; the number Windows gave that message
mouseX          DWORD ?                 ; these two must stay together, because
mouseY          DWORD ?                 ; GetCursorPos fills in both at once

.code

; ----------------------------------------------------------------------------
; createTray - build the menu and put our icon near the clock
;
; The icon needs a window to send its clicks to, and a menu only closes
; properly if its window has focus. The pet must never take focus, so this is
; a second window that is never shown.
;
; Inputs:  none
; Output:  eax = 0 if anything failed
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, and the data above
; ----------------------------------------------------------------------------
createTray PROC FRAME
    sub     rsp, 38h                    ; LoadImageA takes 6 arguments
    .allocstack 38h
    .endprolog

    ; If the taskbar crashes and restarts, it forgets every icon and then sends
    ; this message to everybody. We must know its number before our window opens.
    WINCALL RegisterWindowMessageA, ADDR taskbarMessage
    mov     taskbarCreated, eax
    test    eax, eax
    jz      done

    WINCALL CreatePopupMenu
    mov     trayMenu, rax
    test    rax, rax
    jz      done
    call    nightTitle
    WINCALL AppendMenuA, trayMenu, MF_STRING, MENU_PLAY, rax
    test    eax, eax
    jz      done
    WINCALL AppendMenuA, trayMenu, MF_STRING or MF_CHECKED, MENU_SOUND, ADDR soundText
    test    eax, eax
    jz      done
    WINCALL AppendMenuA, trayMenu, MF_STRING, MENU_QUIT, ADDR quitText
    test    eax, eax
    jz      done

    ; YOUR TURN
    ; Teach the raccoon to nap. Add a "Nap" line to the menu that hides it, and
    ; a "Wake up" line that brings it back.
    ;   1. Here: two more AppendMenuA calls, with two new numbers and strings.
    ;   2. In showMenu, below: compare ebx with your numbers, and use
    ;          WINCALL ShowWindow, pet.window, SW_HIDE
    ;      to hide it. SW_SHOWNOACTIVATE instead of SW_HIDE brings it back.
    ;   3. pet lives in physics.asm. To use it here, add INCLUDE pet.inc and
    ;      EXTERN pet:ACTOR at the top.

    WINCALL openWindow, ADDR trayName, ADDR trayProc, WS_EX_TOOLWINDOW
    test    rax, rax
    jz      done

    mov     trayIcon.hWnd, rax
    mov     trayIcon.cbSize, SIZEOF NOTIFYICONDATA
    mov     trayIcon.uID, 1
    mov     trayIcon.uFlags, NIF_MESSAGE or NIF_ICON or NIF_TIP
    mov     trayIcon.uCallbackMessage, WM_TRAYICON

    ; Our face is in the .exe in several sizes. Ask for exactly the one that fits
    ; here. Otherwise Windows takes the large one and squeezes it, and at 16
    ; pixels a squeezed raccoon is a smudge.
    WINCALL GetSystemMetrics, SM_CXSMICON
    mov     r9d, eax
    WINCALL LoadImageA, ADDR __ImageBase, OUR_ICON, IMAGE_ICON, r9, r9, 0
    mov     trayIcon.hIcon, rax
    test    rax, rax
    jz      done

    ; The tip is 8 bytes long, so the whole text fits in one register.
    mov     rax, qword ptr iconTip
    mov     qword ptr trayIcon.szTip, rax

    WINCALL Shell_NotifyIconA, NIM_ADD, ADDR trayIcon

done:
    add     rsp, 38h
    ret
createTray ENDP


; ----------------------------------------------------------------------------
; removeTray - take our icon away
;
; Without this the icon stays behind until the mouse passes over it.
; Safe to call even if the icon was never added.
;
; Inputs:  none
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
removeTray PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    WINCALL Shell_NotifyIconA, NIM_DELETE, ADDR trayIcon
    add     rsp, 28h
    ret
removeTray ENDP


; ----------------------------------------------------------------------------
; showMenu - open the menu at the mouse, wait for a choice, and act on it
;
; Inputs:  rcx = the window that gets the keyboard afterwards, or 0 for none
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags, mouseX, mouseY
; ----------------------------------------------------------------------------
showMenu PROC FRAME
    ; rbx is one of the registers a procedure must hand back unchanged. That
    ; also means the functions we call will not disturb it, so it is a good
    ; place to keep something across a call. Save it first, restore it last.
    ; rsi is another.
    push    rbx
    .pushreg rbx
    push    rsi
    .pushreg rsi
    ; TrackPopupMenu takes 7 arguments: 20h + 3 * 8 = 38h. The call to us and the
    ; two pushes moved rsp by 24, and 24 + 38h is a multiple of 16. Good.
    sub     rsp, 38h
    .allocstack 38h
    .endprolog
    mov     rsi, rcx                    ; rsi = who gets the keyboard afterwards

    ; The first line says which night comes next.
    call    nightTitle
    WINCALL ModifyMenuA, trayMenu, MENU_PLAY, MF_STRING, MENU_PLAY, rax

    WINCALL GetCursorPos, ADDR mouseX

    ; Without focus, the menu would stay open when the user clicks elsewhere.
    WINCALL SetForegroundWindow, trayIcon.hWnd

    ; This waits until the user picks something, and returns its number, or 0
    ; if they changed their mind.
    mov     r10d, mouseX
    mov     r11d, mouseY
    mov     rax, trayIcon.hWnd
    WINCALL TrackPopupMenu, trayMenu, TPM_RIGHTBUTTON or TPM_NONOTIFY or TPM_RETURNCMD, r10, r11, 0, rax, 0
    mov     ebx, eax

    ; Microsoft's documentation asks for this. An empty message to ourselves
    ; stops the menu from closing at once the next time it opens.
    WINCALL PostMessageA, trayIcon.hWnd, WM_NULL, 0, 0

    ; Give the focus back. Not if it has gone somewhere else already, because then
    ; the user closed the menu by clicking there.
    test    rsi, rsi
    jz      notOurs
    WINCALL GetForegroundWindow
    cmp     rax, trayIcon.hWnd
    jne     notOurs
    WINCALL SetForegroundWindow, rsi
notOurs:

    cmp     ebx, MENU_PLAY
    je      play
    cmp     ebx, MENU_SOUND
    je      sound
    cmp     ebx, MENU_QUIT
    jne     done
    WINCALL PostQuitMessage, 0
    jmp     done
sound:
    call    switchSound
    mov     eax, MF_CHECKED             ; a check mark means that it is on
    mov     ecx, MF_UNCHECKED
    cmp     soundOff, 0
    cmovne  eax, ecx
    WINCALL CheckMenuItem, trayMenu, MENU_SOUND, rax
    jmp     done
play:
    call    startRound

done:
    add     rsp, 38h
    pop     rsi
    pop     rbx
    ret
showMenu ENDP


; ----------------------------------------------------------------------------
; trayProc - Windows calls this for every message sent to the hidden window
;
; Inputs:  rcx = window handle, edx = message, r8 = wParam, r9 = lParam
; Output:  rax = the answer, usually 0 for a message we handled
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
trayProc PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    cmp     edx, WM_TRAYICON
    je      iconUsed
    cmp     edx, taskbarCreated
    je      taskbarRestarted
    cmp     edx, WM_DESTROY
    je      quit

    WINCALL DefWindowProcA
    add     rsp, 28h
    ret

iconUsed:
    ; r9d says what the mouse did. Either button opens the menu, on release.
    cmp     r9d, WM_RBUTTONUP
    je      openMenu
    cmp     r9d, WM_LBUTTONUP
    jne     handled
openMenu:
    ; The click on the icon gave the keyboard to the taskbar. It has no use for
    ; it, and would only show the tooltip of Start. So give it to nobody.
    xor     ecx, ecx
    call    showMenu
    jmp     handled

taskbarRestarted:
    WINCALL Shell_NotifyIconA, NIM_ADD, ADDR trayIcon
    test    eax, eax
    jnz     handled
    ; No icon means no way to quit, so quit now. This falls through on purpose.

quit:
    WINCALL PostQuitMessage, 0

handled:
    xor     eax, eax
    add     rsp, 28h
    ret
trayProc ENDP

END
