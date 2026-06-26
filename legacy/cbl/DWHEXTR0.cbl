       IDENTIFICATION DIVISION.
       PROGRAM-ID. DWHEXTR0.
      *****************************************************************
      * DWHEXTR0 - DATA WAREHOUSE EXTRACT                           *
      * STEP EXEC FROM JOB DWHLOAD. UNLOADS SETTLED DEALS TO A       *
      * DELIMITED EXTRACT FILE CONSUMED BY THE ENTERPRISE DATA       *
      * WAREHOUSE / ANALYTICS PLATFORM.                             *
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT DWH-FILE ASSIGN TO DWHOUT
               ORGANIZATION IS LINE SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  DWH-FILE.
       01  DWH-REC             PIC X(200).
       WORKING-STORAGE SECTION.
       01  WS-PROG-ID          PIC X(08) VALUE 'DWHEXTR0'.
       01  WS-EOF-SW           PIC X(01) VALUE 'N'.
       01  WS-OUT-LINE         PIC X(200).
           EXEC SQL INCLUDE DEALREC END-EXEC.
           EXEC SQL INCLUDE SQLCA   END-EXEC.
           EXEC SQL DECLARE DWHDEAL CURSOR FOR
               SELECT DEAL_ID, VIN, DEALER_CD, REGION_CD, MODEL_YR,
                      MODEL_CD, CUST_TYPE, MSRP, TOTAL_INCENTIVE,
                      SETTLE_STAT
                 FROM OEMINC.DEAL_CAPTURE
                WHERE SETTLE_STAT IN ('S','C')
           END-EXEC.
       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN OUTPUT DWH-FILE
           EXEC SQL OPEN DWHDEAL END-EXEC
           PERFORM UNTIL WS-EOF-SW = 'Y'
               EXEC SQL
                   FETCH DWHDEAL
                    INTO :DL-DEAL-ID, :DL-VIN, :DL-DEALER-CD,
                         :DL-REGION-CD, :DL-MODEL-YR, :DL-MODEL-CD,
                         :DL-CUST-TYPE, :DL-MSRP, :DL-TOTAL-INCENTIVE,
                         :DL-SETTLE-STAT
               END-EXEC
               IF SQLCODE = 100
                   MOVE 'Y' TO WS-EOF-SW
               ELSE
                   PERFORM 1000-WRITE-EXTRACT
               END-IF
           END-PERFORM
           EXEC SQL CLOSE DWHDEAL END-EXEC
           CLOSE DWH-FILE
           STOP RUN.

       1000-WRITE-EXTRACT.
           STRING DL-DEAL-ID DELIMITED BY SIZE '|'
                  DL-VIN     DELIMITED BY SIZE '|'
                  DL-DEALER-CD DELIMITED BY SIZE '|'
                  DL-REGION-CD DELIMITED BY SIZE
                  INTO WS-OUT-LINE
           END-STRING
           MOVE WS-OUT-LINE TO DWH-REC
           WRITE DWH-REC.
