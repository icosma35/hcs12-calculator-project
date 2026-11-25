
;*****************************************************************
;* Lab1.ASM
;* Two-Digit Calculator - HCS12 / CodeWarrior
;* Integrated Team Project
;*****************************************************************

; Export symbols
            XDEF Entry, _Startup
            ABSENTRY Entry

; Include derivative-specific definitions
            INCLUDE 'derivative.inc'

;----------------------------------------------------
; Equates Section
;----------------------------------------------------
ROMStart    EQU $2000

;----------------------------------------------------
; Variable/Data Section (RAM)
;----------------------------------------------------
            ORG RAMStart

NUM1          DS.W 1    ; First number (00-99)
NUM2          DS.W 1    ; Second number (00-99)
OPERATION     DS.B 1    ; Selected operation
RESULT        DS.W 1    ; 16-bit result
QUOTIENT      DS.W 1    ; Division quotient
REMAINDER     DS.W 1    ; Division remainder
MUL_RESULT    DS.W 2    ; 32-bit multiplication result
MUL_WORK      DS.W 2    ; Temporary 32-bit conversion value
MUL_REMAINDER DS.B 1    ; Remainder during decimal conversion

HUNDREDS1     DS.B 1
TENS1         DS.B 1
ONES1         DS.B 1

HUNDREDS2     DS.B 1
TENS2         DS.B 1
ONES2         DS.B 1

NEGATIVE_FLAG DS.B 1    ; Negative result indicator
TEMP_RESULT   DS.W 1    ; Temporary result
DIGIT_COUNT   DS.B 1    ; Number of digits to print

            INCLUDE 'utilities.inc'
            INCLUDE 'LCD.inc'

;----------------------------------------------------
; Code Section (ROM)
;----------------------------------------------------
            ORG ROMStart

Entry:
_Startup:

 ifdef _HCS12_SERIALMON
            CLR  $11
            LDAB #$39
            STAB $10
            LDAA #$09
            STAA $12
            JSR  PLL_init
 endif

            JMP MAIN

;====================================================
; PROMPTS AND MESSAGES
;====================================================

NUM1_PROMPT:
            DC.B 13,10
            DC.B "Enter first number (000-999): ",0

NUM2_PROMPT:
            DC.B 13,10
            DC.B "Enter second number (000-999): ",0

MENU_MSG:
            DC.B 13,10
            DC.B "===== CALCULATOR =====",13,10
            DC.B "+ Addition",13,10
            DC.B "- Subtraction",13,10
            DC.B "* Multiplication",13,10
            DC.B "/ Division",13,10,0

CHOICE_PROMPT:
            DC.B "Choose an operation (+,-,*,/): ",0

INVALID_NUM_MSG:
            DC.B 13,10
            DC.B "Invalid number! Try again.",13,10,0

INVALID_OP_MSG:
            DC.B 13,10
            DC.B "Invalid operation! Try again.",13,10,0

INVALID_REPEAT_MSG:
            DC.B 13,10
            DC.B "Please enter Y or N.",13,10,0

DIV_ZERO_MSG:
            DC.B 13,10
            DC.B "Error: Division by zero.",13,10,0

RESULT_MSG:
            DC.B 13,10
            DC.B "Result: ",0

REMAINDER_MSG:
            DC.B " Remainder: ",0

REPEAT_PROMPT:
            DC.B 13,10
            DC.B "Another calculation? (Y/N): ",0

EXIT_MSG:
            DC.B 13,10
            DC.B "Calculator closed.",13,10,0

;====================================================
; MAIN PROGRAM
;====================================================

MAIN:
            LDS  #$3FFF
            JSR  TermInit

MAIN_LOOP:
            LDD  #0
            STD  NUM1
            STD  NUM2
            STD  RESULT
            STD  QUOTIENT
            STD  REMAINDER

            CLR  OPERATION
            CLR  NEGATIVE_FLAG
            CLR  DIGIT_COUNT

            ; Get first number
            LDD  #NUM1_PROMPT
            JSR  printf
            JSR  GET_NUM1

            ; Get second number
            LDD  #NUM2_PROMPT
            JSR  printf
            JSR  GET_NUM2

;====================================================
; SELECT OPERATION
;====================================================

OPERATION_LOOP:
            JSR  SHOW_MENU
            JSR  GET_OPERATION
            STAB OPERATION

            CMPB #'+'
            BEQ  DO_ADD

            CMPB #'-'
            BEQ  DO_SUB

            CMPB #'*'
            BEQ  DO_MUL

            CMPB #'/'
            BEQ  DO_DIV

            LDD  #INVALID_OP_MSG
            JSR  printf
            BRA  OPERATION_LOOP

;====================================================
; ARITHMETIC ROUTINE CALLS
;====================================================

DO_ADD:
            JSR  ADD_NUM
            JMP  SHOW_RESULT

DO_SUB:
            JSR  SUB_NUM
            JMP  SHOW_RESULT

DO_MUL:
            JSR  MUL_NUM
            JMP  SHOW_RESULT

DO_DIV:
            LDD  NUM2
            CPD  #0
            BEQ  DIV_ERROR

            JSR  DIV_NUM
            JMP  SHOW_RESULT

DIV_ERROR:
            LDD  #DIV_ZERO_MSG
            JSR  printf
            JMP  ASK_AGAIN

;====================================================
; DISPLAY RESULT
;====================================================

SHOW_RESULT:
            JSR  DISPLAY_RESULT

;====================================================
; ASK FOR ANOTHER CALCULATION
;====================================================

ASK_AGAIN:
            LDD  #REPEAT_PROMPT
            JSR  printf
            JSR  getchar

            CMPB #'Y'
            BEQ  RESTART
            CMPB #'y'
            BEQ  RESTART

            CMPB #'N'
            BEQ  EXIT
            CMPB #'n'
            BEQ  EXIT

            LDD  #INVALID_REPEAT_MSG
            JSR  printf
            BRA  ASK_AGAIN

RESTART:
            JMP  MAIN_LOOP

EXIT:
            LDD  #EXIT_MSG
            JSR  printf

STOP:
            BRA  STOP

;====================================================
; SHOW MENU
;====================================================

SHOW_MENU:
            LDD  #MENU_MSG
            JSR  printf

            LDD  #CHOICE_PROMPT
            JSR  printf
            RTS

;====================================================
; GET FIRST NUMBER (000-999)
;====================================================

GET_NUM1:
READ_FIRST:

            ; Read hundreds digit
            JSR  getchar
            JSR  putchar
            CMPB #'0'
            BLO  FIRST_INVALID
            CMPB #'9'
            BHI  FIRST_INVALID
            SUBB #'0'
            STAB HUNDREDS1

            ; Read tens digit
            JSR  getchar
            JSR  putchar
            CMPB #'0'
            BLO  FIRST_INVALID
            CMPB #'9'
            BHI  FIRST_INVALID
            SUBB #'0'
            STAB TENS1

            ; Read ones digit
            JSR  getchar
            JSR  putchar
            CMPB #'0'
            BLO  FIRST_INVALID
            CMPB #'9'
            BHI  FIRST_INVALID
            SUBB #'0'
            STAB ONES1

            ; Convert hundreds * 100
            LDAA HUNDREDS1
            LDAB #100
            MUL
            STD  TEMP_RESULT

            ; Convert tens * 10
            LDAA TENS1
            LDAB #10
            MUL
            ADDD TEMP_RESULT
            STD  TEMP_RESULT

            ; Add ones digit
            CLRA
            LDAB ONES1
            ADDD TEMP_RESULT
            STD  NUM1

            RTS

FIRST_INVALID:
            LDD  #INVALID_NUM_MSG
            JSR  printf
            LDD  #NUM1_PROMPT
            JSR  printf
            BRA  READ_FIRST

;====================================================
; GET SECOND NUMBER (000-999)
;====================================================

GET_NUM2:
READ_SECOND:

            ; Read hundreds digit
            JSR  getchar
            JSR  putchar
            CMPB #'0'
            BLO  SECOND_INVALID
            CMPB #'9'
            BHI  SECOND_INVALID
            SUBB #'0'
            STAB HUNDREDS2

            ; Read tens digit
            JSR  getchar
            JSR  putchar
            CMPB #'0'
            BLO  SECOND_INVALID
            CMPB #'9'
            BHI  SECOND_INVALID
            SUBB #'0'
            STAB TENS2

            ; Read ones digit
            JSR  getchar
            JSR  putchar
            CMPB #'0'
            BLO  SECOND_INVALID
            CMPB #'9'
            BHI  SECOND_INVALID
            SUBB #'0'
            STAB ONES2

            ; Convert hundreds * 100
            LDAA HUNDREDS2
            LDAB #100
            MUL
            STD  TEMP_RESULT

            ; Convert tens * 10
            LDAA TENS2
            LDAB #10
            MUL
            ADDD TEMP_RESULT
            STD  TEMP_RESULT

            ; Add ones digit
            CLRA
            LDAB ONES2
            ADDD TEMP_RESULT
            STD  NUM2

            RTS

SECOND_INVALID:
            LDD  #INVALID_NUM_MSG
            JSR  printf
            LDD  #NUM2_PROMPT
            JSR  printf
            BRA  READ_SECOND

;====================================================
; GET OPERATION
;====================================================

GET_OPERATION:
            JSR  getchar
            JSR  putchar
            RTS

;====================================================
; ADDITION
;====================================================

ADD_NUM:
            CLR  NEGATIVE_FLAG

            LDD  NUM1
            ADDD NUM2
            STD  RESULT

            RTS

;====================================================
; SUBTRACTION
;====================================================

SUB_NUM:
            CLR  NEGATIVE_FLAG

            LDD  NUM1
            CPD  NUM2
            BHS  SUB_POSITIVE

            ; NUM1 is smaller, so result is negative
            LDAA #1
            STAA NEGATIVE_FLAG

            LDD  NUM2
            SUBD NUM1
            BRA  SUB_STORE

SUB_POSITIVE:
            LDD  NUM1
            SUBD NUM2

SUB_STORE:
            STD  RESULT

            RTS


;====================================================
; MULTIPLICATION
; Purpose: Multiply two 16-bit numbers.
; Inputs: NUM1 and NUM2
; Output: 32-bit result
;====================================================

MUL_NUM:
            CLR  NEGATIVE_FLAG

            LDD  NUM1
            LDY  NUM2

            EMUL

            STY  MUL_RESULT
            STD  MUL_RESULT+2

            STD  RESULT

            RTS

;====================================================
; DIVISION
; Purpose: Divide two 16-bit numbers.
; Inputs: NUM1 and NUM2
; Outputs: Quotient and remainder
;====================================================

DIV_NUM:
            CLR  NEGATIVE_FLAG

            LDX  NUM2       ; Load divisor into X
            LDD  NUM1       ; Load dividend into D

            IDIV             ; D / X

            STX  QUOTIENT   ; Store quotient
            STD  REMAINDER  ; Store remainder

            STX  RESULT     ; Store quotient for display

            RTS
;====================================================
; DISPLAY RESULT
;====================================================

DISPLAY_RESULT:
            LDD  #RESULT_MSG
            JSR  printf
            
            LDAA OPERATION
            CMPA #'*'
            BEQ  DISPLAY_MUL

            TST  NEGATIVE_FLAG
            BEQ  DISPLAY_POSITIVE

            LDAB #'-'
            JSR  putchar

DISPLAY_POSITIVE:
            LDD  RESULT
            STD  TEMP_RESULT

            CLR  DIGIT_COUNT

CONVERT_LOOP:
            LDD  TEMP_RESULT
            LDX  #10
            IDIV

            ADDB #'0'
            PSHB
            INC  DIGIT_COUNT

            STX  TEMP_RESULT
            CPX  #0
            BNE  CONVERT_LOOP

PRINT_LOOP:
            PULB
            JSR  putchar
            DEC  DIGIT_COUNT
            BNE  PRINT_LOOP

            LDAA OPERATION
            CMPA #'/'
            BNE  RESULT_DONE

            LDD  #REMAINDER_MSG
            JSR  printf

            LDD  REMAINDER
            STD  TEMP_RESULT

            CLR  DIGIT_COUNT

REM_CONVERT:
            LDD  TEMP_RESULT
            LDX  #10
            IDIV

            ADDB #'0'
            PSHB
            INC  DIGIT_COUNT

            STX  TEMP_RESULT
            CPX  #0
            BNE  REM_CONVERT
REM_PRINT:
            PULB
            JSR  putchar
            DEC  DIGIT_COUNT
            BNE  REM_PRINT

RESULT_DONE:
            RTS

;====================================================
; DISPLAY 32-BIT MULTIPLICATION RESULT
;====================================================

DISPLAY_MUL:

            ; Copy multiplication result into work area
            LDD  MUL_RESULT
            STD  MUL_WORK

            LDD  MUL_RESULT+2
            STD  MUL_WORK+2

            CLR  DIGIT_COUNT

MUL_CONVERT:

            CLR  MUL_REMAINDER

            ; Divide first byte by 10
            LDAA MUL_REMAINDER
            LDAB MUL_WORK
            LDX  #10
            IDIV
            STAB MUL_REMAINDER
            TFR  X,D
            STAB MUL_WORK

            ; Divide second byte by 10
            LDAA MUL_REMAINDER
            LDAB MUL_WORK+1
            LDX  #10
            IDIV
            STAB MUL_REMAINDER
            TFR  X,D
            STAB MUL_WORK+1

            ; Divide third byte by 10
            LDAA MUL_REMAINDER
            LDAB MUL_WORK+2
            LDX  #10
            IDIV
            STAB MUL_REMAINDER
            TFR  X,D
            STAB MUL_WORK+2

            ; Divide fourth byte by 10
            LDAA MUL_REMAINDER
            LDAB MUL_WORK+3
            LDX  #10
            IDIV
            STAB MUL_REMAINDER
            TFR  X,D
            STAB MUL_WORK+3

            ; Save decimal digit
            LDAB MUL_REMAINDER
            ADDB #'0'
            PSHB
            INC  DIGIT_COUNT

            ; Check whether quotient is zero
            LDD  MUL_WORK
            BNE  MUL_CONVERT

            LDD  MUL_WORK+2
            BNE  MUL_CONVERT

MUL_PRINT:

            PULB
            JSR  putchar

            DEC  DIGIT_COUNT
            BNE  MUL_PRINT

            RTS
;====================================================
; INTERRUPT VECTOR
;====================================================
            ORG Vreset
            DC.W Entry

;================ END PROGRAM ======================
