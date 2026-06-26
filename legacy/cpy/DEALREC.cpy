      *****************************************************************
      * DEALREC - DCLGEN FOR TABLE OEMINC.DEAL_CAPTURE                *
      * ONE ROW PER QUOTED / BOOKED DEAL. WRITTEN BY DEALCAP0,        *
      * READ BY THE NIGHTLY SETTLEMENT CHAIN.                         *
      *****************************************************************
       01  DCL-DEAL-CAPTURE.
           10  DL-DEAL-ID          PIC X(12).
           10  DL-VIN              PIC X(17).
           10  DL-DEALER-CD        PIC X(06).
           10  DL-REGION-CD        PIC X(03).
           10  DL-MODEL-YR         PIC S9(04) COMP.
           10  DL-MODEL-CD         PIC X(05).
           10  DL-CUST-TYPE        PIC X(02).
           10  DL-BOOK-DT          PIC X(10).
           10  DL-MSRP             PIC S9(7)V99 COMP-3.
           10  DL-CUST-CASH        PIC S9(7)V99 COMP-3.
           10  DL-SUBV-APR         PIC S9(2)V9(4) COMP-3.
           10  DL-SUBV-COST        PIC S9(7)V99 COMP-3.
           10  DL-DEALER-CASH      PIC S9(7)V99 COMP-3.
           10  DL-TOTAL-INCENTIVE  PIC S9(7)V99 COMP-3.
           10  DL-PGM-CD-1         PIC X(08).
           10  DL-PGM-CD-2         PIC X(08).
           10  DL-PGM-CD-3         PIC X(08).
           10  DL-SETTLE-STAT      PIC X(01).
      *        O=OPEN  S=SETTLED  R=REVERSED  C=CHARGEBACK
