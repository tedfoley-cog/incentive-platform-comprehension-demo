       IDENTIFICATION DIVISION.
       PROGRAM-ID. RBCALC00.
      *****************************************************************
      * RBCALC00 - CUSTOMER CASH / REBATE CALCULATOR                  *
      * CALLED BY INCQUOT0 (ONLINE) AND SETLBTCH (BATCH).             *
      * COMPUTES CUSTOMER CASH, DEALER CASH AND LOYALTY BONUS FOR A   *
      * SINGLE DEAL AFTER ELIGIBILITY HAS BEEN CONFIRMED.             *
      * NOTE - REGIONAL UPLIFTS AND CAPS ARE HARD CODED HERE; THEY    *
      * USED TO LIVE IN A TABLE BUT WERE INLINED IN THE 2014 RELEASE. *
      *****************************************************************
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-WORK.
           05  WS-CAP-AMT          PIC S9(7)V99 COMP-3 VALUE ZERO.
           05  WS-REGION-UPLIFT    PIC S9(5)V99 COMP-3 VALUE ZERO.
           05  WS-DLR-CASH         PIC S9(7)V99 COMP-3 VALUE ZERO.
       LINKAGE SECTION.
       01  RBC-PARM.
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
       PROCEDURE DIVISION USING RBC-PARM.
       0000-MAIN.
           MOVE ZERO TO RBC-CUST-CASH
                        RBC-DEALER-CASH
                        RBC-BONUS-CASH
                        RBC-TOTAL
           MOVE ZERO TO RBC-RC

           IF RBC-MSRP <= ZERO OR RBC-BASE-CASH < ZERO
               MOVE 16 TO RBC-RC
               GOBACK
           END-IF

           MOVE RBC-BASE-CASH TO RBC-CUST-CASH
           PERFORM 1000-REGION-UPLIFT
           PERFORM 2000-LOYALTY-BONUS
           PERFORM 3000-DEALER-CASH
           PERFORM 4000-APPLY-CAP

           COMPUTE RBC-TOTAL =
               RBC-CUST-CASH + RBC-BONUS-CASH + RBC-DEALER-CASH
           GOBACK.

       1000-REGION-UPLIFT.
      *    LEGACY MAGIC NUMBERS - WEST AND NORTHEAST GET A BUMP
           MOVE ZERO TO WS-REGION-UPLIFT
           EVALUATE RBC-REGION-CD
               WHEN 'WST'
                   MOVE 250.00 TO WS-REGION-UPLIFT
               WHEN 'NE '
                   MOVE 150.00 TO WS-REGION-UPLIFT
               WHEN 'SE '
                   MOVE 100.00 TO WS-REGION-UPLIFT
               WHEN OTHER
                   MOVE ZERO TO WS-REGION-UPLIFT
           END-EVALUATE
           ADD WS-REGION-UPLIFT TO RBC-CUST-CASH.

       2000-LOYALTY-BONUS.
           IF RBC-LOYALTY-FL = 'Y'
               MOVE 500.00 TO RBC-BONUS-CASH
           ELSE
               MOVE ZERO TO RBC-BONUS-CASH
           END-IF.

       3000-DEALER-CASH.
      *    DEALER PARTICIPATION IS A PERCENT OF MSRP
           COMPUTE WS-DLR-CASH ROUNDED =
               RBC-MSRP * (RBC-DEALER-PART / 100)
           MOVE WS-DLR-CASH TO RBC-DEALER-CASH.

       4000-APPLY-CAP.
      *    COMPLIANCE CAP - CUSTOMER CASH MAY NOT EXCEED 15% OF MSRP
           COMPUTE WS-CAP-AMT ROUNDED = RBC-MSRP * 0.15
           IF RBC-CUST-CASH > WS-CAP-AMT
               MOVE WS-CAP-AMT TO RBC-CUST-CASH
               MOVE 4 TO RBC-RC
           END-IF
      *    FLEET CUSTOMERS DO NOT GET LOYALTY BONUS
           IF RBC-CUST-TYPE = 'FL'
               MOVE ZERO TO RBC-BONUS-CASH
           END-IF.
