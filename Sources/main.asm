
;*****************************************************************
;* Final Project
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

; Decimal division variables
DIVISOR       DS.W 1
DIV_REMAIN    DS.W 1

DECIMAL_1     DS.B 1
DECIMAL_2     DS.B 1
DECIMAL_3     DS.B 1
DECIMAL_4     DS.B 1
DECIMAL_5     DS.B 1

MUL_RESULT    DS.W 2    ; 32-bit multiplication result
MUL_WORK      DS.W 2    ; Temporary 32-bit conversion value
MUL_REMAINDER DS.B 1    ; Remainder during decimal conversion

INPUT_COUNT   DS.B 1    ; Number of digits entered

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

CALC_MSG:
        DC.B 13,10
        DC.B "Calculation: ",0

REMAINDER_MSG:
            DC.B " Remainder: ",0
            
QUOTIENT_MSG:
        DC.B 13,10
        DC.B "Integer Quotient: ",0

DIV_REMAINDER_MSG:
        DC.B 13,10
        DC.B "Integer Remainder: ",0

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
        LDD NUM2
        CPD #0
        BEQ DIV_ERROR

        JSR DIV_NUM
        JSR CALCULATE_DECIMALS
        JMP SHOW_RESULT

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
; GET FIRST NUMBER (1-3 DIGITS)
; Supports Enter and Backspace
;====================================================

GET_NUM1:
        CLR HUNDREDS1
        CLR TENS1
        CLR ONES1
        CLR INPUT_COUNT

READ_FIRST:
        JSR getchar

        ; Check for Enter
        CMPB #13
        BEQ FIRST_ENTER
        CMPB #10
        BEQ FIRST_ENTER

        ; Check for Backspace
        CMPB #8
        BEQ FIRST_BACKSPACE
        CMPB #127
        BEQ FIRST_BACKSPACE

        ; Check for valid digit
        CMPB #'0'
        BLO READ_FIRST
        CMPB #'9'
        BHI READ_FIRST

        ; Maximum 3 digits
        LDAA INPUT_COUNT
        CMPA #3
        BHS READ_FIRST

        ; Display digit
        JSR putchar

        ; Convert ASCII to number
        SUBB #'0'

        LDAA INPUT_COUNT
        CMPA #0
        BEQ FIRST_STORE_H
        CMPA #1
        BEQ FIRST_STORE_T

        STAB ONES1
        BRA FIRST_NEXT

FIRST_STORE_H:
        STAB HUNDREDS1
        BRA FIRST_NEXT

FIRST_STORE_T:
        STAB TENS1

FIRST_NEXT:
        INC INPUT_COUNT
        BRA READ_FIRST

;--------------------------------
; BACKSPACE
;--------------------------------

FIRST_BACKSPACE:
        TST INPUT_COUNT
        BEQ READ_FIRST

        DEC INPUT_COUNT

        LDAB #8
        JSR putchar
        LDAB #' '
        JSR putchar
        LDAB #8
        JSR putchar

        LDAA INPUT_COUNT
        CMPA #0
        BEQ FIRST_CLEAR_H
        CMPA #1
        BEQ FIRST_CLEAR_T

        CLR ONES1
        BRA READ_FIRST

FIRST_CLEAR_H:
        CLR HUNDREDS1
        BRA READ_FIRST

FIRST_CLEAR_T:
        CLR TENS1
        BRA READ_FIRST

;--------------------------------
; ENTER: CONVERT TO NUMBER
;--------------------------------

FIRST_ENTER:
        TST INPUT_COUNT
        BEQ READ_FIRST

        LDAA INPUT_COUNT
        CMPA #1
        BEQ FIRST_ONE_DIGIT
        CMPA #2
        BEQ FIRST_TWO_DIGITS

        ; Three digits
        LDAA HUNDREDS1
        LDAB #100
        MUL
        STD TEMP_RESULT

        LDAA TENS1
        LDAB #10
        MUL
        ADDD TEMP_RESULT
        STD TEMP_RESULT

        CLRA
        LDAB ONES1
        ADDD TEMP_RESULT
        STD NUM1
        RTS

FIRST_ONE_DIGIT:
        CLRA
        LDAB HUNDREDS1
        STD NUM1
        RTS

FIRST_TWO_DIGITS:
        LDAA HUNDREDS1
        LDAB #10
        MUL
        STD TEMP_RESULT

        CLRA
        LDAB TENS1
        ADDD TEMP_RESULT
        STD NUM1
        RTS


;====================================================
; GET SECOND NUMBER (1-3 DIGITS)
; Supports Enter and Backspace
;====================================================

GET_NUM2:
        CLR HUNDREDS2
        CLR TENS2
        CLR ONES2
        CLR INPUT_COUNT

READ_SECOND:
        JSR getchar

        ; Check for Enter
        CMPB #13
        BEQ SECOND_ENTER
        CMPB #10
        BEQ SECOND_ENTER

        ; Check for Backspace
        CMPB #8
        BEQ SECOND_BACKSPACE
        CMPB #127
        BEQ SECOND_BACKSPACE

        ; Check for valid digit
        CMPB #'0'
        BLO READ_SECOND
        CMPB #'9'
        BHI READ_SECOND

        ; Maximum 3 digits
        LDAA INPUT_COUNT
        CMPA #3
        BHS READ_SECOND

        ; Display digit
        JSR putchar

        ; Convert ASCII to number
        SUBB #'0'

        LDAA INPUT_COUNT
        CMPA #0
        BEQ SECOND_STORE_H
        CMPA #1
        BEQ SECOND_STORE_T

        STAB ONES2
        BRA SECOND_NEXT

SECOND_STORE_H:
        STAB HUNDREDS2
        BRA SECOND_NEXT

SECOND_STORE_T:
        STAB TENS2

SECOND_NEXT:
        INC INPUT_COUNT
        BRA READ_SECOND

;--------------------------------
; BACKSPACE
;--------------------------------

SECOND_BACKSPACE:
        TST INPUT_COUNT
        BEQ READ_SECOND

        DEC INPUT_COUNT

        LDAB #8
        JSR putchar
        LDAB #' '
        JSR putchar
        LDAB #8
        JSR putchar

        LDAA INPUT_COUNT
        CMPA #0
        BEQ SECOND_CLEAR_H
        CMPA #1
        BEQ SECOND_CLEAR_T

        CLR ONES2
        BRA READ_SECOND

SECOND_CLEAR_H:
        CLR HUNDREDS2
        BRA READ_SECOND

SECOND_CLEAR_T:
        CLR TENS2
        BRA READ_SECOND

;--------------------------------
; ENTER: CONVERT TO NUMBER
;--------------------------------

SECOND_ENTER:
        TST INPUT_COUNT
        BEQ READ_SECOND

        LDAA INPUT_COUNT
        CMPA #1
        BEQ SECOND_ONE_DIGIT
        CMPA #2
        BEQ SECOND_TWO_DIGITS

        ; Three digits
        LDAA HUNDREDS2
        LDAB #100
        MUL
        STD TEMP_RESULT

        LDAA TENS2
        LDAB #10
        MUL
        ADDD TEMP_RESULT
        STD TEMP_RESULT

        CLRA
        LDAB ONES2
        ADDD TEMP_RESULT
        STD NUM2
        RTS

SECOND_ONE_DIGIT:
        CLRA
        LDAB HUNDREDS2
        STD NUM2
        RTS

SECOND_TWO_DIGITS:
        LDAA HUNDREDS2
        LDAB #10
        MUL
        STD TEMP_RESULT

        CLRA
        LDAB TENS2
        ADDD TEMP_RESULT
        STD NUM2
        RTS



;====================================================
; GET OPERATION
; Supports Enter and Backspace
;====================================================

GET_OPERATION:
        CLR OPERATION

READ_OPERATION:
        JSR getchar

        ; Check for Enter
        CMPB #13
        BEQ OP_ENTER
        CMPB #10
        BEQ OP_ENTER

        ; Check for Backspace
        CMPB #8
        BEQ OP_BACKSPACE
        CMPB #127
        BEQ OP_BACKSPACE

        ; Check for valid operation
        CMPB #'+'
        BEQ OP_VALID

        CMPB #'-'
        BEQ OP_VALID

        CMPB #'*'
        BEQ OP_VALID

        CMPB #'/'
        BEQ OP_VALID

        ; Ignore invalid characters
        BRA READ_OPERATION

OP_VALID:
        ; Only allow one operation
        TST OPERATION
        BNE READ_OPERATION

        STAB OPERATION
        JSR putchar
        BRA READ_OPERATION

OP_BACKSPACE:
        ; Nothing to erase
        TST OPERATION
        BEQ READ_OPERATION

        CLR OPERATION

        ; Erase character from terminal
        LDAB #8
        JSR putchar
        LDAB #' '
        JSR putchar
        LDAB #8
        JSR putchar

        BRA READ_OPERATION

OP_ENTER:
        ; Require an operation
        TST OPERATION
        BEQ READ_OPERATION

        LDAB OPERATION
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
        CLR NEGATIVE_FLAG

        LDX NUM2
        STX DIVISOR

        LDD NUM1

        IDIV

        STX QUOTIENT
        STD REMAINDER

        STX RESULT

        RTS
 
;====================================================
; CALCULATE FOUR DECIMAL PLACES
;====================================================

CALCULATE_DECIMALS:

        ; Start with the original division remainder
        LDD REMAINDER
        STD DIV_REMAIN

        ;--------------------------------
        ; DECIMAL DIGIT 1
        ;--------------------------------

        LDD DIV_REMAIN
        ASLD
        STD TEMP_RESULT
        ASLD
        ASLD
        ADDD TEMP_RESULT

        LDX DIVISOR
        IDIV

        STD DIV_REMAIN
        STX TEMP_RESULT
        LDAA TEMP_RESULT+1
        STAA DECIMAL_1

        ;--------------------------------
        ; DECIMAL DIGIT 2
        ;--------------------------------

        LDD DIV_REMAIN
        ASLD
        STD TEMP_RESULT
        ASLD
        ASLD
        ADDD TEMP_RESULT

        LDX DIVISOR
        IDIV

        STD DIV_REMAIN
        STX TEMP_RESULT
        LDAA TEMP_RESULT+1
        STAA DECIMAL_2

        ;--------------------------------
        ; DECIMAL DIGIT 3
        ;--------------------------------

        LDD DIV_REMAIN
        ASLD
        STD TEMP_RESULT
        ASLD
        ASLD
        ADDD TEMP_RESULT

        LDX DIVISOR
        IDIV

        STD DIV_REMAIN
        STX TEMP_RESULT
        LDAA TEMP_RESULT+1
        STAA DECIMAL_3

        ;--------------------------------
        ; DECIMAL DIGIT 4
        ;--------------------------------

        LDD DIV_REMAIN
        ASLD
        STD TEMP_RESULT
        ASLD
        ASLD
        ADDD TEMP_RESULT

        LDX DIVISOR
        IDIV

        STD DIV_REMAIN
        STX TEMP_RESULT
        LDAA TEMP_RESULT+1
        STAA DECIMAL_4

        ;--------------------------------
        ; DECIMAL DIGIT 5 (ROUNDING)
        ;--------------------------------

        LDD DIV_REMAIN
        ASLD
        STD TEMP_RESULT
        ASLD
        ASLD
        ADDD TEMP_RESULT

        LDX DIVISOR
        IDIV

        STX TEMP_RESULT
        LDAA TEMP_RESULT+1
        STAA DECIMAL_5

        ;--------------------------------
        ; ROUND TO FOUR DECIMAL PLACES
        ;--------------------------------

        LDAA DECIMAL_5
        CMPA #5
        BLO DECIMAL_DONE

        ; Round fourth digit upward
        INC DECIMAL_4

        LDAA DECIMAL_4
        CMPA #10
        BLO DECIMAL_DONE

        ; Carry into third digit
        CLR DECIMAL_4
        INC DECIMAL_3

        LDAA DECIMAL_3
        CMPA #10
        BLO DECIMAL_DONE

        ; Carry into second digit
        CLR DECIMAL_3
        INC DECIMAL_2

        LDAA DECIMAL_2
        CMPA #10
        BLO DECIMAL_DONE

        ; Carry into first digit
        CLR DECIMAL_2
        INC DECIMAL_1

        LDAA DECIMAL_1
        CMPA #10
        BLO DECIMAL_DONE

        ; Carry into whole number
        CLR DECIMAL_1
        LDD RESULT
        ADDD #1
        STD RESULT

DECIMAL_DONE:
        RTS

;====================================================
; DISPLAY COMPLETE CALCULATION
;====================================================

DISPLAY_RESULT:

        ; Print calculation heading
        LDD #CALC_MSG
        JSR printf

        ; Print first number
        LDD NUM1
        JSR DISPLAY_UNSIGNED

        ; Print spaces around operator
        LDAB #' '
        JSR putchar

        ; Print operation
        LDAB OPERATION
        JSR putchar

        LDAB #' '
        JSR putchar

        ; Print second number
        LDD NUM2
        JSR DISPLAY_UNSIGNED

        ; Print equals sign
        LDAB #' '
        JSR putchar

        LDAB #'='
        JSR putchar

        LDAB #' '
        JSR putchar

        ; Check for multiplication
        LDAA OPERATION
        CMPA #'*'
        BEQ DISPLAY_MUL_RESULT
        
        ; Check for division
        LDAA OPERATION
        CMPA #'/'
        BEQ DISPLAY_DIV_RESULT

        ; Check for negative result
        TST NEGATIVE_FLAG
        BEQ DISPLAY_NORMAL_RESULT

        LDAB #'-'
        JSR putchar

DISPLAY_NORMAL_RESULT:

        ; Print result
        LDD RESULT
        JSR DISPLAY_UNSIGNED

        ; Check whether division was selected
        LDAA OPERATION
        CMPA #'/'
        BNE DISPLAY_DONE

        ; Print remainder label
        LDD #REMAINDER_MSG
        JSR printf

        ; Print remainder
        LDD REMAINDER
        JSR DISPLAY_UNSIGNED

DISPLAY_DONE:
        RTS

DISPLAY_MUL_RESULT:
        JSR DISPLAY_MUL
        RTS
        
;====================================================
; DISPLAY DIVISION RESULT
;====================================================

DISPLAY_DIV_RESULT:

        ; Display whole-number portion
        LDD RESULT
        JSR DISPLAY_UNSIGNED

        ; Display decimal point
        LDAB #'.'
        JSR putchar

        ; Display decimal digit 1
        LDAB DECIMAL_1
        ADDB #'0'
        JSR putchar

        ; Display decimal digit 2
        LDAB DECIMAL_2
        ADDB #'0'
        JSR putchar

        ; Display decimal digit 3
        LDAB DECIMAL_3
        ADDB #'0'
        JSR putchar

        ; Display decimal digit 4
        LDAB DECIMAL_4
        ADDB #'0'
        JSR putchar

        ; Display integer quotient
        LDD #QUOTIENT_MSG
        JSR printf

        LDD QUOTIENT
        JSR DISPLAY_UNSIGNED

        ; Display integer remainder
        LDD #DIV_REMAINDER_MSG
        JSR printf

        LDD REMAINDER
        JSR DISPLAY_UNSIGNED

        RTS


;====================================================
; DISPLAY UNSIGNED 16-BIT NUMBER IN DECIMAL
; Input: D
;====================================================

DISPLAY_UNSIGNED:

        STD TEMP_RESULT
        CLR DIGIT_COUNT

DISPLAY_NUM_CONVERT:

        LDD TEMP_RESULT
        LDX #10
        IDIV

        ADDB #'0'
        PSHB

        INC DIGIT_COUNT

        STX TEMP_RESULT

        CPX #0
        BNE DISPLAY_NUM_CONVERT

DISPLAY_NUM_PRINT:

        PULB
        JSR putchar

        DEC DIGIT_COUNT
        BNE DISPLAY_NUM_PRINT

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
