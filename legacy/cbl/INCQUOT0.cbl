       IDENTIFICATION DIVISION.
       PROGRAM-ID. INCQUOT0.
      *****************************************************************
      * INCQUOT0 - ONLINE INCENTIVE QUOTE (CICS, PSEUDO-CONVERSATIONAL)
      * TRAN IQT0. ENTRY POINT FOR THE DEALER QUOTING SCREEN.        *
      * DRIVES ELIGIBILITY, CALLS THE CALCULATORS, AND HANDS OFF TO  *
      * DEAL CAPTURE. SEE MAP INCQT00.                               *
      *****************************************************************
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-PROG-ID          PIC X(08) VALUE 'INCQUOT0'.
       COPY ERRCODES.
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
       LINKAGE SECTION.
       COPY INCMCOMM.
       PROCEDURE DIVISION.
       0000-MAIN.
           EXEC CICS HANDLE CONDITION
                ERROR(9000-ERR)
           END-EXEC
           EXEC CICS RECEIVE MAP('INCQT00') MAPSET('INCQT00')
                INTO(INCENTIVE-COMMAREA)
           END-EXEC

           PERFORM 1000-CHECK-ELIGIBILITY
           IF RC-OK
               PERFORM 2000-CALC-INCENTIVES
               PERFORM 3000-CAPTURE-DEAL
           END-IF

           EXEC CICS SEND MAP('INCQT00') MAPSET('INCQT00')
                FROM(INCENTIVE-COMMAREA)
           END-EXEC
           EXEC CICS RETURN
                TRANSID('IQT0')
                COMMAREA(INCENTIVE-COMMAREA)
           END-EXEC.

       1000-CHECK-ELIGIBILITY.
           EXEC CICS LINK PROGRAM('ELIGCHK0')
                COMMAREA(INCENTIVE-COMMAREA)
           END-EXEC.

       2000-CALC-INCENTIVES.
           MOVE CM-MODEL-YR   TO RBC-MODEL-YR
           MOVE CM-REGION-CD  TO RBC-REGION-CD
           MOVE CM-CUST-TYPE  TO RBC-CUST-TYPE
           MOVE CM-MSRP       TO RBC-MSRP
           CALL 'RBCALC00' USING WS-RBC-PARM
           MOVE RBC-CUST-CASH   TO CM-CUST-CASH
           MOVE RBC-DEALER-CASH TO CM-DEALER-CASH
           CALL 'SUBVCALC' USING WS-RBC-PARM.

       3000-CAPTURE-DEAL.
           EXEC CICS XCTL PROGRAM('DEALCAP0')
                COMMAREA(INCENTIVE-COMMAREA)
           END-EXEC.

       9000-ERR.
           MOVE 20 TO WS-RETCODE
           EXEC CICS RETURN END-EXEC.
