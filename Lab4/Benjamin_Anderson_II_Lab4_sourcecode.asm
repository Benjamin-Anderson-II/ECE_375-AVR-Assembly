;***********************************************************
;*  This is the skeleton file for Lab 4 of ECE 375
;*
;*   Author: Benjamin Anderson II
;*     Date: Nov, 06 2024
;*
;***********************************************************

.include "m128def.inc"      ; Include definition file

;***********************************************************
;*  Internal Register Definitions and Constants
;***********************************************************
.def    mpr = r16           ; Multipurpose register
.def    rlo = r0            ; Low byte of MUL result
.def    rhi = r1            ; High byte of MUL result
.def    zero = r2           ; Zero register, set to zero in INIT, useful for calculations
.def    A = r3              ; A variable
.def    B = r4              ; Another variable

.def    oloop = r17         ; Outer Loop Counter
.def    iloop = r18         ; Inner Loop Counter


;***********************************************************
;*  Start of Code Segment
;***********************************************************
.cseg                       ; Beginning of code segment

;-----------------------------------------------------------
; Interrupt Vectors
;-----------------------------------------------------------
.org    $0000               ; Beginning of IVs
    rjmp    INIT            ; Reset interrupt

.org    $0056               ; End of Interrupt Vectors

;-----------------------------------------------------------
; Program Initialization
;-----------------------------------------------------------
INIT:                       ; The initialization routine

    ; Initialize Stack Pointer
    ldi     mpr, low(RAMEND)
    out     SPL, mpr
    ldi     mpr, high(RAMEND)
    out     SPH, mpr

    clr     zero            ; Set the zero register to zero, maintain
                            ; these semantics, meaning, don't
                            ; load anything else into it.

;-----------------------------------------------------------
; Main Program
;-----------------------------------------------------------
MAIN:                       ; The Main program
    ; Call function to load ADD16 operands
    rcall   LOAD_ADD16
    nop ; Check load ADD16 operands (Set Break point here #1)

    ; Call ADD16 function to display its results (calculate FCBA + FFFF)
    rcall   ADD16
    nop ; Check ADD16 result (Set Break point here #2)


    ; Call function to load SUB16 operands
    rcall   LOAD_SUB16
    nop ; Check load SUB16 operands (Set Break point here #3)

    ; Call SUB16 function to display its results (calculate FCB9 - E420)
    rcall   SUB16
    nop ; Check SUB16 result (Set Break point here #4)


    ; Call function to load MUL24 operands
    rcall   LOAD_MUL24
    nop ; Check load MUL24 operands (Set Break point here #5)

    ; Call MUL24 function to display its results (calculate FFFFFF * FFFFFF)
    rcall   MUL24
    nop ; Check MUL24 result (Set Break point here #6)


    ; Setup the COMPOUND function direct test
    rcall   LOAD_COMPOUND
    nop ; Check load COMPOUND operands (Set Break point here #7)

    ; Call the COMPOUND function
    rcall   COMPOUND
    nop ; Check COMPOUND result (Set Break point here #8)

DONE:   rjmp    DONE        ; Create an infinite while loop to signify the
                            ; end of the program.

;***********************************************************
;*  Functions and Subroutines
;***********************************************************

;-----------------------------------------------------------
; Func: LOAD_ADD16
; Desc: Loads OperandA and OperandB into the registers used
;       by the ADD16 function
;-----------------------------------------------------------
LOAD_ADD16:
    push    XL
    push    XH
    push    YL
    push    YH
    push    ZL
    push    ZH
    push    zero
    push    iloop
    push    mpr

    ldi     ZL, low(OperandA<<1)
    ldi     ZH, high(OperandA<<1)
    ldi     YL, low(ADD16_OP1)
    ldi     YH, high(ADD16_OP1)
    ldi     XL, low(ADD16_Result)
    ldi     XH, high(ADD16_Result)

    clr     zero
    ldi     iloop, 4    ; Since OperandA and OperandB are next to each
LD_ADD_LOOP:            ;  other and ADD16_OP1 is next to ADD16_OP2
    lpm     mpr, Z+
    st      Y+, mpr
    dec     iloop
    brne    LD_ADD_LOOP

    ; set ADD16_Result to Zero
    st X+, zero
    st X+, zero
    st X+, zero

    pop     mpr
    pop     iloop
    pop     zero
    pop     ZH
    pop     ZL
    pop     YH
    pop     YL
    pop     XH
    pop     XL
    ret

;-----------------------------------------------------------
; Func: LOAD_SUB16
; Desc: Loads OperandC and OperandD into the registers used
;       by the SUB16 function
;-----------------------------------------------------------
LOAD_SUB16:
    push    XL
    push    XH
    push    YL
    push    YH
    push    ZL
    push    ZH
    push    zero
    push    iloop
    push    mpr

    ldi     ZL, low(OperandC<<1)
    ldi     ZH, high(OperandC<<1)
    ldi     YL, low(SUB16_OP1)
    ldi     YH, high(SUB16_OP1)
    ldi     XL, low(SUB16_Result)
    ldi     XH, high(SUB16_Result)

    clr     zero
    ldi     iloop, 4    ; Since OperandC and OperandD are next to each
LD_SUB_LOOP:            ;  other and SUB16_OP1 is next to SUB16_OP2
    lpm     mpr, Z+
    st      Y+, mpr
    dec     iloop
    brne    LD_SUB_LOOP

    ; set SUB16_Result to Zero
    st X+, zero
    st X+, zero

    pop     mpr
    pop     iloop
    pop     zero
    pop     ZH
    pop     ZL
    pop     YH
    pop     YL
    pop     XH
    pop     XL
    ret

;-----------------------------------------------------------
; Func: LOAD_MUL24
; Desc: Loads OperandE and OperandF into the registers used
;       by the MUL24 function
;-----------------------------------------------------------
LOAD_MUL24:
    push    XL
    push    XH
    push    YL
    push    YH
    push    ZL
    push    ZH
    push    zero
    push    iloop
    push    mpr

    ldi     ZL, low(OperandE1<<1)
    ldi     ZH, high(OperandE1<<1)
    ldi     YL, low(MUL24_OP1)
    ldi     YH, high(MUL24_OP1)
    ldi     XL, low(MUL24_Result)
    ldi     XH, high(MUL24_Result)

    clr     zero
	ldi	    oloop, 2
LD_MUL_OLOOP:
    ldi     iloop, 3
LD_MUL_ILOOP:        
    lpm     mpr, Z+
    st      Y+, mpr
    dec     iloop
    brne    LD_MUL_ILOOP
	adiw    ZH:ZL, 1
	dec     oloop
	brne    LD_MUL_OLOOP

    ; set MUL24_Result to Zero
    st      X+, zero
    st      X+, zero
    st      X+, zero
    st      X+, zero
    st      X+, zero
    st      X+, zero

    pop     mpr
    pop     iloop
    pop     zero
    pop     ZH
    pop     ZL
    pop     YH
    pop     YL
    pop     XH
    pop     XL
    ret

;-----------------------------------------------------------
; Func: LOAD_COMPOUND
; Desc: Loads OperandE and OperandF into the registers used
;       by the COMPOUND function
;-----------------------------------------------------------
LOAD_COMPOUND:
    push    XL
    push    XH
    push    YL
    push    YH
    push    ZL
    push    ZH
    push    zero
    push    iloop
    push    mpr

    ldi     ZL, low(OperandG<<1)
    ldi     ZH, high(OperandG<<1)
    ldi     YL, low(COMPOUND_OP1)
    ldi     YH, high(COMPOUND_OP1)
    ldi     XL, low(COMPOUND_Result1)
    ldi     XH, high(COMPOUND_Result1)

    clr     zero
    ldi     iloop, 6    ; Since OperandG through OperandI are concurrent
LD_COMPOUND_LOOP:       ;  same with COMPOUND_OP1 through COMPOUND_OP3
    lpm     mpr, Z+
    st      Y+, mpr
    dec     iloop
    brne    LD_COMPOUND_LOOP

    ; set COMPOUND_Result1 and COMPOUND_Result2 to Zero
    st      X+, zero
    st      X+, zero
    st      X+, zero
    st      X+, zero
    st      X+, zero
    st      X+, zero
    st      X+, zero
    st      X+, zero
    st      X+, zero

    pop     mpr
    pop     iloop
    pop     zero
    pop     ZH
    pop     ZL
    pop     YH
    pop     YL
    pop     XH
    pop     XL
    ret

;-----------------------------------------------------------
; Func: ADD16
; Desc: Adds two 16-bit numbers and generates a 24-bit number
;       where the high byte of the result contains the carry
;       out bit.
;-----------------------------------------------------------
ADD16:
    push    XL
    push    XH
    push    YL
    push    YH
    push    ZL
    push    ZH
    push    A
    push    B
    push    oloop
    push    zero

    ; Load beginning address of first operand into X
    ldi     XL, low(ADD16_OP1)  ; Load low byte of address
    ldi     XH, high(ADD16_OP1) ; Load high byte of address

    ; Load beginning address of second operand into Y
    ldi     YL, low(ADD16_op2)
    ldi     YH, high(ADD16_op2)

    ; Load beginning address of result into Z
    ldi     ZL, low(ADD16_Result)
    ldi     ZH, high(ADD16_Result)

    ; Execute the function
    clr     zero
    clc
    ldi     oloop, 2
ADD16_loop:
    ld      A, X+
    ld      B, Y+
    adc     A, B
    st      Z+, A
    dec     oloop
    brne    ADD16_loop

    adc     zero, zero
    st      Z, zero         ; put carry bit in Z's 3rd register

    pop     zero
    pop     oloop
    pop     B
    pop     A
    pop     ZH
    pop     ZL
    pop     YH
    pop     YL
    pop     XH
    pop     XL
    ret                     ; End a function with RET

;-----------------------------------------------------------
; Func: SUB16
; Desc: Subtracts two 16-bit numbers and generates a 16-bit
;       result. Always subtracts from the bigger values.
;-----------------------------------------------------------
SUB16:
    push    XL
    push    XH
    push    YL
    push    YH
    push    ZL
    push    ZH
    push    A
    push    B

    ; Load First Operand Address
    ldi     XL, low(SUB16_OP1)
    ldi     XH, high(SUB16_OP1)

    ; Load Second Operand Address
    ldi     YL, low(SUB16_OP2)
    ldi     YH, high(SUB16_OP2)

    ; Load Result Address
    ldi     ZL, low(SUB16_Result)
    ldi     ZH, high(SUB16_Result)

    ; Subtract First byte
    ld      A, X+
    ld      B, Y+
    sub     A, B
    st      Z+, A   ; Store First Resultant Byte

    ; Subtract Second Byte (with Carry)
    ld      A, X+
    ld      B, Y+
    sbc     A, B
    st      Z+, A   ; Store Second Resultant Byte


    pop     B
    pop     A
    pop     ZH
    pop     ZL
    pop     YH
    pop     YL
    pop     XH
    pop     XL

    ret                     ; End a function with RET

;-----------------------------------------------------------
; Func: MUL24
; Desc: Multiplies two 24-bit numbers and generates a 48-bit
;       result.
;-----------------------------------------------------------
MUL24:
;* - Simply adopting MUL16 ideas to MUL24 will not give you steady results. You should come up with different ideas.
    ; Execute the function here
    push    XL
    push    XH
    push    YL
    push    YH
    push    ZL
    push    ZH
    push    A
    push    B
    push    rlo
    push    rhi
    push    zero
    push    oloop
    push    iloop

    ldi     YL, low(MUL24_OP2)
    ldi     YH, high(MUL24_OP2)
    ldi     ZL, low(MUL24_Result)
    ldi     ZH, high(MUL24_Result)

    clr     zero
    ldi     oloop, 3
MUL24_OLOOP:
    ldi     XL, low(MUL24_OP1)
    ldi     XH, high(MUL24_OP1)

    ldi     iloop, 3
MUL24_ILOOP:
    ld      A, X+           ; load A and B
    ld      B, Y
    mul     A, B            ; mul A and B (result in rhi:rlo)
    ld      A, Z+           ; load current result values
    ld      B, Z+
    add     rlo, A          ; add rlo to result
    adc     rhi, B          ; add rhi to result (with carry)
    ld      A, Z            ; loading next byte of Z for carry add
    adc     A, zero         ; adding carry
    st      Z+, A            ; storing newly added val
	ld      A, Z
	adc     A, zero
	st      Z, A
	sbiw    ZH:ZL, 1
    st      -Z, rhi         ; storing result in reverse order
    st      -Z, rlo
    adiw    ZH:ZL, 1        ; moving Z to point to the next iteration
    dec     iloop
    brne    MUL24_ILOOP


    sbiw    ZH:ZL, 2
    adiw    YH:YL, 1
    dec     oloop
    brne    MUL24_OLOOP

    pop     iloop
    pop     oloop
    pop     zero
    pop     rhi
    pop     rlo
    pop     B
    pop     A
    pop     ZH
    pop     ZL
    pop     YH
    pop     YL
    pop     XH
    pop     XL

    ret                     ; End a function with RET

;-----------------------------------------------------------
; Func: COMPOUND
; Desc: Computes the compound expression ((G - H) + I)^2
;       by making use of SUB16, ADD16, and MUL24.
;
;       D, E, and F are declared in program memory, and must
;       be moved into data memory for use as input operands.
;
;       All result bytes should be cleared before beginning.
;-----------------------------------------------------------
COMPOUND:
    push XL
	push XH
	push YL
	push YH
	push ZL
	push ZH
	push mpr
	push iloop


    ; Setup SUB16 with operands G and H
    ldi     YL, low(COMPOUND_OP1)
    ldi     YH, high(COMPOUND_OP1)
    ldi     XL, low(SUB16_OP1)
    ldi     XH, high(SUB16_OP1)

    ldi     iloop, 4
COMPOUND_SUB_LOOP:      ;; due to concurrent addressing
    ld      mpr, Y+
    st      X+, mpr
    dec     iloop
    brne    COMPOUND_SUB_LOOP

    ; Perform subtraction to calculate G - H
    rcall SUB16

    ; Setup the ADD16 function with SUB16 result and operand I
    ldi     XL, low(SUB16_Result)
    ldi     XH, high(SUB16_Result)
    ldi     YL, low(COMPOUND_OP3)
    ldi     YH, high(COMPOUND_OP3)
    ldi     ZL, low(ADD16_OP1)
    ldi     ZH, high(ADD16_OP1)
    ;; Subtraction result into ADD16_OP1
    ld      mpr, X+
    st      Z+, mpr
    ld      mpr, X+
    st      Z+, mpr
    ;; COMPOUND_OP3 into ADD16_OP2
    ld      mpr, Y+
    st      Z+, mpr
    ld      mpr, Y+
    st      Z+, mpr

    ; Perform addition next to calculate (G - H) + I
    rcall ADD16

    ; Setup the MUL24 function with ADD16 result as both operands
    ldi     XL, low(ADD16_Result)
    ldi     XH, high(ADD16_Result)
    ldi     YL, low(MUL24_OP1)
    ldi     YH, high(MUL24_OP1)
    ldi     ZL, low(MUL24_OP2)
    ldi     ZH, high(MUL24_OP2)

    ldi     iloop, 3
COMPOUND_MUL_LOOP:
    ld      mpr, X+     ; grab byte of ADD16_Result
    st      Y+, mpr     ; both operands are the same value
    st      Z+, mpr     ;  since we're squaring
    dec     iloop
    brne    COMPOUND_MUL_LOOP
	
	; clear Product Address's data
    ldi     XL, low(MUL24_Result)
    ldi     XH, high(MUL24_Result)	st      X+, zero
    st      X+, zero
    st      X+, zero
    st      X+, zero
    st      X+, zero
    st      X+, zero

    ; Perform multiplication to calculate ((G - H) + I)^2
    rcall   MUL24

	pop iloop
	pop mpr
	pop ZH
	pop ZL
	pop YH
	pop YL
	pop XH
	pop XL
    ret                     ; End a function with RET


;***********************************************************
;*  Stored Program Data
;*  Do not  section.
;***********************************************************
; ADD16 operands
OperandA:
.DW 0xFCBA
OperandB:
.DW 0xFFFF

; SUB16 operands
OperandC:
.DW 0XFCB9
OperandD:
.DW 0XE420

; MUL24 operands
OperandE1:
.DW 0XFFFF
OperandE2:
.DW 0X00FF
OperandF1:
.DW 0XFFFF
OperandF2:
.DW 0X00FF

; Compoud operands
OperandG:
.DW 0xFCBA                  ; test value for operand G
OperandH:
.DW 0x2022                  ; test value for operand H
OperandI:
.DW 0x21BB                  ; test value for operand I

;***********************************************************
;*  Data Memory Allocation
;***********************************************************
.dseg
.org    $0100               ; data memory allocation for MUL16 example
addrA:  .byte 2
addrB:  .byte 2
LAddrP: .byte 4

; Below is an example of data memory allocation for ADD16.
; Consider using something similar for SUB16 and MUL24.
.org    $0110               ; data memory allocation for operands
ADD16_OP1:
    .byte 2                 ; allocate two bytes for first operand of ADD16
ADD16_OP2:
    .byte 2                 ; allocate two bytes for second operand of ADD16

.org    $0120               ; data memory allocation for results
ADD16_Result:
    .byte 3                 ; allocate three bytes for ADD16 result


.org    $0130
SUB16_OP1:
    .byte 2
SUB16_OP2:
    .byte 2

.org    $0140
SUB16_Result:
    .byte 2


.org    $0150
MUL24_OP1:
    .byte 3
MUL24_OP2:
    .byte 3

.org    $0160
MUL24_Result:
    .byte 6

.org    $0170
COMPOUND_OP1:
    .byte 2
COMPOUND_OP2:
    .byte 2
COMPOUND_OP3:
    .byte 2

.org    $0180
COMPOUND_Result1:
    .byte 3
COMPOUND_Result2:
    .byte 6

;***********************************************************
;*  Additional Program Includes
;***********************************************************
; There are no additional file includes for this program
