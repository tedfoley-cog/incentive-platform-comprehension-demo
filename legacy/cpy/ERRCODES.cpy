      *****************************************************************
      * ERRCODES - COMMON RETURN / REASON CODES                       *
      * COPIED BY MOST INCENTIVE PLATFORM MODULES.                    *
      *****************************************************************
       01  WS-RETURN-AREA.
           05  WS-RETCODE          PIC S9(4) COMP VALUE ZERO.
               88  RC-OK                       VALUE 0.
               88  RC-NOT-ELIGIBLE             VALUE 4.
               88  RC-PGM-EXPIRED              VALUE 8.
               88  RC-STACK-VIOLATION          VALUE 12.
               88  RC-BAD-INPUT                VALUE 16.
               88  RC-DB-ERROR                 VALUE 20.
           05  WS-REASON-CD        PIC X(02) VALUE SPACES.
               88  RSN-NONE                    VALUE '  '.
               88  RSN-MODEL-YR                VALUE 'MY'.
               88  RSN-REGION                  VALUE 'RG'.
               88  RSN-DEALER                  VALUE 'DL'.
               88  RSN-CUST-TYPE               VALUE 'CT'.
               88  RSN-DATE-WINDOW             VALUE 'DW'.
               88  RSN-STACK                   VALUE 'SK'.
