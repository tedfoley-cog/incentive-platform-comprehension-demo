      *****************************************************************
      * INCMCOMM - INCENTIVE COMMAREA                                 *
      * SHARED STATE PASSED BETWEEN ALL ONLINE QUOTE PROGRAMS VIA     *
      * EXEC CICS XCTL / LINK. CHANGING THIS LAYOUT IMPACTS EVERY     *
      * CICS MODULE IN THE PLATFORM.                                  *
      *****************************************************************
       01  INCENTIVE-COMMAREA.
           05  CM-HEADER.
               10  CM-USER-ID          PIC X(08).
               10  CM-TERM-ID          PIC X(04).
               10  CM-FROM-PGM         PIC X(08).
               10  CM-TO-PGM           PIC X(08).
               10  CM-TRAN-ID          PIC X(04).
           05  CM-DEAL-CONTEXT.
               10  CM-VIN              PIC X(17).
               10  CM-MODEL-YR         PIC 9(04).
               10  CM-MODEL-CD         PIC X(05).
               10  CM-DEALER-CD        PIC X(06).
               10  CM-REGION-CD        PIC X(03).
               10  CM-CUST-TYPE        PIC X(02).
               10  CM-MSRP             PIC S9(7)V99 COMP-3.
               10  CM-TERM-MONTHS      PIC 9(03).
           05  CM-PROGRAM-SEL.
               10  CM-PGM-CD-1         PIC X(08).
               10  CM-PGM-CD-2         PIC X(08).
               10  CM-PGM-CD-3         PIC X(08).
           05  CM-QUOTE-RESULT.
               10  CM-CUST-CASH        PIC S9(7)V99 COMP-3.
               10  CM-SUBV-APR         PIC S9(2)V9(4) COMP-3.
               10  CM-DEALER-CASH      PIC S9(7)V99 COMP-3.
               10  CM-TOTAL-INCENTIVE  PIC S9(7)V99 COMP-3.
           05  CM-STATUS.
               10  CM-RETCODE          PIC S9(4) COMP.
               10  CM-REASON-CD        PIC X(02).
