       IDENTIFICATION DIVISION.
       PROGRAM-ID. DEALCAP0.
      *****************************************************************
      * DEALCAP0 - DEAL CAPTURE                                      *
      * PERSISTS THE QUOTED DEAL TO OEMINC.DEAL_CAPTURE AND PUBLISHES*
      * A BOOKING MESSAGE TO THE DOWNSTREAM FINANCING SYSTEM VIA MQ  *
      * (QUEUE INC.BOOKING.REQ).                                     *
      *****************************************************************
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-PROG-ID          PIC X(08) VALUE 'DEALCAP0'.
       01  WS-MQ-QUEUE         PIC X(48) VALUE 'INC.BOOKING.REQ'.
       01  WS-MQ-MSG           PIC X(200).
       COPY ERRCODES.
           EXEC SQL INCLUDE DEALREC END-EXEC.
           EXEC SQL INCLUDE SQLCA   END-EXEC.
       01  MQM-OBJECT-DESCRIPTOR.
           05  MQOD-AREA          PIC X(336).
       01  MQM-MESSAGE-DESCRIPTOR.
           05  MQMD-AREA          PIC X(364).
       01  MQM-PUT-OPTIONS.
           05  MQPMO-AREA         PIC X(200).
       LINKAGE SECTION.
       COPY INCMCOMM.
       PROCEDURE DIVISION USING INCENTIVE-COMMAREA.
       0000-MAIN.
           PERFORM 1000-INSERT-DEAL
           IF SQLCODE = 0
               PERFORM 2000-PUBLISH-BOOKING
           END-IF
           EXEC CICS RETURN END-EXEC.

       1000-INSERT-DEAL.
           MOVE CM-VIN        TO DL-VIN
           MOVE CM-DEALER-CD  TO DL-DEALER-CD
           MOVE CM-REGION-CD  TO DL-REGION-CD
           MOVE CM-MODEL-YR   TO DL-MODEL-YR
           MOVE CM-CUST-TYPE  TO DL-CUST-TYPE
           MOVE CM-MSRP       TO DL-MSRP
           MOVE CM-CUST-CASH  TO DL-CUST-CASH
           MOVE CM-SUBV-APR   TO DL-SUBV-APR
           MOVE CM-DEALER-CASH TO DL-DEALER-CASH
           MOVE CM-TOTAL-INCENTIVE TO DL-TOTAL-INCENTIVE
           MOVE 'O' TO DL-SETTLE-STAT
           EXEC SQL
               INSERT INTO OEMINC.DEAL_CAPTURE
                   (DEAL_ID, VIN, DEALER_CD, REGION_CD, MODEL_YR,
                    CUST_TYPE, MSRP, CUST_CASH, SUBV_APR, DEALER_CASH,
                    TOTAL_INCENTIVE, SETTLE_STAT)
               VALUES
                   (:DL-DEAL-ID, :DL-VIN, :DL-DEALER-CD, :DL-REGION-CD,
                    :DL-MODEL-YR, :DL-CUST-TYPE, :DL-MSRP, :DL-CUST-CASH,
                    :DL-SUBV-APR, :DL-DEALER-CASH, :DL-TOTAL-INCENTIVE,
                    :DL-SETTLE-STAT)
           END-EXEC.

       2000-PUBLISH-BOOKING.
           STRING DL-DEAL-ID DELIMITED BY SIZE
                  DL-VIN     DELIMITED BY SIZE
                  INTO WS-MQ-MSG
           END-STRING
           CALL 'MQPUT1' USING MQM-OBJECT-DESCRIPTOR
                               MQM-MESSAGE-DESCRIPTOR
                               MQM-PUT-OPTIONS
                               WS-MQ-MSG.
