;***********************************************************
;*
;*  This is the TRANSMIT skeleton file for Lab 7 of ECE 375
;*
;*      Rock Paper Scissors
;*  Requirement:
;*  1. USART1 communication
;*  2. Timer/counter1 Normal mode to create a 1.5-sec delay
;***********************************************************
;*
;*   Author: Benjamin Anderson II
;*     Date: Dec 4, 2024
;*
;***********************************************************

.include "m32U4def.inc"         ; Include definition file

;***********************************************************
;*  Internal Register Definitions and Constants
;***********************************************************
.def    mpr = r16               ; Multi-Purpose Register
.def    loop = r17              ; Loop Increment Variable
.def    state = r18             ; State of both boards

.def    waitcnt = r19   ; wait counter (wait function)
.def    ilcnt = r23     ; inner loop counter (wait function)
.def    olcnt = r24     ; outer loop counter (wait function)

.equ    LCDLine1 = $0100
.equ    LCDLine2 = $0110
.equ    LCDEnd   = $0120

.equ    WTime = 13      ; Number of centi-seconds to wait for
                        ;   debouncing

; Use this signal code between two boards for their game ready
.equ    SendReady = 0b11111111

;***********************************************************
;*  Messages
;***********************************************************
.equ    SendRock     = 0b00000001
.equ    SendPaper    = 0b00000010
.equ    SendScissors = 0b00000100

;***********************************************************
;*  Format for the state register
;*----------------------------------------------------------
;*  
;*    7     6      5       4      3     2      1       0
;* | OpR | UsR | ORPS1 | ORPS0 | GS1 | GS0 | URPS1 | URPS0 |
;*
;*  Control Bits    Bits    Meaning
;*  ---------------------------------------------
;*  OpR             0       Opponent not ready
;*                  1       Opponent ready
;*  ---------------------------------------------
;*  UsR             0       User not ready
;*                  1       User ready
;*  ---------------------------------------------
;*  ORPS1:0         00      Opponent Undecided
;*                  01      Opponent Rock
;*                  10      Opponent Paper
;*                  11      Opponent Scissors
;*  ---------------------------------------------
;*  GS1:0           00      Game not over
;*                  01      User Win
;*                  10      User Lose
;*                  11      Tie
;*  ---------------------------------------------
;*  URPS1:0         00      User Undecided
;*                  01      User Rock
;*                  10      User Paper
;*                  11      User Scissors
;*
;***********************************************************
.equ    OpR   = 7
.equ    UsR   = 6
.equ    ORPS1 = 5
.equ    ORPS0 = 4
.equ    GS1   = 3
.equ    GS0   = 2
.equ    URPS1 = 1
.equ    URPS0 = 0

;***********************************************************
;*  Start of Code Segment
;***********************************************************
.cseg                           ; Beginning of code segment

;***********************************************************
;*  Interrupt Vectors
;***********************************************************
.org    $0000                   ; Beginning of IVs
    rjmp    INIT                ; Reset interrupt
.org    $0002                   ; Interrupt 0
    rcall   GestureSelect       ; hooked up to PD4
    reti
.org    $0004                   ; Interrupt 1
    rcall   ReadyUp             ; hooked up to PD7
    reti

.org    $0032                   ; Rx Complete interrupt
    rcall   USART_Receive
    reti
.org    $0056                   ; End of Interrupt Vectors

;***********************************************************
;*  Program Initialization
;***********************************************************
INIT:
    ;Stack Pointer (VERY IMPORTANT!!!!
    ldi     mpr, low(RAMEND)
    out     SPL, mpr
    ldi     mpr, high(RAMEND)
    out     SPH, mpr

    ;I/O Port
    clr     mpr
    out     DDRD, mpr
    ldi     mpr, $FF
    out     PORTD, mpr

    ldi     mpr, $F0
    out     DDRB, mpr
    ldi     mpr, $0F
    out     PORTB, mpr

    ; USART
        ; Set baudrate at 2400bps
    ldi     mpr, high(416)
    sts     UBRR1H, mpr
    ldi     mpr, low(416)
    sts     UBRR1L, mpr
        ; Enable receiver and transmitter and receiver interrupt
    ldi     mpr, 0b10011000
    sts     UCSR1B, mpr
        ; Set frame format: 8 data bits, 2 stop bit, async
    ldi     mpr, 0b00001110
    sts     UCSR1C, mpr
        ; Double Transmission Speed
    ldi     mpr, (1<<U2X1)
    sts     UCSR1A, mpr

    ; TIMER/COUNTER
        ; Set Normal mode
    ldi     mpr, 0b00000000     ; OC1A disconnected
    sts     TCCR1A, mpr
    ldi     mpr, 0b00000101     ; set prescaler to 1024
    sts     TCCR1B, mpr

    ; Initialize External Interrupts
    ldi     mpr, 0b00001010
    sts     EICRA, mpr
    ldi     mpr, 0b00000011
    out     EIMSK, mpr
    ; Initialize the LCD
    rcall   LCDInit
    rcall   LCDClr
    rcall   LCDBacklightOn

    ; Print Welcome message to the LCD
    ldi     ZL, low(WELCOME_START<<1)
    ldi     ZH, high(WELCOME_START<<1)
    rcall   Print_Lines

    ; clear state register
    clr     state

    sei


;***********************************************************
;*  Main Program
;***********************************************************
MAIN:
    ;   if(state & $C0 != $C0): // both are ready
    ;       do nothing; skip to next loop
    mov     mpr, state
    andi    mpr, $C0
    cpi     mpr, $C0
    brne    MAIN

    ;   print game start message
    ldi     ZL, low(GAME_START<<1)
    ldi     ZH, high(GAME_START<<1)
    rcall   Print_Lines

    ;   wait (with LED) for 6 secs
    rcall   Timer_6sec
    cli


    ;   display opponent's move
    ldi     YL, low(LCDLine1)
    ldi     YH, high(LCDLine1)
    ;       mpr = state & $30
    mov     mpr, state
    andi    mpr, $30
    ;       if(mpr == 0):
    ;           print nothing
    cpi     mpr, $00
    brne    MAIN_ROCK
    ldi     ZL, low(CLEAR_LINE<<1)
    ldi     ZH, high(CLEAR_LINE<<1)
    rjmp    MAIN_RESULTS
    ;       if(mpr == $10):
    ;           print rock
MAIN_ROCK:
    cpi     mpr, $10
    brne    MAIN_PAPER
    ldi     ZL, low(ROCK<<1)
    ldi     ZH, high(ROCK<<1)
    rjmp    MAIN_RESULTS
    ;       if(mpr == $20):
    ;           print paper
MAIN_PAPER:
    cpi     mpr, $20
    brne    MAIN_SCISSORS
    ldi     ZL, low(PAPER<<1)
    ldi     ZH, high(PAPER<<1)
    rjmp    MAIN_RESULTS
    ;       if(mpr == $30):
    ;           print scissors
MAIN_SCISSORS:
    cpi     mpr, $30
    brne    MAIN_RESULTS
    ldi     ZL, low(SCISSORS<<1)
    ldi     ZH, high(SCISSORS<<1)

MAIN_RESULTS:
    rcall   Print_Line


    ;   wait (with LED) for 6 secs
    rcall   Timer_6sec


    ;   display result of game
    ldi     YL, low(LCDLine1)
    ldi     YH, high(LCDLine1)
    ;       mpr = (state & $0C)
    mov     mpr, state
    andi    mpr, $0C
    ;       if(mpr == $04):
    ;           You win
    cpi     mpr, $04
    brne    MAIN_LOSE
    ldi     ZL, low(GAME_WIN<<1)
    ldi     ZH, high(GAME_WIN<<1)
    rjmp    MAIN_RESET
    ;       if(mpr == $08):
    ;           You lose
MAIN_LOSE:
    cpi     mpr, $08
    brne    MAIN_TIE
    ldi     ZL, low(GAME_LOSE<<1)
    ldi     ZH, high(GAME_LOSE<<1)
    rjmp    MAIN_RESET
    ;       else:
    ;           You tied
MAIN_TIE:
    ldi     ZL, low(GAME_TIE<<1)
    ldi     ZH, high(GAME_TIE<<1)

MAIN_RESET:
    rcall   Print_Line


    ;   wait (with LED) for 6 secs
    rcall   Timer_6sec

    ;   print welcome message
    ldi     ZL, low(WELCOME_START<<1)
    ldi     ZH, high(WELCOME_START<<1)
    rcall   Print_Lines

    ;   reset game state
    clr     state
    sei

    rjmp    MAIN

;***********************************************************
;*  Functions and Subroutine
;***********************************************************

;-----------------------------------------------------------
;   Func: 
;   Desc: 
;-----------------------------------------------------------

;-----------------------------------------------------------
;   Func: ReadyUp
;   Desc: Readies the User, sending a ready message to the
;           opponent, and displaying a waiting message to
;           the screen
;-----------------------------------------------------------
ReadyUp:
    cli

    push    mpr
    push    ZL
    push    ZH

    ;   if(already readied)
    ;       return immediately
    sbrc    state, UsR
    rjmp    EXIT_READY

    ; Set user ready bit
    ori     state, 0b01000000

    ;   print waiting message
    ldi     ZL, low(WAITING_START<<1)
    ldi     ZH, high(WAITING_START<<1)
    rcall   Print_Lines

    ;   transmit ready message
READY_TRANSMIT:
    lds     mpr, UCSR1A
    sbrs    mpr, UDRE1
    rjmp    READY_TRANSMIT
    ldi     mpr, SendReady
    sts     UDR1, mpr

EXIT_READY:
    pop     ZH
    pop     ZL

    ; Clear interrupt queue
    ldi     mpr, $FF
    out     EIFR, mpr

    pop     mpr

    sei
    ret

;-----------------------------------------------------------
;   Func: USART_Receive
;   Desc: Receives the USART Transmission
;-----------------------------------------------------------
USART_Receive:
    push    mpr

    lds     mpr, UDR1
    ;   if(mpr == $FF):
    ;       sbr state, OpR
    cpi     mpr, SendReady
    brne    RECEIVE_ROCK
    ori     state, 0b10000000
    rjmp    RECEIVE_CHECK_WIN

    ;   if(mpr == $01):
    ;       cbr state, ORPS1
    ;       sbr state, ORPS0
RECEIVE_ROCK:
    cpi     mpr, SendRock
    brne    RECEIVE_PAPER
    cbr     state, ORPS1
    sbr     state, ORPS0
    rjmp    RECEIVE_CHECK_WIN
    ;   if(mpr == $02):
    ;       sbr state, ORPS1
    ;       cbr state, ORPS0
RECEIVE_PAPER:
    cpi     mpr, SendPaper
    brne    RECEIVE_SCISSORS
    sbr     state, ORPS1
    cbr     state, ORPS0
    rjmp    RECEIVE_CHECK_WIN
    ;   if(mpr == $04):
    ;       sbr state, ORPS1
    ;       sbr state, ORPS0
RECEIVE_SCISSORS:
    cpi     mpr, SendScissors
    brne    RECEIVE_CHECK_WIN
    sbr     state, ORPS1
    sbr     state, ORPS0

RECEIVE_CHECK_WIN:
    rcall   CheckWinner

    pop     mpr
    ret

;-----------------------------------------------------------
;   Func: GestureSelect
;   Desc: Changes the currently displayed gesture. 
;           Also sends a message containing the user's 
;           gesture to the opponent
;-----------------------------------------------------------
GestureSelect:
    cli
    push    mpr
    push    loop

    ; make sure both parties are readied
    mov     mpr, state
    andi    mpr, $C0
    cpi     mpr, $C0
    brne    EXIT_GESTURE

    mov     loop, state
    andi    loop, $03
    ldi     mpr, 1
GESTURE_LOOP:
    cpi     loop, 0
    breq    GESTURE_TRANSMIT
    lsl     mpr
    sbrc    mpr, 3  ; overflow handling
    ori     mpr, 1
    andi    mpr, $03; truncate any hanging bits
    dec     loop
    rjmp    GESTURE_LOOP

GESTURE_TRANSMIT:
    lds     loop, UCSR1A    ; using loop since mpr needs to be maintained
    sbrs    loop, UDRE1
    rjmp    GESTURE_TRANSMIT
    sts     UDR1, mpr

    ; Print Gesture to LCD
    ldi     YL, low(LCDLine2)
    ldi     YH, high(LCDLine2)
    ;if(mpr0): rock
    cpi     mpr, SendRock
    brne    GESTURE_PAPER
    ldi     ZL, low(ROCK<<1)
    ldi     ZH, high(ROCK<<1)
    rjmp    GESTURE_PRINT
    ;if(mpr1): paper
GESTURE_PAPER:
    cpi     mpr, SendPaper
    brne    GESTURE_SCISSORS
    ldi     ZL, low(PAPER<<1)
    ldi     ZH, high(PAPER<<1)
    rjmp    GESTURE_PRINT
    ;if(mpr2): scissors
GESTURE_SCISSORS:
    ldi     ZL, low(SCISSORS<<1)
    ldi     ZH, high(SCISSORS<<1)

GESTURE_PRINT:
    rcall   Print_Line

    ; adjust state
    mov     mpr, state  ; copy state
    andi    mpr, $03    ; get user's move
    inc     mpr         ; increment
    sbrc    mpr, 3      ; 100 -> 01
    ldi     mpr, 1
    andi    state, $FC  ; remove previous move from state
    or      state, mpr  ; put in new move

    ; calculate winner
    rcall   CheckWinner

EXIT_GESTURE:
    ldi     waitcnt, WTime
    rcall   Wait
    ldi     mpr, $FF
    out     EIFR, mpr

    pop     loop
    pop     mpr
    sei
    ret

;-----------------------------------------------------------
;   Func: CheckWinner
;   Desc: Checks the state to see who wins and updates the
;           state accordingly
;-----------------------------------------------------------
CheckWinner:
    push    mpr
    push    loop

    ; read both gestures
    mov     mpr, state
    mov     loop, state
    andi    mpr, $30    ; opponent gesture
    andi    loop, $03   ; user gesture
    swap    mpr         ; formatting

    ; check states
    cp      mpr, loop   ; check tie
    brne    NOT_TIE
    andi    state, $F3  ; remove current state
    ori     state, $0C  ; replace with tie
    rjmp EXIT_CHECK_WINNER

NOT_TIE:
    cp      mpr, loop
    brge    CHECK_ALT   ; goto opp > usr
    ; opp < usr
    sub     loop, mpr   ; usr - opp
    cpi     loop, 2     ; only case:: usr: scissors ~ opp: rock
    breq    OPP_WIN
    rjmp    USR_WIN
CHECK_ALT:
    sub     mpr, loop
    cpi     mpr, 2
    breq    USR_WIN

OPP_WIN:
    andi    state, $F3
    ori     state, $08
    rjmp    EXIT_CHECK_WINNER
USR_WIN:
    andi    state, $F3
    ori     state, $04

EXIT_CHECK_WINNER:
    pop     loop
    pop     mpr
    ret

;-----------------------------------------------------------
;   Func: Print_Line
;   Params: Z - points to message in program memory
;           Y - points to the start of where to write to
;   Desc: Loads 16 characters from Z and stores them to Y
;           then prints to LCD
;-----------------------------------------------------------
Print_Line:
    ; store
    push    mpr

    ldi     loop, 16        ; loop 16 times
LINE_LOOP:
    lpm     mpr, Z+     ; pull from prog mem
    st      Y+, mpr     ; write to LCD location

    dec     loop            ; dec loop counter
    brne    LINE_LOOP       ; continue while != 0

    ; Write transferred characters to LCD Screen
    rcall   LCDWrite

    ; restore
    pop     mpr
    ret

;-----------------------------------------------------------
;   Func: Print_Lines
;   Params: Z - points to message in program memory
;   Desc: Loads 32 characters from Z and stores them to lines
;           1 and 2 of the LCD, then writes the characters
;-----------------------------------------------------------
Print_Lines:
    ; store
    push    mpr
    push    YL
    push    YH

    ; start of LCD
    ldi     YL, low(LCDLine1)
    ldi     YH, high(LCDLine1)

    ldi     loop, 32        ; loop 32 times
LINES_LOOP:
    lpm     mpr, Z+     ; pull from prog mem
    st      Y+, mpr     ; write to LCD location

    dec     loop            ; dec loop counter
    brne    LINES_LOOP       ; continue while != 0

    ; Write transferred characters to LCD Screen
    rcall   LCDWrite

    ; restore
    pop     YH
    pop     YL
    pop     mpr
    ret

;-----------------------------------------------------------
;   Func: Timer_6sec
;   Desc: gives a 6 second timer, turning off 1 LED every
;           1.5 seconds 4 times over.
;-----------------------------------------------------------
Timer_6sec:
    push    mpr

    ; turn on lights
    ldi     mpr, $F0
    out     PORTB, mpr
TIMER_LOOP:
    ; wait 1.5 seconds
    rcall   Wait_LED
    ; shift mpr to the left
    lsl     mpr
    out     PORTB, mpr
    ; loop back if mpr != 0
    brne    TIMER_LOOP

    pop     mpr
    ret

;-----------------------------------------------------------
;   Func: Wait_LED
;   Desc: Waits for 1.5 seconds, allows for interrupts
;-----------------------------------------------------------
Wait_LED:
    push    mpr
    push    loop

    ldi     loop, 150       ; 150 * 10msec = 1.5sec
WAIT_10ms:
    ldi     mpr, $FF        ; 10ms
    sts     TCNT1H, mpr
    ldi     mpr, $B1
    sts     TCNT1L, mpr
    ; Wait for TCNT0 to roll over
WAIT_CHECK:
    in      mpr, TIFR1          ; Read in TIFR1
    andi    mpr, 0b00000001     ; Check if TOV1 is set
    breq    WAIT_CHECK          ; Loop if TOV1 not set
    ldi     mpr, 0b00000001     ; Otherwise, Reset TOV1
    out     TIFR1, mpr           ; Note - write 1 to reset
    dec     loop                ; Decrement count
    brne    WAIT_10ms           ; Loop if count not equal to 0

    pop     loop
    pop     mpr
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
;*  Stored Program Data
;***********************************************************

;-----------------------------------------------------------
; An example of storing a string. Note the labels before and
; after the .DB directive; these can help to access the data
;-----------------------------------------------------------
WELCOME_START:
    .DB     "Welcome!        Please press PD7"      ; Declaring data in ProgMem
WAITING_START:
    .DB     "Ready. Waiting  for the opponent"
GAME_START:
    .DB     "Game start                      "
ROCK:
    .DB     "Rock            "
PAPER:
    .DB     "Paper           "
SCISSORS:
    .DB     "Scissors        "
GAME_WIN:
    .DB     "You Won!        "
GAME_LOSE:
    .DB     "You Lost        "
GAME_TIE:
    .DB     "You Tied!       "
CLEAR_LINE:
    .DB     "                "
STRINGS_END:

;***********************************************************
;*  Additional Program Includes
;***********************************************************
.include "LCDDriver.asm"        ; Include the LCD Driver

