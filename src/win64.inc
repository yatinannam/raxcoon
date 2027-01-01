; ============================================================================
; win64.inc - constants and macros shared by every source file
; ============================================================================

; ---- Messages Windows sends us ---------------------------------------------
WM_NULL             EQU 0               ; means nothing, does nothing
WM_DESTROY          EQU 2               ; our window is gone
WM_MOUSEACTIVATE    EQU 21h             ; somebody clicks. Come to the front?
MA_NOACTIVATE       EQU 3               ; the answer: no, but tell me about the click
WM_QUIT             EQU 12h             ; time for the program to end
WM_SETTINGCHANGE    EQU 1Ah             ; a system setting changed
WM_DISPLAYCHANGE    EQU 7Eh             ; the screen changed size
WM_MOUSEMOVE        EQU 200h            ; the mouse is moving across our window
WM_LBUTTONDOWN      EQU 201h            ; left mouse button pressed
WM_LBUTTONUP        EQU 202h            ; left mouse button released
WM_RBUTTONUP        EQU 205h            ; right mouse button released
WM_CAPTURECHANGED   EQU 215h            ; the mouse is no longer ours
WM_APP              EQU 8000h           ; numbers from here up are ours to define

; ---- Creating a window -----------------------------------------------------
WS_POPUP            EQU 80000000h       ; a bare window: no title bar, no border
WS_EX_TOPMOST       EQU 8               ; stay above ordinary windows
WS_EX_TOOLWINDOW    EQU 80h             ; no taskbar button, not in Alt+Tab
WS_EX_LAYERED       EQU 80000h          ; each pixel can be see-through
WS_EX_NOACTIVATE    EQU 8000000h        ; clicking it does not take focus
SW_HIDE             EQU 0
SW_SHOWNOACTIVATE   EQU 4               ; show it without taking focus
IDC_ARROW           EQU 32512           ; the normal mouse pointer

; ---- Looking at other windows ----------------------------------------------
WS_VISIBLE          EQU 10000000h
WS_MINIMIZE         EQU 20000000h
WS_EX_TRANSPARENT   EQU 20h             ; clicks go through all of it
DWMWA_EXTENDED_FRAME_BOUNDS EQU 9       ; where the visible part is
DWMWA_CLOAKED       EQU 14              ; not 0 if it is kept off the screen

; ---- Drawing ---------------------------------------------------------------
DIB_RGB_COLORS      EQU 0               ; pixels hold colours, not palette numbers
AC_SRC_OVER         EQU 0               ; lay our picture over what is behind it
AC_SRC_ALPHA        EQU 1               ; our pixels say how solid they are
ULW_ALPHA           EQU 2               ; use the two settings above

; ---- The icon near the clock, and its menu ---------------------------------
IMAGE_ICON          EQU 1               ; the kind of picture we want to load
SM_CXSMICON         EQU 49              ; ask how wide a small icon is
NIM_ADD             EQU 0               ; add our icon
NIM_DELETE          EQU 2               ; remove it
NIF_MESSAGE         EQU 1               ; these three say which fields we filled in
NIF_ICON            EQU 2
NIF_TIP             EQU 4
MF_STRING           EQU 0               ; a menu line made of text
MF_UNCHECKED        EQU 0               ; a menu line without a check mark
MF_CHECKED          EQU 8               ; and with one
TPM_RIGHTBUTTON     EQU 2               ; either mouse button can pick a line
TPM_NONOTIFY        EQU 80h             ; no messages about it, please
TPM_RETURNCMD       EQU 100h            ; just return what was picked

; ---- Sound -----------------------------------------------------------------
WAVE_MAPPER         EQU -1              ; whatever the player listens with now
WHDR_LOOP           EQU 4 or 8          ; the first and the last part of a loop
WHDR_INQUEUE        EQU 10h             ; Windows is playing it, or about to

; ---- Waiting ---------------------------------------------------------------
SMTO_NORMAL         EQU 0               ; wait for the answer, up to the limit
PM_REMOVE           EQU 1               ; take the message out of the queue
INFINITE            EQU 0FFFFFFFFh      ; no time limit
QS_ALLINPUT         EQU 4FFh            ; wake up for any kind of message
MWMO_INPUTAVAILABLE EQU 4               ; even one that arrived before we waited
WAIT_FAILED         EQU -1
CREATE_WAITABLE_TIMER_HIGH_RESOLUTION EQU 2
TIMER_ALL_ACCESS    EQU 1F0003h

; ---- Screens ---------------------------------------------------------------
MONITOR_DEFAULTTOPRIMARY EQU 1          ; the main screen

; ---- Files -----------------------------------------------------------------
GENERIC_READ        EQU 80000000h
GENERIC_WRITE       EQU 40000000h
FILE_SHARE_READ     EQU 1               ; others may read it meanwhile
OPEN_EXISTING       EQU 3               ; only if it is there
OPEN_ALWAYS         EQU 4               ; and create it if it is not
FILE_ATTRIBUTE_NORMAL EQU 80h
INVALID_HANDLE_VALUE EQU -1             ; what we get if that failed. Not 0

; ---- Errors ----------------------------------------------------------------
ERROR_ALREADY_EXISTS EQU 183

; ---- Structures ------------------------------------------------------------
; A structure is a block of memory with a name for each part. Windows defines
; these layouts, so every size and gap must match exactly. An 8-byte field has
; to start at a multiple of 8, which is why MSG has an unused gap.

; Describes a kind of window, before any window of that kind exists.
WNDCLASSEX STRUCT
    cbSize          DWORD ?             ; size of this structure
    style           DWORD ?
    lpfnWndProc     QWORD ?             ; address of the procedure that answers messages
    cbClsExtra      DWORD ?
    cbWndExtra      DWORD ?
    hInstance       QWORD ?             ; which program owns it
    hIcon           QWORD ?
    hCursor         QWORD ?
    hbrBackground   QWORD ?
    lpszMenuName    QWORD ?
    lpszClassName   QWORD ?             ; address of its name
    hIconSm         QWORD ?
WNDCLASSEX ENDS

; Describes a picture held in memory.
BITMAPINFOHEADER STRUCT
    biSize          DWORD ?             ; size of this structure
    biWidth         DWORD ?
    biHeight        DWORD ?             ; negative means the top row comes first
    biPlanes        WORD ?              ; always 1
    biBitCount      WORD ?              ; bits per pixel
    biCompression   DWORD ?
    biSizeImage     DWORD ?
    biXPelsPerMeter DWORD ?
    biYPelsPerMeter DWORD ?
    biClrUsed       DWORD ?
    biClrImportant  DWORD ?
BITMAPINFOHEADER ENDS

; Describes our icon near the clock.
NOTIFYICONDATA STRUCT
    cbSize          DWORD ?             ; size of this structure
                    DWORD ?             ; gap
    hWnd            QWORD ?             ; the window that hears about clicks
    uID             DWORD ?             ; our number for this icon
    uFlags          DWORD ?             ; which fields are filled in
    uCallbackMessage DWORD ?            ; the message sent when it is used
                    DWORD ?             ; gap
    hIcon           QWORD ?
    szTip           BYTE 128 DUP (?)    ; the text shown when pointing at it
    dwState         DWORD ?             ; nothing from here down is used
    dwStateMask     DWORD ?
    szInfo          BYTE 256 DUP (?)
    uVersion        DWORD ?
    szInfoTitle     BYTE 64 DUP (?)
    dwInfoFlags     DWORD ?
    guidItem        BYTE 16 DUP (?)
    hBalloonIcon    QWORD ?
NOTIFYICONDATA ENDS

; Describes a screen. Each group of four is left, top, right, bottom.
MONITORINFO STRUCT
    cbSize          DWORD ?             ; size of this structure
    screenLeft      DWORD ?             ; the whole screen
    screenTop       DWORD ?
    screenRight     DWORD ?
    screenBottom    DWORD ?
    workLeft        DWORD ?             ; the part the taskbar leaves free
    workTop         DWORD ?
    workRight       DWORD ?
    workBottom      DWORD ?
    dwFlags         DWORD ?
MONITORINFO ENDS

; Describes any window. We use only the first line and the two styles.
WINDOWINFO STRUCT
    cbSize          DWORD ?             ; size of this structure
    rcWindow        DWORD 4 DUP (?)
    rcClient        DWORD 4 DUP (?)
    dwStyle         DWORD ?
    dwExStyle       DWORD ?
    dwWindowStatus  DWORD ?
    cxWindowBorders DWORD ?
    cyWindowBorders DWORD ?
    atomWindowType  WORD ?
    wCreatorVersion WORD ?
WINDOWINFO ENDS

; Stop the build if a layout is wrong. Windows would not tell us.
.ERRNZ SIZEOF WNDCLASSEX - 80
.ERRNZ SIZEOF BITMAPINFOHEADER - 40
.ERRNZ SIZEOF NOTIFYICONDATA - 528
.ERRNZ SIZEOF MONITORINFO - 40
.ERRNZ SIZEOF WINDOWINFO - 60

; One message.
MSG STRUCT
    hwnd            QWORD ?             ; the window it is for
    message         DWORD ?             ; which message, such as WM_DESTROY
                    DWORD ?             ; gap
    wParam          QWORD ?             ; details, different for each message
    lParam          QWORD ?             ; more details
    time            DWORD ?
    pointX          DWORD ?             ; where the mouse was
    pointY          DWORD ?
    lPrivate        DWORD ?
MSG ENDS
.ERRNZ SIZEOF MSG - 48

; ---- Windows functions -----------------------------------------------------
; EXTERN tells the assembler "this exists, the linker will find it".
; The linker finds it in one of the .lib files named in build.ps1.
EXTERN AppendMenuA:PROC
EXTERN CheckMenuItem:PROC
EXTERN CreateCompatibleDC:PROC
EXTERN CreateDIBSection:PROC
EXTERN CreateMutexA:PROC
EXTERN CreatePopupMenu:PROC
EXTERN CreateThread:PROC
EXTERN CreateWaitableTimerExW:PROC
EXTERN CreateWindowExA:PROC
EXTERN DefWindowProcA:PROC
EXTERN DeleteDC:PROC
EXTERN DeleteObject:PROC
EXTERN DispatchMessageA:PROC
EXTERN DwmGetWindowAttribute:PROC
EXTERN EnumWindows:PROC
EXTERN ExitProcess:PROC
EXTERN FindResourceA:PROC
EXTERN GetCursorPos:PROC
EXTERN GetForegroundWindow:PROC
EXTERN GetLastError:PROC
EXTERN GetMonitorInfoA:PROC
EXTERN GetSystemMetrics:PROC
EXTERN GetWindowInfo:PROC
EXTERN LoadCursorA:PROC
EXTERN LoadImageA:PROC
EXTERN LoadResource:PROC
EXTERN LockResource:PROC
EXTERN ModifyMenuA:PROC
EXTERN MonitorFromWindow:PROC
EXTERN MsgWaitForMultipleObjectsEx:PROC
EXTERN PeekMessageA:PROC
; The linker makes this one up: the first byte of our program in memory. Windows
; calls that address the handle of the program.
EXTERN __ImageBase:BYTE
; Like EXTERN, but the self-test may bring its own.
EXTERNDEF CloseHandle:PROC
EXTERNDEF CreateFileW:PROC
EXTERNDEF ExpandEnvironmentStringsW:PROC
EXTERNDEF ReadFile:PROC
EXTERNDEF WriteFile:PROC
EXTERNDEF waveOutClose:PROC
EXTERNDEF waveOutOpen:PROC
EXTERNDEF waveOutPrepareHeader:PROC
EXTERNDEF waveOutReset:PROC
EXTERNDEF waveOutWrite:PROC
EXTERN PostMessageA:PROC
EXTERN PostQuitMessage:PROC
EXTERN QueryPerformanceCounter:PROC
EXTERN QueryPerformanceFrequency:PROC
EXTERN RegisterClassExA:PROC
EXTERN RegisterWindowMessageA:PROC
EXTERN ReleaseCapture:PROC
EXTERN SelectObject:PROC
EXTERN SendMessageTimeoutA:PROC
EXTERN SetCapture:PROC
EXTERN SetForegroundWindow:PROC
EXTERN SetWaitableTimer:PROC
EXTERN Shell_NotifyIconA:PROC
EXTERN ShowWindow:PROC
EXTERN Sleep:PROC
EXTERN TrackPopupMenu:PROC
EXTERN UpdateLayeredWindow:PROC


; ----------------------------------------------------------------------------
; WINCALL function, arg1, arg2, ...
;
; Calls a Windows function using the x64 calling convention, so the rules are
; written down once instead of being retyped at every call.
;
;   Arguments 1 to 4 go in rcx, rdx, r8, r9.
;   Arguments 5 and up go on the stack, starting at [rsp+20h].
;   Write "ADDR name" to pass the address of something, not its value.
;
; Example:
;   WINCALL PeekMessageA, ADDR nextMessage, 0, 0, 0, PM_REMOVE
;
; With no arguments listed, the registers are passed on exactly as they are.
;
; The macro never moves rsp. The procedure using it must reserve the space
; once, at its start: 32 bytes of shadow space, plus 8 for each argument past
; the fourth, plus whatever keeps rsp a multiple of 16.
;
; Three traps:
;   1. Arguments load left to right. If rcx holds something you want to pass
;      as argument 2, argument 1 has already overwritten it. Save it first.
;   2. Arguments 5 and up must be a register or a small number. x64 has no
;      instruction that copies memory straight to memory.
;   3. The function you call may destroy rax, rcx, rdx, r8 to r11 and
;      xmm0 to xmm5. Only the other registers survive.
;
; Output:  whatever the function returns, in rax
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
WINCALL MACRO function:REQ, args:VARARG
    LOCAL stackOk, argIndex

    argIndex = 0
    IFNB <args>
    FOR arg, <args>
        argIndex = argIndex + 1
        IF argIndex EQ 1
            LOADARG rcx, ecx, <arg>
        ELSEIF argIndex EQ 2
            LOADARG rdx, edx, <arg>
        ELSEIF argIndex EQ 3
            LOADARG r8, r8d, <arg>
        ELSEIF argIndex EQ 4
            LOADARG r9, r9d, <arg>
        ELSEIFIDN <arg>, <0>            ; "and" with 0 is 0, and 3 bytes shorter
            and     qword ptr [rsp + (argIndex - 1) * 8], 0
        ELSE
            mov     qword ptr [rsp + (argIndex - 1) * 8], arg
        ENDIF
    ENDM
    ENDIF

    ; A misaligned stack often crashes much later, deep inside Windows, where
    ; the cause is hard to see. Debug builds stop right here instead.
    IFDEF DEBUG
        test    rsp, 0Fh
        jz      stackOk
        int     3
      stackOk:
    ENDIF

    call    function
ENDM


; ----------------------------------------------------------------------------
; LOADARG register, lower, value
;
; Helper for WINCALL. Picks the right instruction for one argument:
;   ADDR name   lea, which computes an address without reading memory
;   0           xor, the shortest way to make a register zero
;   a number    mov to the lower half, which clears the upper half, too. It is
;               one or two bytes shorter, and there are more than a hundred
;   the rest    mov
; ----------------------------------------------------------------------------
LOADARG MACRO register:REQ, lower:REQ, value:REQ
    LOCAL addrAt, target, isNumber

    addrAt INSTR <value>, <ADDR >
    IF addrAt EQ 1
        target SUBSTR <value>, 6
        lea     register, target
    ELSEIFDIFI <value>, <register>      ; it may be there already
        IFIDN <value>, <0>
            xor     lower, lower        ; clears the upper half, too
        ELSE
            isNumber = 0
            IF (OPATTR(value)) EQ 24h   ; MASM's word for "nothing but a number"
                IF (value) GT 0         ; a negative one needs the upper half
                    isNumber = 1
                ENDIF
            ENDIF
            IF isNumber
                mov     lower, value
            ELSE
                mov     register, value
            ENDIF
        ENDIF
    ENDIF
ENDM
