;***********************************************************
;*   Author: Benjamin Anderson II
;*     Date: Nov, 20 2024
;***********************************************************

.include "m32U4def.inc"         ; Include definition file

;***********************************************************
;*  Internal Register Definitions and Constants
;***********************************************************
.def    mpr = r24               ; Multipurpose register
.def    mprH = r25              ; mpr top byte

.def    waitcnt = r17   ; wait counter (wait function)
.def    ilcnt = r18     ; inner loop counter (wait function)
.def    olcnt = r19     ; outer loop counter (wait function)

.equ    EngEnR = 5              ; right Engine Enable Bit
.equ    EngEnL = 6              ; left Engine Enable Bit
.equ    EngDirR = 4             ; right Engine Direction Bit
.equ    EngDirL = 7             ; left Engine Direction Bit

.equ    WTime = 13      ; Number of centi-seconds to wait for
                        ;   debouncing

;***********************************************************
;*  Start of Code Segment
;***********************************************************
.cseg                           ; beginning of code segment

;***********************************************************
;*  Interrupt Vectors
;***********************************************************
.org    $0000
        rjmp    INIT            ; reset interrupt
.org    $0002
    rcall   SpeedDown
    reti
.org    $0004
    rcall   SpeedUp
    reti
.org    $0008
    rcall   SpeedMax
    reti

.org    $0056                   ; end of interrupt vectors

;***********************************************************
;*  Program Initialization
;***********************************************************
INIT:
        ; Initialize the Stack Pointer
    ldi     mpr, low(RAMEND)
    out     SPL, mpr
    ldi     mpr, high(RAMEND)
    out     SPH, mpr

        ; Configure I/O ports
    clr     mpr
    out     DDRD, mpr
    ldi     mpr, $FF
    out     DDRB, mpr
    out     PORTD, mpr

        ; Configure External Interrupts, if needed
    ldi     mpr, 0b10001010
    sts     EICRA, mpr

    ldi     mpr, (1<<INT0 | 1<<INT1 | 1<<INT3)
    out     EIMSK, mpr

        ; Configure 16-bit Timer/Counter 1A and 1B
    sbi     DDRB, PB5
    sbi     DDRB, PB6

        ; Fast PWM, 8-bit mode, no prescaling
    ldi     mpr, 0b10100001 ; 1111_XX_01
    sts     TCCR1A, mpr
    ldi     mpr, 0b00001001 ; XXX_01_001
    sts     TCCR1B, mpr

        ; Set TekBot to Move Forward (1<<EngDirR|1<<EngDirL) on Port B
    ldi     mpr, (1<<EngDirL | 1<<EngDirR)

        ; Set initial speed, display on Port B pins 3:0
    ori     mpr, $0F
    out     PORTB, mpr

    ldi     mpr, $00             ; Start with no brakes
    sts     OCR1AL, mpr
    sts     OCR1BL, mpr

        ; Enable global interrupts (if any are used)
    sei

;***********************************************************
;*  Main Program
;***********************************************************
MAIN:   rjmp    MAIN ; WE LOVE DOING NOTHING!!! POLLING BAYBEEE

;***********************************************************
;*  Functions and Subroutines
;***********************************************************

;-----------------------------------------------------------
; Func: SpeedUp
; Desc: Increase the speed of the TekBot by decreasing the
;           amount of breaking. Also show speed on LEDs   
;-----------------------------------------------------------
SpeedUp:
    cli

    in      mpr, PORTB
    andi    mpr, $0F    ; we only care about the bottom nibble
    cpi     mpr, $0F
    breq    EXIT_UP     ; don't speed up if max speed is reached

    inc     mpr
    ori     mpr, (1<<EngDirL | 1<<EngDirR)  ; redo top nibble
    out     PORTB, mpr

    lds     mpr, OCR1AL
    lds     mpr, OCR1BL     ; get current duty cycle
    subi    mpr, 17         ; decrease it by 255/16 = 17
    sts     OCR1AL, mpr
    sts     OCR1BL, mpr     ; write back in altered duty cycle
    
EXIT_UP:
    ldi     waitcnt, WTime ; debounce
    rcall   Wait

    ldi     mpr, $FF        ; clear interrupt queue
    out     EIFR, mpr

    ret

;-----------------------------------------------------------
; Func: SpeedDown
; Desc: Decrease  the speed of the TekBot by increasing the
;           amount of breaking. Also show speed on LEDs   
;-----------------------------------------------------------
SpeedDown:
    cli

    in      mpr, PORTB
    andi    mpr, $0F        ; we only care about the bottom nibble
    cpi     mpr, $00
    breq    EXIT_DOWN       ; don't speed up if max speed is reached

    dec     mpr
    ori     mpr, (1<<EngDirL | 1<<EngDirR)  ; redo top nibble
    out     PORTB, mpr

    lds     mpr, OCR1AL
    lds     mpr, OCR1BL     ; get the current duty cycle
    adiw    mprH:mpr, 17    ; increase it by 255/16 = 17
    sts     OCR1AL, mpr
    sts     OCR1BL, mpr     ; write altered duty cycle back in
    
EXIT_DOWN:
    ldi     waitcnt, WTime  ; debounce
    rcall   Wait

    ldi     mpr, $FF        ; clear interrupt queue
    out     EIFR, mpr

    ret

;----------------------------------------------------------------
;   Sub:    SpeedMax
;   Desc:   Sets the Speed to its maximum value (15), and changes
;               the LEDs to match
;----------------------------------------------------------------
SpeedMax:
    cli

    ldi     mpr, 0b10011111 ; Speed is 15 with motors on
    out     PORTB, mpr

    clr     mpr
    sts     OCR1AL, mpr     ; write 0 to output compare registers
    sts     OCR1BL, mpr


    ldi     waitcnt, WTime  ; debounce
    rcall   Wait

    ldi     mpr, $FF        ; clear queued flags
    out     EIFR, mpr
    ret                     ; return

;----------------------------------------------------------------
; Sub:      Wait
; Desc:     A wait loop that is 16 + 159975*waitcnt cycles or roughly
;        waitcnt*10ms. Just initialize wait for the specific amount
;        of time in 10ms intervals. Here is the general eqaution
;        for the number of clock cycles in the wait loop:
;            (((((3*ilcnt)-1+4)*olcnt)-1+4)*waitcnt)-1+16
;----------------------------------------------------------------
Wait:
    push    waitcnt     ; Save wait register
    push    ilcnt       ; Save ilcnt register
    push    olcnt       ; Save olcnt register

Loop:
    ldi     olcnt, 224  ; load olcnt register
OLoop:
    ldi     ilcnt, 237  ; load ilcnt register
ILoop:
    dec     ilcnt       ; decrement ilcnt
    brne    ILoop       ; Continue Inner Loop
    dec     olcnt       ; decrement olcnt
    brne    OLoop       ; Continue Outer Loop
    dec     waitcnt     ; Decrement wait
    brne    Loop        ; Continue Wait loop

    pop     olcnt       ; Restore olcnt register
    pop     ilcnt       ; Restore ilcnt register
    pop     waitcnt     ; Restore wait register
    ret                 ; Return from subroutine
