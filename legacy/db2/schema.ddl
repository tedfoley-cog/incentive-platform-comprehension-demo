-- ******************************************************************
-- OEMINC - INCENTIVE PLATFORM DB2 SCHEMA
-- Tables behind the online quote, deal capture and settlement
-- chain. Foreign keys were never declared in production; the
-- relationships below are enforced only in application code.
-- ******************************************************************

CREATE DATABASE OEMINCDB
       BUFFERPOOL BP1
       INDEXBP BP2;

CREATE TABLESPACE TSPGMMST IN OEMINCDB
       USING STOGROUP SGOEM
       PRIQTY 7200 SECQTY 720
       LOCKSIZE PAGE;

-- Incentive program master (one row per active program)
CREATE TABLE OEMINC.PGM_MASTER (
       PGM_CD          CHAR(08)      NOT NULL,
       PGM_TYPE        CHAR(02)      NOT NULL,
       PGM_DESC        CHAR(40)      NOT NULL,
       PGM_EFF_DT      CHAR(10)      NOT NULL,
       PGM_EXP_DT      CHAR(10)      NOT NULL,
       PGM_MODEL_YR    SMALLINT      NOT NULL,
       PGM_MODEL_CD    CHAR(05)      NOT NULL,
       PGM_REGION_CD   CHAR(03)      NOT NULL,
       PGM_CUST_TYPE   CHAR(02)      NOT NULL,
       PGM_CASH_AMT    DECIMAL(9,2)  NOT NULL WITH DEFAULT,
       PGM_APR_RATE    DECIMAL(6,4)  NOT NULL WITH DEFAULT,
       PGM_STACK_GRP   CHAR(02)      NOT NULL,
       PGM_STACK_FLAG  CHAR(01)      NOT NULL,
       PGM_DLR_PARTIC  DECIMAL(5,2)  NOT NULL WITH DEFAULT,
       PRIMARY KEY (PGM_CD)
) IN OEMINCDB.TSPGMMST;

-- Captured / booked deals (written by DEALCAP0, settled by SETLBTCH)
CREATE TABLE OEMINC.DEAL_CAPTURE (
       DEAL_ID         CHAR(12)      NOT NULL,
       VIN             CHAR(17)      NOT NULL,
       DEALER_CD       CHAR(06)      NOT NULL,
       REGION_CD       CHAR(03)      NOT NULL,
       MODEL_YR        SMALLINT      NOT NULL,
       MODEL_CD        CHAR(05)      NOT NULL,
       CUST_TYPE       CHAR(02)      NOT NULL,
       BOOK_DT         CHAR(10)      NOT NULL,
       MSRP            DECIMAL(9,2)  NOT NULL,
       CUST_CASH       DECIMAL(9,2)  NOT NULL WITH DEFAULT,
       SUBV_APR        DECIMAL(6,4)  NOT NULL WITH DEFAULT,
       SUBV_COST       DECIMAL(9,2)  NOT NULL WITH DEFAULT,
       DEALER_CASH     DECIMAL(9,2)  NOT NULL WITH DEFAULT,
       TOTAL_INCENTIVE DECIMAL(9,2)  NOT NULL WITH DEFAULT,
       PGM_CD_1        CHAR(08)      NOT NULL WITH DEFAULT,
       PGM_CD_2        CHAR(08)      NOT NULL WITH DEFAULT,
       PGM_CD_3        CHAR(08)      NOT NULL WITH DEFAULT,
       SETTLE_STAT     CHAR(01)      NOT NULL WITH DEFAULT,
       PRIMARY KEY (DEAL_ID)
) IN OEMINCDB.TSPGMMST;

CREATE INDEX OEMINC.XDEAL_STAT
       ON OEMINC.DEAL_CAPTURE (SETTLE_STAT, REGION_CD);

-- GL journal postings produced by GLFEED00
CREATE TABLE OEMINC.GL_JOURNAL (
       POST_TS         TIMESTAMP     NOT NULL WITH DEFAULT,
       REGION_CD       CHAR(03)      NOT NULL,
       GL_ACCT         CHAR(10)      NOT NULL,
       GL_AMT          DECIMAL(13,2) NOT NULL
) IN OEMINCDB.TSPGMMST;
