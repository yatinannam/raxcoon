; ============================================================================
; sound.asm - what the raccoon sounds like
;
; Seven sounds are recordings, stored in the .exe by raxcoon.rc. The other
; three, two footsteps and a flop, are made here with a little arithmetic when
; the program starts. Windows plays them, one at a time.
; ============================================================================

INCLUDE win64.inc
INCLUDE pet.inc

EXTERN __ImageBase:BYTE                 ; our first byte, see brain.asm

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

.const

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
waves           DD 0                    ; there is no sound 0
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
.ERRNZ ($ - waves) - (SOUND_PLAY + 1) * 4

.data?

PUBLIC flopWave, lastSound, otherStepWave, soundOff, stepWave

ALIGN 8
; These three must stay together, because the table above counts from the first.
stepWave        BYTE WAVE_SIZE DUP (?)
otherStepWave   BYTE WAVE_SIZE DUP (?)
flopWave        BYTE WAVE_SIZE DUP (?)
.ERRNZ WAVE_SIZE AND 3                  ; or ALIGN would be needed in between

lastSound       DWORD ?                 ; the last one that Windows agreed to play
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
; Output:  stepWave, otherStepWave, flopWave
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
    mov     edx, 3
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
; playSound - start a sound, and do not wait for it
;
; Windows plays one sound at a time for each program, and a new one cuts off the
; old one. That must not happen to a victory tune because of a footstep. So the
; numbers in pet.inc go from unimportant to important. A sound may cut off one
; that is not more important, and otherwise gives way if something is playing.
;
; Inputs:  ecx = one of the sounds in pet.inc, or 0 for none
; Output:  lastSound
; Changes: rax, rcx, rdx, r8 to r11, xmm0 to xmm5, flags
; ----------------------------------------------------------------------------
playSound PROC FRAME
    push    rbx
    .pushreg rbx
    sub     rsp, 20h
    .allocstack 20h
    .endprolog

    mov     ebx, ecx                    ; ebx = the sound
    test    ecx, ecx
    jz      done
    cmp     soundOff, 0
    jne     done

    mov     r8d, SND_ASYNC or SND_NODEFAULT
    cmp     ecx, lastSound
    jge     mayCutOff
    or      r8d, SND_NOSTOP
mayCutOff:
    lea     rdx, waves
    mov     eax, [rdx + rcx * 4]
    lea     rdx, __ImageBase            ; whose recordings: our own
    test    eax, eax
    jz      recorded
    or      r8d, SND_MEMORY
    add     rax, rdx                    ; here is a sound, in memory
    jmp     play
recorded:
    or      r8d, SND_RESOURCE
    mov     eax, ebx                    ; look for the one with this number
play:
    WINCALL PlaySoundA, rax, rdx, r8
    test    eax, eax
    jz      done                        ; it gave way, or this PC has no sound
    mov     lastSound, ebx
done:
    add     rsp, 20h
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
    sub     rsp, 28h
    .allocstack 28h
    .endprolog
    xor     soundOff, 1
    jz      isOn
    WINCALL PlaySoundA, 0, 0, 0         ; stop whatever is playing
    jmp     done
isOn:
    mov     ecx, SOUND_GRAB             ; so that you hear that you can hear it
    call    playSound
done:
    add     rsp, 28h
    ret
switchSound ENDP

END
