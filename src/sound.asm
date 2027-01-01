; ============================================================================
; sound.asm - what the raccoon sounds like
;
; Eight sounds are recordings, stored in the .exe by raxcoon.rc. The other
; four, two footsteps, a flop and a splash, are made here with a little arithmetic
; when the program starts.
;
; Every sound has its own connection to the loudspeakers, opened once and kept.
; So sounds can overlap, and they start at once.
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN boxHeld:DWORD                    ; in box.asm
EXTERN gameState:DWORD                  ; in game.asm
EXTERN __ImageBase:BYTE                 ; our first byte, see brain.asm

AWAKE_STEPS     EQU 10 * 60             ; how long to keep headphones awake

; A sound is a long list of numbers, called samples. Each one says how far the
; loudspeaker is pushed out or pulled in. Ours have 22050 of them per second.
SAMPLE_RATE     EQU 22050
HOME_SAMPLES    EQU 4400                ; in each home-made sound: a fifth of a second
WAVE_HEADER     EQU 44                  ; bytes in front of the first sample
WAVE_SIZE       EQU WAVE_HEADER + HOME_SAMPLES * 2

; Where the samples of each home-made sound begin, counted from stepWave.
STEP1_AT        EQU WAVE_HEADER / 2
STEP2_AT        EQU STEP1_AT + WAVE_SIZE / 2
FLOP_AT         EQU STEP2_AT + WAVE_SIZE / 2
SPLASH_AT       EQU FLOP_AT + WAVE_SIZE / 2

; The table below says how fast things change per second. Times this, that is
; per sample, in 65536ths. The exact number would be 65536 / 22050 = 2.97.
PER_SECOND      EQU 3
; How far one swing per second gets in one sample: 2 * pi / 22050, with 32 bits
; behind the point.
ONE_SWING       EQU 1223861

; One line of the table below: something that swings, and falls silent.
SWING STRUCT
    begin           WORD ?              ; its first sample
    samples         WORD ?              ; how many it lasts. 0 ends the table
    pitch           WORD ?              ; swings per second, at first
    goal            WORD ?              ; the pitch it slides toward
    slide           WORD ?              ; how eagerly
    loud            WORD ?              ; 32767 would be as loud as possible
    fade            SWORD ?             ; how fast it falls silent. Negative swells
    hiss            WORD ?              ; how much noise to mix in
    bright          WORD ?              ; how sharp the noise is. 65535 is sharpest
SWING ENDS

; What Windows wants to know about something to play.
WAVEHDR STRUCT
    samples         QWORD ?             ; the address of the sound itself
    bytes           DWORD ?
    recorded        DWORD ?
    user            QWORD ?
    flags           DWORD ?             ; Windows notes here what it does with it
    loops           DWORD ?             ; how many times to play it, if it loops
    next            QWORD ?
    reserved        QWORD ?
WAVEHDR ENDS
.ERRNZ SIZEOF WAVEHDR - 48

; One sound, ready to play.
VOICE STRUCT
    device          QWORD ?             ; the connection, or 0
    head            WAVEHDR <>
VOICE ENDS

.const

waveType        DB "WAVE", 0            ; what raxcoon.rc calls the recordings

; The home-made sounds. A line with neither loud nor hiss does not start a new
; swing. It carries on with the one from the line above.
ALIGN 4
                ; Two paws. One is a little heavier.
swings          SWING <STEP1_AT, 1900, 230, 120, 40 * PER_SECOND, 3300, 70 * PER_SECOND, 4000, 14800>
                SWING <STEP2_AT, 1900, 190, 120, 40 * PER_SECOND, 3300, 70 * PER_SECOND, 4000, 14800>
                ; A belly meets a taskbar.
                SWING <FLOP_AT, 4200, 130, 58, 40 * PER_SECOND, 5000, 22 * PER_SECOND, 11000, 7400>
                ; And a small "oof": it swells while it goes up, stays, and goes
                ; down again. Then the same once more, softer and twice as high,
                ; because no voice in nature is one clean tone.
                SWING <FLOP_AT + 1500, 440, 880, 1250, 20 * PER_SECOND, 80, -110 * PER_SECOND, 0, 0>
                SWING <0, 770, 0, 1250, 20 * PER_SECOND, 0, 0, 0, 0>
                SWING <0, 1400, 0, 600, 12 * PER_SECOND, 0, 28 * PER_SECOND, 0, 0>
                SWING <FLOP_AT + 1500, 440, 1760, 2500, 20 * PER_SECOND, 28, -110 * PER_SECOND, 0, 0>
                SWING <0, 770, 0, 2500, 20 * PER_SECOND, 0, 0, 0, 0>
                SWING <0, 1400, 0, 1200, 12 * PER_SECOND, 0, 28 * PER_SECOND, 0, 0>
                ; A raccoon meets the water. Bubbles do the rest: each of them rings
                ; like a small bell, higher and higher while it comes up.
                SWING <SPLASH_AT, 4300, 150, 70, 40 * PER_SECOND, 4200, 26 * PER_SECOND, 9000, 20000>
                SWING <SPLASH_AT + 500, 2400, 380, 900, 14 * PER_SECOND, 3400, 38 * PER_SECOND, 0, 0>
                SWING <SPLASH_AT + 1700, 2200, 560, 1350, 18 * PER_SECOND, 2400, 42 * PER_SECOND, 0, 0>
                SWING <SPLASH_AT + 2700, 1690, 760, 1700, 18 * PER_SECOND, 1500, 50 * PER_SECOND, 0, 0>
                SWING <>

; Every home-made sound needs this in front, or Windows does not know what the
; numbers mean. It is the beginning of an ordinary .wav file.
ALIGN 4
waveHeader      DB "RIFF"
                DD WAVE_SIZE - 8        ; bytes from here on
                DB "WAVEfmt "
                DD 16                   ; bytes in this part
                DW 1                    ; plain numbers, not packed
                DW 1                    ; one loudspeaker
                DD SAMPLE_RATE
                DD SAMPLE_RATE * 2      ; bytes per second
                DW 2                    ; bytes per sample
                DW 16                   ; and bits
                DB "data"
                DD HOME_SAMPLES * 2
.ERRNZ ($ - waveHeader) - WAVE_HEADER

; Where each sound is, in the order of the numbers in pet.inc, counted from the
; start of the program. 0 means it is a recording.
waves           DD IMAGEREL silentWave  ; 0 is silence. See wakeUp
                DD IMAGEREL stepWave    ; SOUND_STEP1
                DD IMAGEREL otherStepWave
                DD 0                    ; SOUND_NAP
                DD 0                    ; SOUND_FALL
                DD 0                    ; SOUND_BOX
                DD IMAGEREL flopWave    ; SOUND_LAND
                DD 0                    ; SOUND_HOP
                DD 0                    ; SOUND_GRAB
                DD 0                    ; SOUND_YAY
                DD 0                    ; SOUND_AWW
                DD 0                    ; SOUND_PLAY
                DD IMAGEREL splashWave  ; SOUND_SPLASH
.ERRNZ ($ - waves) - SOUNDS * 4

.data?

PUBLIC awakeLeft, flopWave, otherStepWave, soundOff, splashWave, stepWave

ALIGN 8
; These must stay together, because the table above counts from the first.
stepWave        BYTE WAVE_SIZE DUP (?)
otherStepWave   BYTE WAVE_SIZE DUP (?)
flopWave        BYTE WAVE_SIZE DUP (?)
splashWave      BYTE WAVE_SIZE DUP (?)
silentWave      BYTE WAVE_SIZE DUP (?)
.ERRNZ WAVE_SIZE AND 3                  ; or ALIGN would be needed in between

ALIGN 8
voices          VOICE SOUNDS DUP (<>)   ; in the order of the numbers in pet.inc
awakeLeft       DWORD ?                 ; steps until the headphones may sleep
soundOff        DWORD ?                 ; 1 if the player wants it quiet

.code

; ----------------------------------------------------------------------------
; FADE register
;
; Helper for makeSounds. Takes away a small part of a number, as large as
; [r10].SWING.fade says. Doing that over and over is how real things fall
; silent: quickly at first, and then slower and slower. Changes rax.
; ----------------------------------------------------------------------------
FADE MACRO register:REQ
    mov     rax, register
    imul    rax, rbp
    sar     rax, 16
    sub     register, rax
ENDM

; ----------------------------------------------------------------------------
; makeSounds - work out the home-made sounds
;
; Picture a weight that goes round in a circle. Seen from the side, it swings
; up and down, and that is a pure tone. Its place is two numbers, across and
; up. For each sample, move across by a little bit of up, and then up by a
; little bit of across. That goes round, without any sines or square roots.
;
; Inputs:  none
; Output:  stepWave, otherStepWave, flopWave, splashWave
; Changes: rax, rcx, rdx, r8 to r11, flags
; ----------------------------------------------------------------------------
makeSounds PROC FRAME
    push    rbx
    .pushreg rbx
    push    rsi
    .pushreg rsi
    push    rdi
    .pushreg rdi
    push    rbp
    .pushreg rbp
    push    r12
    .pushreg r12
    .endprolog

    lea     rdi, stepWave
    mov     edx, 5                      ; the silence is a sound, too
nextHeader:
    lea     rsi, waveHeader
    mov     ecx, WAVE_HEADER / 4
    rep movsd                           ; copy ecx times 4 bytes from rsi to rdi
    add     rdi, HOME_SAMPLES * 2
    dec     edx
    jnz     nextHeader

    mov     r12d, 1                     ; r12d = the dice for the noise
    lea     r10, swings - SIZEOF SWING
nextSwing:
    add     r10, SIZEOF SWING           ; r10 = the line of the table
    movzx   ecx, [r10].SWING.samples    ; ecx = samples left to work out
    test    ecx, ecx
    jz      done

    movzx   eax, [r10].SWING.goal
    imul    rbx, rax, ONE_SWING         ; rbx = the speed it slides toward
    movzx   eax, [r10].SWING.loud
    movzx   esi, [r10].SWING.hiss
    mov     edi, eax
    or      edi, esi                    ; edi = the noise, once we are down there
    jz      nextSample                  ; silent? Then carry on with the last swing

    ; YOUR TURN
    ; Turn the raccoon into a bear. Heavy things make low sounds, so halve the
    ; pitch: "shr eax, 1", in two places. One is after the next line, and one is
    ; after the line that reads SWING.goal, above. For a squirrel, use "shl".
    ; You hear it when the raccoon walks and lands. The rest is recorded.

    movzx   r11d, [r10].SWING.pitch
    imul    r11, r11, ONE_SWING         ; r11 = its speed
    shl     rax, 16
    mov     r8, rax                     ; r8 = across, 16 bits behind the point
    xor     r9d, r9d                    ; r9 = up. It starts in the middle
    shl     rsi, 16                     ; rsi = how loud the noise is
    xor     edi, edi
    movzx   eax, [r10].SWING.begin
    lea     rdx, stepWave
    lea     rdx, [rdx + rax * 2]        ; rdx = where the next sample goes

nextSample:
    movzx   ebp, [r10].SWING.slide      ; get a little closer to the other pitch
    mov     rax, rbx
    sub     rax, r11
    imul    rax, rbp
    sar     rax, 16
    add     r11, rax

    mov     rax, r9                     ; go round a little further
    imul    rax, r11
    sar     rax, 32
    sub     r8, rax
    mov     rax, r8
    imul    rax, r11
    sar     rax, 32
    add     r9, rax

    movsx   rbp, [r10].SWING.fade
    FADE    r8
    FADE    r9
    FADE    rsi

    ; Noise is dice. Rolled 22050 times per second they hiss, and going only
    ; part of the way to each new number turns the hiss into a thud.
    imul    r12d, r12d, 1664525
    add     r12d, 1013904223
    movsxd  rax, r12d
    imul    rax, rsi
    sar     rax, 31
    sub     rax, rdi
    movzx   ebp, [r10].SWING.bright
    imul    rax, rbp
    sar     rax, 16
    add     rdi, rax

    lea     rax, [r9 + rdi]
    sar     rax, 16
    add     [rdx], ax                   ; on top of what is there already
    add     rdx, 2
    dec     ecx
    jnz     nextSample
    jmp     nextSwing

done:
    pop     r12
    pop     rbp
    pop     rdi
    pop     rsi
    pop     rbx
    ret
makeSounds ENDP


; ----------------------------------------------------------------------------
; VOICE_AT register, number
;
; Puts the address of a sound's VOICE into a register. The number goes through
; rax.
; ----------------------------------------------------------------------------
VOICE_AT MACRO register:REQ, number:REQ
    imul    eax, number, SIZEOF VOICE
    lea     register, voices
    add     register, rax
ENDM

; ----------------------------------------------------------------------------
; openSounds - connect every sound to the loudspeakers, or do it again
;
; This can take half a second, so do it when nobody is falling. An open
; connection that plays nothing costs nothing.
;
; Inputs:  none
; Output:  voices. Without any loudspeakers, every device stays 0
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
openSounds PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    xor     ebx, ebx
nextSound:
    mov     ecx, ebx
    call    openSound
    inc     ebx
    cmp     ebx, SOUNDS
    jb      nextSound

    ; Let the silence go round and round. This is as close to for ever as 4
    ; bytes can say: 13 years.
    or      voices.head.flags, WHDR_LOOP
    mov     voices.head.loops, 7FFFFFFFh
    add     rsp, 20h
    pop     rbx
    ret
openSounds ENDP


; ----------------------------------------------------------------------------
; openSound - connect one sound to the loudspeakers
;
; Inputs:  ecx = the sound, or 0 for the silence
; Output:  its VOICE. The device is 0 if it failed
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
openSound PROC FRAME
    push    rbx
    .pushreg rbx
    push    rsi
    .pushreg rsi
    sub     rsp, 38h                    ; waveOutOpen takes 6 arguments
    .allocstack 38h
    .endprolog

    mov     esi, ecx                    ; esi = the sound, for now
    VOICE_AT rbx, ecx                   ; rbx = its VOICE
    mov     rcx, [rbx].VOICE.device
    test    rcx, rcx
    jz      notOpen
    WINCALL waveOutReset, rcx           ; it cannot be closed while it plays
    WINCALL waveOutClose, [rbx].VOICE.device
notOpen:
    mov     [rbx].VOICE.device, 0

    lea     rdx, waves
    mov     eax, [rdx + rsi * 4]
    test    eax, eax
    jz      recorded
    lea     rcx, __ImageBase
    lea     rsi, [rcx + rax]            ; rsi = its .wav file, in memory
    jmp     lookInside
recorded:
    WINCALL FindResourceA, ADDR __ImageBase, rsi, ADDR waveType
    test    rax, rax
    jz      done
    WINCALL LoadResource, ADDR __ImageBase, rax
    WINCALL LockResource, rax
    test    rax, rax
    jz      done
    mov     rsi, rax

    ; A .wav file is a row of parts. Each has a name of 4 letters, its size, and
    ; then its bytes. The first says what the numbers mean. Find the one with the
    ; numbers. Assembly writes letters the other way round.
lookInside:
    mov     r8d, [rsi + 4]
    lea     r8, [rsi + r8 + 8]          ; r8 = the end of the file
    lea     rdx, [rsi + 12]             ; rdx = the first part
nextPart:
    cmp     rdx, r8
    jae     done                        ; no numbers at all: a broken file
    mov     eax, [rdx + 4]
    cmp     dword ptr [rdx], "atad"
    je      found
    inc     eax
    and     eax, -2                     ; parts always start at even places
    lea     rdx, [rdx + rax + 8]
    jmp     nextPart
found:
    add     rdx, 8
    mov     [rbx].VOICE.head.samples, rdx
    mov     [rbx].VOICE.head.bytes, eax
    mov     [rbx].VOICE.head.flags, 0
    mov     [rbx].VOICE.head.loops, 0

    WINCALL waveOutOpen, ADDR [rbx].VOICE.device, WAVE_MAPPER, ADDR [rsi + 20], 0, 0, 0
    test    eax, eax
    jnz     failed
    WINCALL waveOutPrepareHeader, [rbx].VOICE.device, ADDR [rbx].VOICE.head, SIZEOF WAVEHDR
    test    eax, eax
    jz      done
failed:
    mov     [rbx].VOICE.device, 0
done:
    add     rsp, 38h
    pop     rsi
    pop     rbx
    ret
openSound ENDP


; ----------------------------------------------------------------------------
; stopSound - stop a sound, if it is playing
;
; Inputs:  ecx = the sound, or 0 for the silence
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
stopSound PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    VOICE_AT rdx, ecx
    test    [rdx].VOICE.head.flags, WHDR_INQUEUE
    jz      done
    WINCALL waveOutReset, [rdx].VOICE.device
done:
    add     rsp, 28h
    ret
stopSound ENDP


; ----------------------------------------------------------------------------
; startSound - start a sound from its beginning, whatever else is playing
;
; Inputs:  ecx = the sound, or 0 for the silence
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
startSound PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog

    VOICE_AT rbx, ecx
    call    stopSound
    cmp     [rbx].VOICE.device, 0
    je      done                        ; this PC has no loudspeakers
    WINCALL waveOutWrite, [rbx].VOICE.device, ADDR [rbx].VOICE.head, SIZEOF WAVEHDR
    test    eax, eax
    jz      done

    ; The connection is broken. Perhaps someone unplugged the headphones. Windows
    ; usually finds the next ones by itself, but not always. So connect again,
    ; but try only once, or a PC without sound would be busy with this for ever.
    call    openSounds
    cmp     [rbx].VOICE.device, 0
    je      done
    WINCALL waveOutWrite, [rbx].VOICE.device, ADDR [rbx].VOICE.head, SIZEOF WAVEHDR
    test    eax, eax
    jz      done
    mov     [rbx].VOICE.device, 0
done:
    add     rsp, 20h
    pop     rbx
    ret
startSound ENDP


; ----------------------------------------------------------------------------
; wakeUp - keep the headphones awake for the next ten seconds
;
; Wireless headphones doze off when nothing plays. Then the next sound comes up
; to a second late. So we play them silence, and they stay awake.
;
; Inputs:  none
; Output:  awakeLeft
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
wakeUp PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     awakeLeft, AWAKE_STEPS
    cmp     soundOff, 0
    jne     done
    test    voices.head.flags, WHDR_INQUEUE
    jnz     done                        ; the silence is playing already
    xor     ecx, ecx
    call    startSound
done:
    add     rsp, 28h
    ret
wakeUp ENDP


; ----------------------------------------------------------------------------
; keepAwake - decide whether the headphones should stay awake
;
; They should during a round, and while the player holds the box. Otherwise let
; them sleep, because playing for ever, even silence, would empty their battery
; and keep the PC from going to sleep.
;
; Inputs:  ecx = steps that passed since the last time
; Output:  awakeLeft
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
keepAwake PROC FRAME
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    mov     eax, gameState
    or      eax, boxHeld
    jnz     busy
    sub     awakeLeft, ecx
    jg      done
    mov     awakeLeft, 0
    xor     ecx, ecx
    call    stopSound
    jmp     done
busy:
    call    wakeUp
done:
    add     rsp, 28h
    ret
keepAwake ENDP


; ----------------------------------------------------------------------------
; playSound - start a sound, and do not wait for it
;
; Sounds may overlap, with two exceptions. Two tunes at once are a mess, so a
; new tune ends the old one. And a raccoon that has landed, on the floor or in the
; water, stops squeaking.
;
; Inputs:  ecx = one of the sounds in pet.inc, or 0 for none
; Output:  none
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
playSound PROC FRAME
    push    rbx
    .pushreg rbx
    push    rsi
    .pushreg rsi
    sub     rsp, 28h
    .allocstack 28h
    .endprolog

    mov     ebx, ecx                    ; ebx = the sound
    test    ecx, ecx
    jz      done
    cmp     soundOff, 0
    jne     done

    ; Were there no loudspeakers last time? A new round is a good moment to look
    ; again.
    cmp     ebx, SOUND_PLAY
    jne     connected
    cmp     voices.device, 0
    jne     connected
    call    openSounds
connected:
    call    wakeUp

    cmp     ebx, SOUND_LAND
    je      hasLanded
    cmp     ebx, SOUND_SPLASH
    jne     stillFalling
hasLanded:
    mov     ecx, SOUND_FALL
    call    stopSound
stillFalling:
    mov     esi, SOUND_GRAB             ; the tunes go from here to SOUND_PLAY
    cmp     ebx, esi
    jb      noTune
    cmp     ebx, SOUND_PLAY
    ja      noTune
nextTune:
    mov     ecx, esi
    call    stopSound
    inc     esi
    cmp     esi, SOUND_PLAY
    jbe     nextTune
noTune:
    mov     ecx, ebx
    call    startSound
done:
    add     rsp, 28h
    pop     rsi
    pop     rbx
    ret
playSound ENDP


; ----------------------------------------------------------------------------
; switchSound - turn the sound off, or on again
;
; Inputs:  none
; Output:  soundOff
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
switchSound PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog
    xor     soundOff, 1
    jz      isOn
    mov     ebx, SOUNDS - 1             ; stop whatever is playing
nextOne:
    mov     ecx, ebx
    call    stopSound
    dec     ebx
    jns     nextOne
    jmp     done
isOn:
    mov     ecx, SOUND_GRAB             ; so that you hear that you can hear it
    call    playSound
done:
    add     rsp, 20h
    pop     rbx
    ret
switchSound ENDP

END
