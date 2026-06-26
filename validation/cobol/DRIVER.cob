       IDENTIFICATION DIVISION.
       PROGRAM-ID. DRIVER.
      *****************************************************************
      * DRIVER - BATCH HARNESS (NOT PART OF THE LEGACY ESTATE).      *
      * READS A FIXED-FORMAT SCENARIO FILE, CALLS THE LEGACY CALC    *
      * SUBPROGRAMS RBCALC00 AND SUBVCALC FOR EACH SCENARIO, AND     *
      * WRITES THEIR RAW OUTPUTS AS A BEHAVIORAL BASELINE. USED BY   *
      * THE LEGACY-VS-MODERNIZED EQUIVALENCE HARNESS.                *
      * INPUT  FILE NAME FROM ENV VAR SCENIN                         *
      * OUTPUT FILE NAME FROM ENV VAR SCENOUT                        *
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT SCEN-FILE ASSIGN TO WS-IN-NAME
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-FS-IN.
           SELECT OUT-FILE  ASSIGN TO WS-OUT-NAME
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-FS-OUT.
       DATA DIVISION.
       FILE SECTION.
       FD  SCEN-FILE.
       01  SCEN-REC.
           05  SC-DEAL-ID      PIC X(12).
           05  SC-MODEL-YR     PIC 9(04).
           05  SC-REGION-CD    PIC X(03).
           05  SC-CUST-TYPE    PIC X(02).
           05  SC-PGM-TYPE     PIC X(02).
           05  SC-MSRP         PIC 9(7)V99.
           05  SC-BASE-CASH    PIC 9(7)V99.
           05  SC-DLR-PART     PIC 9(3)V99.
           05  SC-PGM-APR      PIC 9(2)V9(4).
           05  SC-TERM         PIC 9(03).
           05  SC-LOYALTY      PIC X(01).
           05  FILLER          PIC X(24).
       FD  OUT-FILE.
       01  OUT-REC.
           05  O-DEAL-ID       PIC X(12).
           05  O-CUST-CASH     PIC S9(7)V99 SIGN LEADING SEPARATE.
           05  O-DLR-CASH      PIC S9(7)V99 SIGN LEADING SEPARATE.
           05  O-BONUS         PIC S9(7)V99 SIGN LEADING SEPARATE.
           05  O-TOTAL         PIC S9(7)V99 SIGN LEADING SEPARATE.
           05  O-SUBV-APR      PIC S9(2)V9(4) SIGN LEADING SEPARATE.
           05  O-SUBV-COST     PIC S9(7)V99 SIGN LEADING SEPARATE.
           05  O-RESID         PIC S9(7)V99 SIGN LEADING SEPARATE.
           05  O-RC            PIC S9(4) SIGN LEADING SEPARATE.
       WORKING-STORAGE SECTION.
       01  WS-NAMES.
           05  WS-IN-NAME      PIC X(256).
           05  WS-OUT-NAME     PIC X(256).
       01  WS-STATUS.
           05  WS-FS-IN        PIC X(02).
           05  WS-FS-OUT       PIC X(02).
           05  WS-EOF-SW       PIC X(01) VALUE 'N'.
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
       01  WS-SBV-PARM.
           05  SBV-IN.
               10  SBV-MSRP        PIC S9(7)V99 COMP-3.
               10  SBV-TERM        PIC 9(03).
               10  SBV-PGM-APR     PIC S9(2)V9(4) COMP-3.
               10  SBV-PGM-TYPE    PIC X(02).
           05  SBV-OUT.
               10  SBV-APR         PIC S9(2)V9(4) COMP-3.
               10  SBV-COST        PIC S9(7)V99 COMP-3.
               10  SBV-RESID       PIC S9(7)V99 COMP-3.
               10  SBV-RC          PIC S9(4) COMP.
       PROCEDURE DIVISION.
       0000-MAIN.
           ACCEPT WS-IN-NAME  FROM ENVIRONMENT "SCENIN"
           ACCEPT WS-OUT-NAME FROM ENVIRONMENT "SCENOUT"
           OPEN INPUT SCEN-FILE
           OPEN OUTPUT OUT-FILE
           PERFORM UNTIL WS-EOF-SW = 'Y'
               READ SCEN-FILE
                   AT END
                       MOVE 'Y' TO WS-EOF-SW
                   NOT AT END
                       PERFORM 1000-PROCESS-SCENARIO
               END-READ
           END-PERFORM
           CLOSE SCEN-FILE OUT-FILE
           STOP RUN.

       1000-PROCESS-SCENARIO.
           MOVE SC-MODEL-YR   TO RBC-MODEL-YR
           MOVE SC-REGION-CD  TO RBC-REGION-CD
           MOVE SC-CUST-TYPE  TO RBC-CUST-TYPE
           MOVE SC-MSRP       TO RBC-MSRP
           MOVE SC-BASE-CASH  TO RBC-BASE-CASH
           MOVE SC-DLR-PART   TO RBC-DEALER-PART
           MOVE SC-LOYALTY    TO RBC-LOYALTY-FL
           MOVE SC-TERM       TO RBC-TERM
           CALL "RBCALC00" USING WS-RBC-PARM

           MOVE SC-MSRP       TO SBV-MSRP
           MOVE SC-TERM       TO SBV-TERM
           MOVE SC-PGM-APR    TO SBV-PGM-APR
           MOVE SC-PGM-TYPE   TO SBV-PGM-TYPE
           CALL "SUBVCALC" USING WS-SBV-PARM

           MOVE SC-DEAL-ID    TO O-DEAL-ID
           MOVE RBC-CUST-CASH TO O-CUST-CASH
           MOVE RBC-DEALER-CASH TO O-DLR-CASH
           MOVE RBC-BONUS-CASH  TO O-BONUS
           MOVE RBC-TOTAL     TO O-TOTAL
           MOVE SBV-APR       TO O-SUBV-APR
           MOVE SBV-COST      TO O-SUBV-COST
           MOVE SBV-RESID     TO O-RESID
           MOVE RBC-RC        TO O-RC
           WRITE OUT-REC.
