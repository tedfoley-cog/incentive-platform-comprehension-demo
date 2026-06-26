       IDENTIFICATION DIVISION.
       PROGRAM-ID. ELIGCHK0.
      *****************************************************************
      * ELIGCHK0 - ELIGIBILITY CHECK                                 *
      * READS PGM_MASTER FOR EACH SELECTED PROGRAM AND VALIDATES     *
      * MODEL YEAR / REGION / DEALER / CUSTOMER TYPE / DATE WINDOW.  *
      * DELEGATES STACKABILITY TO PGMRULES.                          *
      *****************************************************************
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-PROG-ID          PIC X(08) VALUE 'ELIGCHK0'.
       01  WS-TODAY            PIC X(10).
       COPY ERRCODES.
           EXEC SQL INCLUDE PGMMAST END-EXEC.
           EXEC SQL INCLUDE SQLCA   END-EXEC.
       LINKAGE SECTION.
       COPY INCMCOMM.
       PROCEDURE DIVISION USING INCENTIVE-COMMAREA.
       0000-MAIN.
           SET RC-OK TO TRUE
           MOVE FUNCTION CURRENT-DATE(1:10) TO WS-TODAY
           PERFORM 1000-READ-PROGRAM
           IF RC-OK
               PERFORM 2000-VALIDATE
               PERFORM 3000-CHECK-STACK
           END-IF
           MOVE WS-RETCODE TO CM-RETCODE
           MOVE WS-REASON-CD TO CM-REASON-CD
           EXEC CICS RETURN END-EXEC.

       1000-READ-PROGRAM.
           EXEC SQL
               SELECT PGM_TYPE, PGM_EFF_DT, PGM_EXP_DT,
                      PGM_MODEL_YR, PGM_REGION_CD, PGM_CUST_TYPE,
                      PGM_CASH_AMT, PGM_APR_RATE, PGM_STACK_GRP
                 INTO :PGM-TYPE, :PGM-EFF-DT, :PGM-EXP-DT,
                      :PGM-MODEL-YR, :PGM-REGION-CD, :PGM-CUST-TYPE,
                      :PGM-CASH-AMT, :PGM-APR-RATE, :PGM-STACK-GRP
                 FROM OEMINC.PGM_MASTER
                WHERE PGM_CD = :CM-PGM-CD-1
           END-EXEC
           IF SQLCODE NOT = 0
               SET RC-NOT-ELIGIBLE TO TRUE
           END-IF.

       2000-VALIDATE.
           IF PGM-MODEL-YR NOT = CM-MODEL-YR
               SET RC-NOT-ELIGIBLE TO TRUE
               SET RSN-MODEL-YR TO TRUE
           END-IF
           IF PGM-REGION-CD NOT = CM-REGION-CD AND PGM-REGION-CD NOT = 'ALL'
               SET RC-NOT-ELIGIBLE TO TRUE
               SET RSN-REGION TO TRUE
           END-IF
           IF PGM-CUST-TYPE NOT = CM-CUST-TYPE AND PGM-CUST-TYPE NOT = 'AL'
               SET RC-NOT-ELIGIBLE TO TRUE
               SET RSN-CUST-TYPE TO TRUE
           END-IF
           IF WS-TODAY < PGM-EFF-DT OR WS-TODAY > PGM-EXP-DT
               SET RC-PGM-EXPIRED TO TRUE
               SET RSN-DATE-WINDOW TO TRUE
           END-IF.

       3000-CHECK-STACK.
           EXEC CICS LINK PROGRAM('PGMRULES')
                COMMAREA(INCENTIVE-COMMAREA)
           END-EXEC.
