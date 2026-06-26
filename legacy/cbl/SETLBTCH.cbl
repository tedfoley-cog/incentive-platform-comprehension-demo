       IDENTIFICATION DIVISION.
       PROGRAM-ID. SETLBTCH.
      *****************************************************************
      * SETLBTCH - NIGHTLY SETTLEMENT BATCH DRIVER                   *
      * STEP EXEC FROM JOB SETLNGHT. CURSORS OPEN DEALS, RECOMPUTES  *
      * INCENTIVES TO CATCH MID-DAY PROGRAM CHANGES, MARKS THEM      *
      * SETTLED, THEN DRIVES THE PAYMENT, GL AND CHARGEBACK STEPS.   *
      *****************************************************************
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-PROG-ID          PIC X(08) VALUE 'SETLBTCH'.
       01  WS-EOF-SW           PIC X(01) VALUE 'N'.
       01  WS-RBC-PARM.
           05  RBC-IN.
               10  RBC-MODEL-YR    PIC 9(04).
               10  RBC-REGION-CD   PIC X(03).
               10  RBC-CUST-TYPE   PIC X(02).
               10  RBC-MSRP        PIC S9(7)V99 COMP-3.
               10  RBC-BASE-CASH   PIC S9(7)V99 COMP-3.
               10  RBC-DEALER-PART PIC S9(3)V99 COMP-3.
               10  RBC-LOYALTY-FL  PIC X(01).
               10  RBC-TERM        PIC 9(03).
           05  RBC-OUT.
               10  RBC-CUST-CASH   PIC S9(7)V99 COMP-3.
               10  RBC-DEALER-CASH PIC S9(7)V99 COMP-3.
               10  RBC-BONUS-CASH  PIC S9(7)V99 COMP-3.
               10  RBC-TOTAL       PIC S9(7)V99 COMP-3.
               10  RBC-RC          PIC S9(4) COMP.
       COPY ERRCODES.
           EXEC SQL INCLUDE DEALREC END-EXEC.
           EXEC SQL INCLUDE SQLCA   END-EXEC.
           EXEC SQL DECLARE OPENDEAL CURSOR FOR
               SELECT DEAL_ID, VIN, DEALER_CD, REGION_CD, MODEL_YR,
                      CUST_TYPE, MSRP, CUST_CASH, SUBV_APR,
                      DEALER_CASH, TOTAL_INCENTIVE, SETTLE_STAT
                 FROM OEMINC.DEAL_CAPTURE
                WHERE SETTLE_STAT = 'O'
           END-EXEC.
       PROCEDURE DIVISION.
       0000-MAIN.
           EXEC SQL OPEN OPENDEAL END-EXEC
           PERFORM UNTIL WS-EOF-SW = 'Y'
               EXEC SQL
                   FETCH OPENDEAL
                    INTO :DL-DEAL-ID, :DL-VIN, :DL-DEALER-CD,
                         :DL-REGION-CD, :DL-MODEL-YR, :DL-CUST-TYPE,
                         :DL-MSRP, :DL-CUST-CASH, :DL-SUBV-APR,
                         :DL-DEALER-CASH, :DL-TOTAL-INCENTIVE,
                         :DL-SETTLE-STAT
               END-EXEC
               IF SQLCODE = 100
                   MOVE 'Y' TO WS-EOF-SW
               ELSE
                   PERFORM 1000-SETTLE-DEAL
               END-IF
           END-PERFORM
           EXEC SQL CLOSE OPENDEAL END-EXEC
           CALL 'DLRPAYF0'
           CALL 'GLFEED00'
           CALL 'CHRGBCK0'
           STOP RUN.

       1000-SETTLE-DEAL.
           MOVE DL-MODEL-YR  TO RBC-MODEL-YR
           MOVE DL-REGION-CD TO RBC-REGION-CD
           MOVE DL-CUST-TYPE TO RBC-CUST-TYPE
           MOVE DL-MSRP      TO RBC-MSRP
           MOVE DL-CUST-CASH TO RBC-BASE-CASH
           CALL 'RBCALC00' USING WS-RBC-PARM
           MOVE RBC-TOTAL TO DL-TOTAL-INCENTIVE
           EXEC SQL
               UPDATE OEMINC.DEAL_CAPTURE
                  SET SETTLE_STAT = 'S',
                      TOTAL_INCENTIVE = :DL-TOTAL-INCENTIVE
                WHERE DEAL_ID = :DL-DEAL-ID
           END-EXEC.
