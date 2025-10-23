;***********************************************************
;*  Author: Benjamin Anderson II
;*    Date: Nov, 13 2024
;***********************************************************

.include "m32U4def.inc"

;***********************************************************
;* Variable and Constant Declarations
;***********************************************************
.def    mpr = r16   ; multi-purpose register
.def    waitcnt = r17   ; wait counter (wait function)
.def    ilcnt = r18     ; inner loop counter (wait function)
.def    olcnt = r19     ; outer loop counter (wait function)
.def    lcnt = r0   ; right whisker counter
.def    rcnt = r1   ; left whisker counter

.equ    LCDLine1 = $0100    ; addresses that LCDDriver looks at
.equ    LCDLine2 = $0110
.equ    LCDNumOffset = 7
.equ    LCDNum1 = (LCDLine1 + LCDNumOffset) ; Location to write in the
.equ    LCDNum2 = (LCDLine2 + LCDNumOffset) ;   numbers as they change

.equ    WTime = 100     ; Number of centiseconds to wait for

.equ    WskrL = 4
.equ    WskrR = 5
.equ    WskrClr = 6
.equ    EngEnR = 5
.equ    EngEnL = 6
.equ    EngDirR = 4
.equ    EngDirL = 7

;***********************************************************
;* Movement Macros
;***********************************************************
.equ    MovFwd = (1<<EngDirL|1<<EngDirR)
.equ    MovBck = $00
.equ    TurnR = (1<<EngDirL)
.equ    TurnL = (1<<EngDirR)
.equ    Halt = (1<<EngEnR|1<<EngEnL)


;***********************************************************
; Beginning of Code Segment
;***********************************************************
.cseg

;-----------------------------------------------------------
; Interrupt Vectors
;--------------------------------------------------------------
.org    $0000
    rjmp    INIT
.org    $0002           ; Interrupt 1
    rcall   HitRight
    reti        ; Return from Interrupt
.org    $0004           ; Interrupt 2
    rcall   HitLeft
    reti        ; Return from Interrupt
.org    $0008           ; Interrupt 4
    rcall   ClrWskrCnt
    reti        ; Return from Interrupt

; End of Interrupts
.org    $0056

;--------------------------------------------------------------
; Program Initialization
;--------------------------------------------------------------
INIT:
    ; Initialize Stack Pointer
    ldi     mpr, low(RAMEND)
    out     SPL, mpr
    ldi     mpr, high(RAMEND)
    out     SPH, mpr

    ; Initialize Port B
    ldi     mpr, (MovFwd | Halt)
    out     DDRB, mpr
    ldi     mpr, MovFwd
    out     PORTB, mpr

    ; Initialize Port D
    clr     mpr
    out     DDRD, mpr
    ldi     mpr, $FF
    out     PORTD, mpr

    ; Initialize External Interrupt Control Register
    ldi     mpr, 0b10001010
    sts     EICRA, mpr

    ; Initialize External Interrupt Mask
    ldi     mpr, (1<<INT0 | 1<<INT1 | 1<<INT3)
    out     EIMSK, mpr

    ;****************************;
    ;   Initialize LCD Screen    ;
    ;****************************;
    rcall   LCDInit
    rcall   LCDClr
    rcall   LCDBacklightOn

    ;----------------------------
    ; Move LINE1 to $0100
    ;----------------------------
    ldi     ZL, low(LINE1 << 1)
    ldi     ZH, high(LINE1 << 1)
    ldi     YL, $00
    ldi     YH, $01

LINE1_LOOP:
    lpm     mpr, Z+
    st      Y+, mpr
    ldi     mpr, high(LINE2<<1)
    cpi     ZL, low(LINE2<<1)
    cpc     ZH, mpr
    brlt    LINE1_LOOP

    ;----------------------------
    ; Move LINE2 to $0110
    ;----------------------------
    ldi     ZL, low(LINE2 << 1)
    ldi     ZH, high(LINE2 << 1)
    ldi     YL, $10
    ldi     YH, $01

LINE2_LOOP:
    lpm     mpr, Z+
    st      Y+, mpr
    ldi     mpr, high(LCD_END<<1)
    cpi     ZL, low(LCD_END<<1)
    cpc     ZH, mpr
    brlt    LINE2_LOOP

    ; Write Lines 1 and 2
    rcall   LCDWrite

    ; Print 0s for the Whisker Counts
    rcall   ClrWskrCnt
    
    ; Set Interrupts Flag in SREG
    sei

;---------------------------------------------------------------
; Main Program
;---------------------------------------------------------------
MAIN: rjmp  MAIN ; WE LOVE DOING NOTHING!!!!

;****************************************************************
;* Subroutines and Functions
;****************************************************************

;----------------------------------------------------------------
; Sub:	HitRight
; Desc:	Handles functionality of the TekBot when the right whisker
;		is triggered.
;----------------------------------------------------------------
HitRight:
    ; Disable Global Interrupts
    cli

    ; push used registers to the stack
    push    mpr
    in      mpr, SREG
    push    mpr
    push    waitcnt
    push    XL
    push    XH

    ; Increment Right Whisker Count on LCD
    inc     rcnt
    mov     mpr, rcnt
    ldi     XL, low(LCDNum2)
    ldi     XH, high(LCDNum2)
    rcall   Bin2ASCII
    rcall   LCDWrLn2

    ; Move Backwards for a second
    ldi     mpr, MovBck
    out     PORTB, mpr
    ldi     waitcnt, WTime
    rcall   Wait

    ; Turn Left for a second
    ldi     mpr, TurnL
    out     PORTB, mpr
    ldi     waitcnt, WTime
    rcall   Wait

    ; Move Forward
    ldi     mpr, MovFwd
    out     PORTB, mpr

    ; Clear Queue
    ldi     mpr, $FF
    out     EIFR, mpr

    ; pop used registers back off of stack
    pop     XH
    pop     XL
    pop     waitcnt
    pop     mpr
    out     SREG, mpr
    ldi     mpr, $FF    ; Clear the Queue
    out     EIFR, mpr
    pop     mpr

    sei     ; Set Interrupt Flag in SREG
    ret     ; return from subroutine

;----------------------------------------------------------------
; Sub:	HitLeft
; Desc:	Handles functionality of the TekBot when the left whisker
;		is triggered.
;----------------------------------------------------------------
HitLeft:
    ; Disable Global Interrupts
    cli

    ; push used registers to the stack
    push    mpr
    in      mpr, SREG
    push    mpr
    push    waitcnt
    push    XL
    push    XH

    ; Increment Right Whisker Count on LCD
    inc     lcnt
    mov      mpr, lcnt
    ldi     XL, low(LCDNum1)
    ldi     XH, high(LCDNum1)
    rcall   Bin2ASCII
    rcall   LCDWrLn1

    ; Move Backwards for a second
    ldi     mpr, MovBck
    out     PORTB, mpr
    ldi     waitcnt, WTime
    rcall   Wait

    ; Turn Left for a second
    ldi     mpr, TurnR
    out     PORTB, mpr
    ldi     waitcnt, WTime
    rcall   Wait

    ; Move Forward
    ldi     mpr, MovFwd
    out     PORTB, mpr

    ; Clear Queue
    ldi     mpr, $FF
    out     EIFR, mpr

    ; pop used registers back off of stack
    pop     XH
    pop     XL
    pop     waitcnt
    pop     mpr
    out     SREG, mpr
    ldi     mpr, $FF    ; Clear the Queue
    out     EIFR, mpr
    pop     mpr

    sei     ; Set Interrupt Flag in SREG
    ret     ; return from subroutine

;----------------------------------------------------------------
; Sub:	ClrWskrCnt
; Desc: Sets the whisker counts to 0, and prints them as such to the screen
;----------------------------------------------------------------
ClrWskrCnt:
    ; Disable Global Interrupts
    cli
    push    mpr
    in      mpr, SREG
    push    mpr
    push    XL
    push    XH
    push    YL
    push    YH
    push    ZL
    push    ZH

    clr     lcnt
    clr     rcnt
    ldi     XL, low(LCDLine1 + LCDNumOffset)
    ldi     XH, high(LCDLine1 + LCDNumOffset)
    ldi     YL, low(LCDLine2 + LCDNumOffset)
    ldi     YH, high(LCDLine2 + LCDNumOffset)
    ldi     ZL, low(CLEAR << 1)
    ldi     ZH, high(CLEAR << 1)

    lpm     mpr, Z+
    st      Y+, mpr
    st      X+, mpr
    lpm     mpr, Z+
    st      Y+, mpr
    st      X+, mpr
    lpm     mpr, Z+
    st      Y+, mpr
    st      X+, mpr

    rcall   LCDWrite

    pop     ZH
    pop     ZL
    pop     YH
    pop     YL
    pop     XH
    pop     XL
    pop     mpr
    out     SREG, mpr
    ldi     mpr, $FF    ; Clear the Queue
    out     EIFR, mpr
    pop     mpr

    sei
    ret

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

;***********************************************************
;* Non-Instruction Program Data
;***********************************************************

; Used when resetting Whisker Counts to 0
CLEAR:
    .DB "0   "

; Printed Characters for Line 1
LINE1:
    .DB "Left: "
; Printed Characters for Line 2
LINE2:
    .DB "Right:"
; End of line 2's writable characters
LCD_END:

; Driver to make the LCD screen work
.include "LCDDriver.asm"
