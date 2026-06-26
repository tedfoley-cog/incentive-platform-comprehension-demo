       IDENTIFICATION DIVISION.
       PROGRAM-ID. DLRPAYF0.
      *****************************************************************
      * DLRPAYF0 - DEALER PAYMENT FILE EXTRACT                       *
      * READS SETTLED DEALS AND WRITES THE FIXED 120-BYTE PAYMENT    *
      * EXTRACT (PAYEXTR) CONSUMED BY THE DEALER PAYMENT SYSTEM.     *
      * ALSO RUN STANDALONE BY JOB DLRPAYEX.                         *
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PAY-FILE ASSIGN TO PAYOUT
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  PAY-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 120 CHARACTERS.
       COPY PAYEXTR.
       WORKING-STORAGE SECTION.
       01  WS-PROG-ID          PIC X(08) VALUE 'DLRPAYF0'.
       01  WS-EOF-SW           PIC X(01) VALUE 'N'.
           EXEC SQL INCLUDE DEALREC END-EXEC.
           EXEC SQL INCLUDE SQLCA   END-EXEC.
           EXEC SQL DECLARE PAYDEAL CURSOR FOR
               SELECT DEAL_ID, DEALER_CD, REGION_CD,
                      DEALER_CASH, PGM_CD_1
                 FROM OEMINC.DEAL_CAPTURE
                WHERE SETTLE_STAT = 'S'
           END-EXEC.
       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN OUTPUT PAY-FILE
           MOVE 'H1' TO PE-REC-TYPE
           WRITE PAYMENT-EXTRACT-REC
           EXEC SQL OPEN PAYDEAL END-EXEC
           PERFORM UNTIL WS-EOF-SW = 'Y'
               EXEC SQL
                   FETCH PAYDEAL
                    INTO :DL-DEAL-ID, :DL-DEALER-CD, :DL-REGION-CD,
                         :DL-DEALER-CASH, :DL-PGM-CD-1
               END-EXEC
               IF SQLCODE = 100
                   MOVE 'Y' TO WS-EOF-SW
               ELSE
                   PERFORM 1000-WRITE-DETAIL
               END-IF
           END-PERFORM
           EXEC SQL CLOSE PAYDEAL END-EXEC
           MOVE 'T1' TO PE-REC-TYPE
           WRITE PAYMENT-EXTRACT-REC
           CLOSE PAY-FILE
           STOP RUN.

       1000-WRITE-DETAIL.
           MOVE 'D1'          TO PE-REC-TYPE
           MOVE DL-DEALER-CD  TO PE-DEALER-CD
           MOVE DL-REGION-CD  TO PE-REGION-CD
           MOVE DL-DEAL-ID    TO PE-DEAL-ID
           MOVE 'DC'          TO PE-PAY-TYPE
           MOVE DL-DEALER-CASH TO PE-PAY-AMT
           MOVE DL-PGM-CD-1   TO PE-PGM-CD
           WRITE PAYMENT-EXTRACT-REC.
