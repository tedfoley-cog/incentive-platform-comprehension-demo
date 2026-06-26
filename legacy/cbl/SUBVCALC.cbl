       IDENTIFICATION DIVISION.
       PROGRAM-ID. SUBVCALC.
      *****************************************************************
      * SUBVCALC - APR / LEASE SUBVENTION COST CALCULATOR             *
      * CALLED BY INCQUOT0 AND SETLBTCH. COMPUTES THE OEM COST OF     *
      * BUYING DOWN THE CUSTOMER RATE (APR PROGRAMS) AND THE LEASE    *
      * RESIDUAL (LEASE PROGRAMS). RESIDUAL PERCENTS COME FROM THE    *
      * STATIC INCRATES TABLE.                                        *
      *****************************************************************
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY INCRATES.
       01  WS-WORK.
           05  WS-RATE-DELTA       PIC S9(2)V9(4) COMP-3 VALUE ZERO.
           05  WS-RESID-PCT        PIC S9(3)V9(3) COMP-3 VALUE ZERO.
           05  WS-FOUND-SW         PIC X(01) VALUE 'N'.
       LINKAGE SECTION.
       01  SBV-PARM.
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
       PROCEDURE DIVISION USING SBV-PARM.
       0000-MAIN.
           MOVE ZERO TO SBV-APR SBV-COST SBV-RESID
           MOVE ZERO TO SBV-RC

           IF SBV-MSRP <= ZERO OR SBV-TERM = ZERO
               MOVE 16 TO SBV-RC
               GOBACK
           END-IF

           MOVE SBV-PGM-APR TO SBV-APR
           PERFORM 1000-APR-SUBV-COST

           IF SBV-PGM-TYPE = 'LS'
               PERFORM 2000-LEASE-RESIDUAL
           END-IF
           GOBACK.

       1000-APR-SUBV-COST.
      *    COST TO OEM = PRINCIPAL * RATE BUY-DOWN * TERM IN YEARS
           COMPUTE WS-RATE-DELTA = WS-STD-APR - SBV-PGM-APR
           IF WS-RATE-DELTA < ZERO
               MOVE ZERO TO WS-RATE-DELTA
           END-IF
           COMPUTE SBV-COST ROUNDED =
               SBV-MSRP * (WS-RATE-DELTA / 100) * (SBV-TERM / 12).

       2000-LEASE-RESIDUAL.
           MOVE 'N' TO WS-FOUND-SW
           SET RT-IDX TO 1
           SEARCH WS-RESIDUAL-R
               AT END
                   MOVE 16 TO SBV-RC
               WHEN RT-TERM (RT-IDX) = SBV-TERM
                   MOVE RT-RESID-PCT (RT-IDX) TO WS-RESID-PCT
                   MOVE 'Y' TO WS-FOUND-SW
           END-SEARCH
           IF WS-FOUND-SW = 'Y'
               COMPUTE SBV-RESID ROUNDED =
                   SBV-MSRP * (WS-RESID-PCT / 100)
           END-IF.
