       IDENTIFICATION DIVISION.
       PROGRAM-ID. GLFEED00.
      *****************************************************************
      * GLFEED00 - GENERAL LEDGER FEED                              *
      * SUMMARIZES SETTLED INCENTIVE COST BY REGION AND POSTS A      *
      * JOURNAL ROW PER REGION TO OEMINC.GL_JOURNAL. ALSO WRITES A   *
      * FLAT FEED FILE FOR THE CORPORATE GL SYSTEM.                  *
      *****************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT GL-FILE ASSIGN TO GLOUT
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  GL-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 80 CHARACTERS.
       01  GL-REC.
           05  GL-REGION-CD    PIC X(03).
           05  GL-ACCT         PIC X(10).
           05  GL-AMT          PIC S9(11)V99 SIGN LEADING SEPARATE.
           05  FILLER          PIC X(52).
       WORKING-STORAGE SECTION.
       01  WS-PROG-ID          PIC X(08) VALUE 'GLFEED00'.
       01  WS-EOF-SW           PIC X(01) VALUE 'N'.
       01  WS-REGION-AMT       PIC S9(11)V99 COMP-3.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       01  DB-REGION           PIC X(03).
       01  DB-AMT              PIC S9(11)V99 COMP-3.
           EXEC SQL DECLARE GLSUM CURSOR FOR
               SELECT REGION_CD, SUM(TOTAL_INCENTIVE)
                 FROM OEMINC.DEAL_CAPTURE
                WHERE SETTLE_STAT = 'S'
                GROUP BY REGION_CD
           END-EXEC.
       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN OUTPUT GL-FILE
           EXEC SQL OPEN GLSUM END-EXEC
           PERFORM UNTIL WS-EOF-SW = 'Y'
               EXEC SQL
                   FETCH GLSUM INTO :DB-REGION, :DB-AMT
               END-EXEC
               IF SQLCODE = 100
                   MOVE 'Y' TO WS-EOF-SW
               ELSE
                   PERFORM 1000-POST-REGION
               END-IF
           END-PERFORM
           EXEC SQL CLOSE GLSUM END-EXEC
           CLOSE GL-FILE
           STOP RUN.

       1000-POST-REGION.
           MOVE DB-REGION TO GL-REGION-CD
           MOVE '4500-INCEN' TO GL-ACCT
           MOVE DB-AMT TO GL-AMT
           WRITE GL-REC
           EXEC SQL
               INSERT INTO OEMINC.GL_JOURNAL
                   (REGION_CD, GL_ACCT, GL_AMT)
               VALUES (:DB-REGION, '4500-INCEN', :DB-AMT)
           END-EXEC.
