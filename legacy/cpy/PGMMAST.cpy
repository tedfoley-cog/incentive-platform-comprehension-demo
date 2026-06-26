      *****************************************************************
      * PGMMAST - DCLGEN FOR TABLE OEMINC.PGM_MASTER                  *
      * INCENTIVE PROGRAM MASTER. ONE ROW PER ACTIVE PROGRAM.         *
      *****************************************************************
       01  DCL-PGM-MASTER.
           10  PGM-CD              PIC X(08).
           10  PGM-TYPE            PIC X(02).
      *        CC=CUSTOMER CASH  AP=APR SUBV  LS=LEASE SUBV
      *        DC=DEALER CASH    LY=LOYALTY   BC=BONUS CASH
           10  PGM-DESC            PIC X(40).
           10  PGM-EFF-DT          PIC X(10).
           10  PGM-EXP-DT          PIC X(10).
           10  PGM-MODEL-YR        PIC S9(04) COMP.
           10  PGM-MODEL-CD        PIC X(05).
           10  PGM-REGION-CD       PIC X(03).
           10  PGM-CUST-TYPE       PIC X(02).
           10  PGM-CASH-AMT        PIC S9(7)V99 COMP-3.
           10  PGM-APR-RATE        PIC S9(2)V9(4) COMP-3.
           10  PGM-STACK-GRP       PIC X(02).
           10  PGM-STACK-FLAG      PIC X(01).
      *        Y=STACKABLE  N=EXCLUSIVE WITHIN STACK GROUP
           10  PGM-DLR-PARTIC      PIC S9(3)V99 COMP-3.
