       IDENTIFICATION DIVISION.
       PROGRAM-ID. PGMRULES.
      *****************************************************************
      * PGMRULES - PROGRAM STACKABILITY RESOLVER                     *
      * GIVEN UP TO THREE SELECTED PROGRAMS, ENFORCES THE STACK      *
      * GROUP RULES. TWO EXCLUSIVE PROGRAMS IN THE SAME STACK GROUP  *
      * MAY NOT BE COMBINED. THIS LOGIC IS UNDOCUMENTED OUTSIDE THE  *
      * CODE - THE ORIGINAL SPEC WAS LOST.                           *
      *****************************************************************
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-PROG-ID          PIC X(08) VALUE 'PGMRULES'.
       01  WS-GRP-1            PIC X(02).
       01  WS-GRP-2            PIC X(02).
       01  WS-FLAG-1           PIC X(01).
       01  WS-FLAG-2           PIC X(01).
       COPY ERRCODES.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       LINKAGE SECTION.
       COPY INCMCOMM.
       PROCEDURE DIVISION USING INCENTIVE-COMMAREA.
       0000-MAIN.
           IF CM-PGM-CD-2 = SPACES
               EXEC CICS RETURN END-EXEC
           END-IF
           PERFORM 1000-LOAD-GROUP
           IF WS-GRP-1 = WS-GRP-2
              AND (WS-FLAG-1 = 'N' OR WS-FLAG-2 = 'N')
               MOVE 12 TO CM-RETCODE
               MOVE 'SK' TO CM-REASON-CD
           END-IF
           EXEC CICS RETURN END-EXEC.

       1000-LOAD-GROUP.
           EXEC SQL
               SELECT PGM_STACK_GRP, PGM_STACK_FLAG
                 INTO :WS-GRP-1, :WS-FLAG-1
                 FROM OEMINC.PGM_MASTER
                WHERE PGM_CD = :CM-PGM-CD-1
           END-EXEC
           EXEC SQL
               SELECT PGM_STACK_GRP, PGM_STACK_FLAG
                 INTO :WS-GRP-2, :WS-FLAG-2
                 FROM OEMINC.PGM_MASTER
                WHERE PGM_CD = :CM-PGM-CD-2
           END-EXEC.
