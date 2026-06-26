      *****************************************************************
      * INCRATES - RESIDUAL / RATE LOOKUP TABLES                      *
      * STATIC RATE TABLES USED BY THE SUBVENTION CALCULATORS.        *
      * RESIDUAL PERCENT BY TERM BUCKET; BASE MONEY FACTOR.           *
      *****************************************************************
       01  WS-RATE-TABLES.
           05  WS-RESIDUAL-TAB.
               10  FILLER          PIC X(09) VALUE '024062500'.
               10  FILLER          PIC X(09) VALUE '036055000'.
               10  FILLER          PIC X(09) VALUE '039052000'.
               10  FILLER          PIC X(09) VALUE '048047500'.
               10  FILLER          PIC X(09) VALUE '060041000'.
           05  WS-RESIDUAL-R REDEFINES WS-RESIDUAL-TAB
                               OCCURS 5 TIMES INDEXED BY RT-IDX.
               10  RT-TERM         PIC 9(03).
               10  RT-RESID-PCT    PIC 9(03)V9(03).
           05  WS-BASE-MF          PIC 9V9(5) VALUE 0.00125.
           05  WS-STD-APR          PIC 9(2)V9(4) VALUE 07.9000.
