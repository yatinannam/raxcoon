; ============================================================================
; world.asm - finds the windows a raccoon can stand on
;
; It asks Windows where the open windows are, and nothing else about them. It
; never reads their titles or contents, and never moves them.
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN box:ACTOR                        ; in box.asm
EXTERN bin:ACTOR                        ; in game.asm
EXTERN snack:ACTOR
EXTERN pet:ACTOR                        ; in physics.asm
EXTERN screenInfo:MONITORINFO
EXTERN portalPair:ACTOR                 ; in portals.asm
EXTERN stash:ACTOR                      ; in stash.asm

MAX_SURFACES    EQU 64                  ; front windows come first, so any left
                                        ; out are far at the back
MIN_HEIGHT      EQU 32                  ; ignore anything flatter than this

.data?

PUBLIC surfaces, surfaceCount, windowsOpen

ALIGN 8
surfaces        SURFACE MAX_SURFACES DUP (<>)   ; from front to back
surfaceCount    DWORD ?                 ; how many of those are in use
windowsOpen     DWORD ?                 ; how many of those are real windows
details         WINDOWINFO <>
cloaked         DWORD ?

.code

; ----------------------------------------------------------------------------
; scanWindows - make a fresh list of all visible windows, from front to back
;
; Inputs:  none
; Output:  surfaces, surfaceCount, windowsOpen
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
scanWindows PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     surfaceCount, 0
    mov     windowsOpen, 0
    ; Windows calls noteWindow once for every window, and returns when done.
    WINCALL EnumWindows, ADDR noteWindow, 0
    add     rsp, 28h
    ret
scanWindows ENDP


; ----------------------------------------------------------------------------
; noteWindow - Windows calls this for each window. Add it to the list
;
; Inputs:  rcx = window handle
; Output:  eax = 1 to go on, 0 to stop because the list is full
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, surfaces, both counts
; ----------------------------------------------------------------------------
noteWindow PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    ; Writing past the end of the list would destroy whatever comes after it.
    mov     eax, surfaceCount
    cmp     eax, MAX_SURFACES
    jae     full

    imul    eax, SIZEOF SURFACE
    lea     rdx, surfaces
    add     rdx, rax                    ; the first free place
    call    lookAt
    test    rax, rax
    jz      next                        ; nothing to see, so reuse the place
    inc     surfaceCount
    mov     ecx, [rax].SURFACE.counts
    add     windowsOpen, ecx
next:
    mov     eax, 1
    add     rsp, 28h
    ret
full:
    xor     eax, eax
    add     rsp, 28h
    ret
noteWindow ENDP


; ----------------------------------------------------------------------------
; lookAt - find out where one window is, and whether to stand on it
;
; Inputs:  rcx = window handle
;          rdx = address of a SURFACE to fill in
; Output:  rax = that address, or 0 if there is nothing to see
; Changes: rcx, rdx, r8 to r11, xmm0 to xmm5, flags, details, cloaked
; ----------------------------------------------------------------------------
lookAt PROC FRAME
    push    rbx
    .pushreg rbx
    push    rsi
    .pushreg rsi
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     rbx, rcx                    ; rbx = the window
    mov     rsi, rdx                    ; rsi = where to write

    cmp     rcx, pet.window             ; a raccoon cannot stand on itself
    je      nothing
    cmp     rcx, snack.window
    je      nothing
    cmp     rcx, bin.window
    je      nothing
    cmp     rcx, stash.window
    je      nothing
    cmp     rcx, portalPair.window
    je      nothing
    cmp     rcx, portalPair[SIZEOF ACTOR].window
    je      nothing
    cmp     rcx, box.window
    je      ourBox

    mov     details.cbSize, SIZEOF WINDOWINFO
    WINCALL GetWindowInfo, rbx, ADDR details
    test    eax, eax
    jz      nothing                     ; it has just been closed

    mov     eax, details.dwStyle
    and     eax, WS_VISIBLE or WS_MINIMIZE
    cmp     eax, WS_VISIBLE
    jne     nothing                     ; hidden, or minimised
    ; Clicks pass through some windows, such as game overlays. They cover the
    ; screen but show little or nothing, so act as if they were not there.
    test    details.dwExStyle, WS_EX_TRANSPARENT
    jnz     nothing

    ; Windows also has "cloaked" windows. They claim to be visible, but are not
    ; drawn. Those on other virtual desktops are like this.
    mov     cloaked, 0
    WINCALL DwmGetWindowAttribute, rbx, DWMWA_CLOAKED, ADDR cloaked, 4
    cmp     cloaked, 0
    jne     nothing

    ; The usual way to ask for a position includes an invisible border around
    ; the window. The raccoon would float above it. This is the visible part.
    WINCALL DwmGetWindowAttribute, rbx, DWMWA_EXTENDED_FRAME_BOUNDS, ADDR [rsi].SURFACE.left, 16
    test    eax, eax
    js      nothing                     ; negative means it failed

    mov     [rsi].SURFACE.counts, 0
    mov     [rsi].SURFACE.standable, 0

    ; Menus, tooltips, the taskbar and the desktop itself are "tool windows".
    ; They can hide an edge, but they are nothing to stand on.
    test    details.dwExStyle, WS_EX_TOOLWINDOW
    jnz     seen
    mov     eax, [rsi].SURFACE.right
    sub     eax, [rsi].SURFACE.left
    cmp     eax, PET_SIZE
    jl      seen
    mov     eax, [rsi].SURFACE.bottom
    sub     eax, [rsi].SURFACE.top
    cmp     eax, MIN_HEIGHT
    jl      seen
    mov     [rsi].SURFACE.counts, 1
    jmp     yourWindow

ourBox:
    ; We know where our own box is, without asking.
    cmp     box.here, 0
    je      nothing
    mov     [rsi].SURFACE.counts, 0     ; it is not one of your windows
    mov     [rsi].SURFACE.standable, 0
    mov     eax, box.x
    mov     [rsi].SURFACE.left, eax
    add     eax, PET_SIZE
    mov     [rsi].SURFACE.right, eax
    mov     eax, box.y
    sar     eax, PIXEL_SHIFT
    add     eax, BOX_TOP
    mov     [rsi].SURFACE.top, eax
    add     eax, PET_SIZE - BOX_TOP
    mov     [rsi].SURFACE.bottom, eax
    mov     ecx, PET_SIZE               ; nobody crawls on a box
    jmp     checkRoom

yourWindow:
    mov     ecx, CRAWL_SIZE             ; on a window, crawling is good enough
checkRoom:
    ; Maximised windows end here. On top of one, the raccoon would be above
    ; the top of the screen.
    mov     eax, [rsi].SURFACE.top
    sub     eax, screenInfo.workTop
    cmp     eax, ecx
    jl      seen
    mov     [rsi].SURFACE.standable, 1
seen:
    mov     [rsi].SURFACE.window, rbx
    mov     rax, rsi
    jmp     done
nothing:
    xor     eax, eax
done:
    add     rsp, 28h
    pop     rsi
    pop     rbx
    ret
lookAt ENDP


; ----------------------------------------------------------------------------
; findEntry - look up a window in the list
;
; Inputs:  rcx = window handle
; Output:  rax = address of its SURFACE, or 0 if it is not in the list
; Changes: rdx, flags
; ----------------------------------------------------------------------------
findEntry PROC
    lea     rax, surfaces
    mov     edx, surfaceCount
nextEntry:
    dec     edx
    js      missing                     ; below zero: that was the last one
    cmp     [rax].SURFACE.window, rcx
    je      found
    add     rax, SIZEOF SURFACE
    jmp     nextEntry
missing:
    xor     eax, eax
found:
    ret
findEntry ENDP


; ----------------------------------------------------------------------------
; isCovered - is this point of a window hidden by a window in front of it?
;
; The list goes from front to back, so everything in front of a window comes
; before it.
;
; Inputs:  ecx = x, edx = y
;          r8  = address of the window's SURFACE in the list
;          r9  = handle of a window to ignore: whoever is asking
; Output:  eax = 1 if hidden, otherwise 0
; Changes: r10, flags. Nothing else, and findSurface counts on that
; ----------------------------------------------------------------------------
isCovered PROC
    lea     r10, surfaces
nextInFront:
    cmp     r10, r8
    jae     visible
    cmp     [r10].SURFACE.window, r9
    je      notThisOne
    cmp     ecx, [r10].SURFACE.left
    jl      notThisOne
    cmp     ecx, [r10].SURFACE.right
    jge     notThisOne
    cmp     edx, [r10].SURFACE.top
    jl      notThisOne
    cmp     edx, [r10].SURFACE.bottom
    jl      covered
notThisOne:
    add     r10, SIZEOF SURFACE
    jmp     nextInFront
covered:
    mov     eax, 1
    ret
visible:
    xor     eax, eax
    ret
isCovered ENDP


; ----------------------------------------------------------------------------
; findSurface - find the first edge that a pair of falling feet would meet
;
; Inputs:  ecx = x of the feet
;          edx = y of the feet before this step
;          r8d = y of the feet after it
;          r9  = handle of a window to ignore: whoever is falling
; Output:  rax = address of its SURFACE, or 0 if there is nothing to land on
; Changes: rdx, r8, r10, r11, flags
; ----------------------------------------------------------------------------
findSurface PROC FRAME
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

    mov     r12d, edx                   ; r12d = highest y that counts
    mov     r11d, r8d                   ; r11d = lowest y that counts
    lea     rbx, surfaces               ; rbx = the one we are looking at
    mov     edi, surfaceCount           ; edi = how many are left
    xor     esi, esi                    ; rsi = the best so far

nextSurface:
    dec     edi
    js      done
    cmp     [rbx].SURFACE.standable, 0
    je      skip
    cmp     [rbx].SURFACE.window, r9
    je      skip
    cmp     ecx, [rbx].SURFACE.left
    jl      skip
    cmp     ecx, [rbx].SURFACE.right
    jge     skip
    mov     edx, [rbx].SURFACE.top
    cmp     edx, r12d
    jl      skip                        ; already above the feet
    cmp     edx, r11d
    jg      skip                        ; not reached yet
    mov     r8, rbx
    call    isCovered
    test    eax, eax
    jnz     skip

    ; Falling feet meet the highest edge first. So from now on, only accept
    ; edges higher than this one.
    mov     rsi, rbx
    lea     r11d, [rdx - 1]
skip:
    add     rbx, SIZEOF SURFACE
    jmp     nextSurface

done:
    mov     rax, rsi
    add     rsp, 28h
    pop     r12
    pop     rdi
    pop     rsi
    pop     rbx
    ret
findSurface ENDP

END
