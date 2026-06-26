       IDENTIFICATION DIVISION.
       PROGRAM-ID. CHRGBCK0.
      *****************************************************************
      * CHRGBCK0 - CHARGEBACK PROCESSOR                             *
      * REVERSES DEALER PAYMENTS FOR DEALS THAT UNWOUND AFTER        *
      * SETTLEMENT (RETURNED VEHICLE, FAILED FUNDING). FLIPS THE     *
      * SETTLE STATUS TO 'C' AND EMITS A NEGATIVE PAYMENT EXTRACT.   *
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CHG-FILE ASSIGN TO CHGOUT
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  CHG-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 120 CHARACTERS.
       COPY PAYEXTR.
       WORKING-STORAGE SECTION.
       01  WS-PROG-ID          PIC X(08) VALUE 'CHRGBCK0'.
       01  WS-EOF-SW           PIC X(01) VALUE 'N'.
       01  WS-NEG-AMT          PIC S9(9)V99 COMP-3.
           EXEC SQL INCLUDE DEALREC END-EXEC.
           EXEC SQL INCLUDE SQLCA   END-EXEC.
           EXEC SQL DECLARE CHGDEAL CURSOR FOR
               SELECT DEAL_ID, DEALER_CD, REGION_CD, DEALER_CASH
                 FROM OEMINC.DEAL_CAPTURE
                WHERE SETTLE_STAT = 'R'
           END-EXEC.
       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN OUTPUT CHG-FILE
           EXEC SQL OPEN CHGDEAL END-EXEC
           PERFORM UNTIL WS-EOF-SW = 'Y'
               EXEC SQL
                   FETCH CHGDEAL
                    INTO :DL-DEAL-ID, :DL-DEALER-CD,
                         :DL-REGION-CD, :DL-DEALER-CASH
               END-EXEC
               IF SQLCODE = 100
                   MOVE 'Y' TO WS-EOF-SW
               ELSE
                   PERFORM 1000-REVERSE
               END-IF
           END-PERFORM
           EXEC SQL CLOSE CHGDEAL END-EXEC
           CLOSE CHG-FILE
           STOP RUN.

       1000-REVERSE.
           COMPUTE WS-NEG-AMT = DL-DEALER-CASH * -1
           MOVE 'D1'         TO PE-REC-TYPE
           MOVE DL-DEALER-CD TO PE-DEALER-CD
           MOVE DL-REGION-CD TO PE-REGION-CD
           MOVE DL-DEAL-ID   TO PE-DEAL-ID
           MOVE 'CB'         TO PE-PAY-TYPE
           MOVE WS-NEG-AMT   TO PE-PAY-AMT
           WRITE PAYMENT-EXTRACT-REC
           EXEC SQL
               UPDATE OEMINC.DEAL_CAPTURE
                  SET SETTLE_STAT = 'C'
                WHERE DEAL_ID = :DL-DEAL-ID
           END-EXEC.
