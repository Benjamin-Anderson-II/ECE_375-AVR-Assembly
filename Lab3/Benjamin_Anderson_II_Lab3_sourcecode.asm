;***********************************************************
;*
;*   Author: Benjamin Anderson II
;*     Date: Oct, 29, 2024
;*
;***********************************************************

.include "m32U4def.inc"      ; Include definition file

;***********************************************************
;*  Internal Register Definitions and Constants
;***********************************************************
.def    mpr = r16           ; Multipurpose register is required for LCD Driver
.def    waitcnt = r17       ; For wait
.def    ilcnt = r18         ; For wait
.def    olcnt = r19         ; For wait

.equ    WTime = 25          ; Specifies a quarter second wait time

.equ    clrBtn      = 4     ; Button that clears the LCD
.equ    setBtn      = 5     ; Button that resets the LCD
.equ    scrollBtn   = 7     ; Button that scrolls the LCD

.equ    writeStart  = $0100     ; Address of first character for LCD Driver
.equ    writeEnd    = $0120     ; Address after last character for LCD Driver

;***********************************************************
;*  Start of Code Segment
;***********************************************************
.cseg

;***********************************************************
;*  Interrupt Vectors
;***********************************************************
.org  $0000          ; Beginning of IVs
    rjmp INIT        ; Reset interrupt

.org  $0056          ; End of Interrupt Vectors

;***********************************************************
;*  Program Initialization
;***********************************************************
INIT:
    ; Initialize Stack Pointer
    ldi     mpr, low(RAMEND)
    out     SPL, mpr
    ldi     mpr, high(RAMEND)
    out     SPH, mpr

    ; Initialize Port D for input
    ldi     mpr, $00        
    out     DDRD, mpr
    ldi     mpr, $FF        
    out     PORTD, mpr      


    ; Initialize LCD Display
    rcall LCDInit
    rcall LCDClr
    rcall LCDBacklightOn

    ; Move strings from Program Memory to Data Memory
    rcall Reset_Display

;***********************************************************
;*  Main Program
;***********************************************************
MAIN:
    ldi     waitcnt, WTime
    rcall   Wait

    ; Read Inputs from Port D
    in      mpr, PIND
    andi    mpr, (1<<clrBtn|1<<setBtn|1<<scrollBtn)

CHECK_CLEAR:
    cpi     mpr, (1<<setBtn|1<<scrollBtn)
    brne    CHECK_SET
    rcall   LCDClr
    rjmp    MAIN

CHECK_SET:
    cpi     mpr, (1<<clrBtn|1<<scrollBtn)
    brne    CHECK_SCROLL
    rcall   Reset_Display
    rcall   LCDWrite
    rjmp    MAIN

CHECK_SCROLL:
    cpi     mpr, (1<<clrBtn|1<<setBtn)
    brne    MAIN
    rcall   Scroll
    rcall   LCDWrite
    rjmp    MAIN


;***********************************************************
;*  Functions and Subroutines
;***********************************************************

;-----------------------------------------------------------
; Subroutine: Reset_Display
; Desc: Grabs the string data from Program Memory and puts
;   it in the address location specified by LCDDriver
;-----------------------------------------------------------
Reset_Display:
    ; I know it's inefficient to load the data back from 
    ;  program memory every time it's reset. I'm just lazy
    push mpr
    push YL
    push YH
    push ZL
    push ZH

    ldi     ZL, low(LINE1_BEG<<1)
    ldi     ZH, high(LINE1_BEG<<1)
    ldi     YL, low(writeStart)
    ldi     YH, high(writeStart)
Reset_Display_LOOP:
    lpm     mpr, Z+     ; store program memory at address
    st      Y+, mpr     ;     specified by LCDDriver
    
    ;; check if Z is out of bounds
    ldi     mpr, high(LINE2_END<<1)
    cpi     ZL, low(LINE2_END<<1)       ; 16-bit compare
    cpc     ZH, mpr
    brge    Reset_Display_END

    ;; continue loop if still within bounds
    rjmp    Reset_Display_LOOP

Reset_Display_END:
    pop ZH
    pop ZL
    pop YH
    pop YL
    pop mpr

    ret

;-----------------------------------------------------------
; Subroutine: Scroll
; Desc: Rotates the characters to the right in data memory
;-----------------------------------------------------------
Scroll:
    push YL
    push YH
    push XL
    push XH
    push mpr

    ldi     YL, low(writeEnd)       ; Set X and Y to 
    ldi     YH, high(writeEnd)      ;  end of string
    ldi     XL, low(writeEnd)
    ldi     XH, high(writeEnd)
    ld      mpr, -Y                 ; push first character
    push    mpr                     ; to stack, offset Y
Scroll_LOOP:
    ld      mpr, -Y                 ; load (post-inc)
    st      -X, mpr                 ; store to prev address
    cpi     YH, high(writeStart)    ; check if OOB
    brlt    Scroll_END
    cpi     YL, low(writeStart)
    brlt    Scroll_END
    rjmp    Scroll_LOOP             ; LOOP
Scroll_END:
    pop     mpr                     ; store pushed character
    st      X, mpr                  ;  into front of string

    pop mpr
    pop XH
    pop XL
    pop YH
    pop YL
    ret


;;;; This is ripped straight from Lab1
;----------------------------------------------------------------
; Sub:	Wait
; Desc:	A wait loop that is 16 + 159975*waitcnt cycles or roughly
;		waitcnt*10ms.  Just initialize wait for the specific amount
;		of time in 10ms intervals. Here is the general eqaution
;		for the number of clock cycles in the wait loop:
;			(((((3*ilcnt)-1+4)*olcnt)-1+4)*waitcnt)-1+16
;----------------------------------------------------------------
Wait:
		push	waitcnt			; Save wait register
		push	ilcnt			; Save ilcnt register
		push	olcnt			; Save olcnt register

Loop:	ldi		olcnt, 224		; load olcnt register
OLoop:	ldi		ilcnt, 237		; load ilcnt register
ILoop:	dec		ilcnt			; decrement ilcnt
		brne	ILoop			; Continue Inner Loop
		dec		olcnt		; decrement olcnt
		brne	OLoop			; Continue Outer Loop
		dec		waitcnt		; Decrement wait
		brne	Loop			; Continue Wait loop

		pop		olcnt		; Restore olcnt register
		pop		ilcnt		; Restore ilcnt register
		pop		waitcnt		; Restore wait register
		ret				; Return from subroutine
;***********************************************************
;*  Stored Program Data
;***********************************************************

;-----------------------------------------------------------
; An example of storing a string. Note the labels before and
; after the .DB directive; these can help to access the data
;-----------------------------------------------------------
LINE1_BEG:
.DB     "Ben Anderson II "
LINE2_BEG:
.DB     "    ECE  375    "
LINE2_END:

;***********************************************************
;*  Additional Program Includes
;***********************************************************
.include "LCDDriver.asm"    ; Include the LCD Driver
