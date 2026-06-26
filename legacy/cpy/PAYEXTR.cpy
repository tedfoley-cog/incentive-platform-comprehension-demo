      *****************************************************************
      * PAYEXTR - DEALER PAYMENT EXTRACT RECORD                       *
      * FIXED 120-BYTE RECORD WRITTEN TO THE DEALER PAYMENT FILE BY   *
      * DLRPAYF0 AND READ DOWNSTREAM BY THE DEALER PAYMENT SYSTEM.    *
      *****************************************************************
       01  PAYMENT-EXTRACT-REC.
           05  PE-REC-TYPE         PIC X(02).
      *        H1=HEADER  D1=DETAIL  T1=TRAILER
           05  PE-DEALER-CD        PIC X(06).
           05  PE-REGION-CD        PIC X(03).
           05  PE-DEAL-ID          PIC X(12).
           05  PE-PAY-TYPE         PIC X(02).
           05  PE-PAY-AMT          PIC S9(9)V99 COMP-3.
           05  PE-SETTLE-DT        PIC X(10).
           05  PE-PGM-CD           PIC X(08).
           05  PE-FILLER           PIC X(65).
