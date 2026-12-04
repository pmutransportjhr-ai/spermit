USE [JHT_LIVE]
GO
/****** Object:  StoredProcedure [dbo].[SP_STA_APPLICATION_REPORT]    Script Date: 12/3/2026 2:44:52 PM ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

ALTER   PROCEDURE [dbo].[SP_STA_APPLICATION_REPORT]
(
    @APPLICATION_TYPE  VARCHAR(30) = 'ALL',
    @FROM_DATE         DATE = NULL,
    @TO_DATE           DATE = NULL,
    @APPLICATION_STATUS VARCHAR(50) = NULL,
    @PAYMENT_STATUS    VARCHAR(50) = NULL,
    @ROUTE_ID          INT = NULL,
    @OBJECTION_FILTER  VARCHAR(20) = 'ANY'
)
AS
BEGIN
    SET NOCOUNT ON;

    /*
       Supported application types:
       ALL, NEW, RENEWAL, SURRENDER, REPLACEMENT, TRANSFER

       OBJECTION_FILTER:
       ANY, WITH_RECORD, WITHOUT_RECORD

       Date filtering is based on CREATED_ON.
    */

    SET @APPLICATION_TYPE = UPPER(LTRIM(RTRIM(@APPLICATION_TYPE)));
    SET @OBJECTION_FILTER = UPPER(LTRIM(RTRIM(@OBJECTION_FILTER)));

    IF @APPLICATION_TYPE NOT IN
       ('ALL', 'NEW', 'RENEWAL', 'SURRENDER', 'REPLACEMENT', 'TRANSFER')
    BEGIN
        THROW 50001, 'Invalid application type.', 1;
    END;

    IF @OBJECTION_FILTER NOT IN ('ANY', 'WITH_RECORD', 'WITHOUT_RECORD')
    BEGIN
        THROW 50002, 'Invalid objection filter.', 1;
    END;

    IF @FROM_DATE IS NOT NULL
       AND @TO_DATE IS NOT NULL
       AND @FROM_DATE > @TO_DATE
    BEGIN
        THROW 50003, 'From date cannot be greater than To date.', 1;
    END;

    CREATE TABLE #APPLICATION_REPORT
    (
        APPLICATION_TYPE       VARCHAR(30),
        REPORT_CATEGORY        VARCHAR(50),
        APP_ID                 INT,
        APPLICATION_NUMBER     VARCHAR(250),
        APPLICATION_DATE       DATETIME,
        APPLICATION_STATUS     VARCHAR(50),
        PAYMENT_STATUS         VARCHAR(50),

        APPLICANT_NAME         VARCHAR(250),
        REGISTRATION_NUMBER    VARCHAR(150),
        OLD_REGISTRATION_NUMBER VARCHAR(150),
        MAKER_MODEL            VARCHAR(250),

        ROUTE_ID               INT,
        VACANCY                INT,
        ROUTE                  NVARCHAR(MAX),

        PERMIT_NUMBER          VARCHAR(200),
        PERMIT_VALID_FROM      DATE,
        PERMIT_VALID_UPTO      DATE,

        FITNESS_VALID_UPTO     DATE,
        TAX_PAID_UPTO          DATE,
        INSURANCE_VALID_UPTO   DATE,
        POLLUTION_VALID_UPTO   DATE,
        FC_VALID_UPTO          DATE,

        OLD_INSURANCE_VALID_UPTO DATETIME,
        OLD_POLLUTION_VALID_UPTO DATETIME,
        OLD_FITNESS_VALID_UPTO   DATETIME,
        OLD_TAX_VALID_UPTO       DATETIME,

        APPLICATION_FEE        DECIMAL(18,2),
        PERMIT_FEE              DECIMAL(18,2),
        FEE_PAID_ON             DATETIME,
        TRANSACTION_ID          VARCHAR(150),

        OBJECTION_RECORD_COUNT  BIGINT,
        OBJECTION_TYPE          VARCHAR(250),
        OBJECTION_REMARKS       VARCHAR(1000),

        FINAL_REMARKS           NVARCHAR(MAX),
        STA_DECISION            VARCHAR(50),
        APPROVED_ON             DATETIME,
        APPROVED_BY             VARCHAR(150),

        VERIFIED_ON             DATETIME,
        VERIFIED_BY             VARCHAR(200)
    );

    /* =====================================================
       1. NEW PERMIT APPLICATION
       Source: STA_PERMIT_APPLICATION_HDR
       ===================================================== */

    IF @APPLICATION_TYPE IN ('ALL', 'NEW')
    BEGIN
        INSERT INTO #APPLICATION_REPORT
        (
            APPLICATION_TYPE, REPORT_CATEGORY, APP_ID,
            APPLICATION_NUMBER, APPLICATION_DATE,
            APPLICATION_STATUS, PAYMENT_STATUS,
            APPLICANT_NAME, REGISTRATION_NUMBER,
            MAKER_MODEL, ROUTE_ID, VACANCY, ROUTE,
            PERMIT_NUMBER, PERMIT_VALID_FROM, PERMIT_VALID_UPTO,
            FITNESS_VALID_UPTO, TAX_PAID_UPTO,
            INSURANCE_VALID_UPTO, POLLUTION_VALID_UPTO,
            FC_VALID_UPTO,
            APPLICATION_FEE, PERMIT_FEE, FEE_PAID_ON,
            TRANSACTION_ID,
            OBJECTION_RECORD_COUNT, OBJECTION_TYPE,
            OBJECTION_REMARKS,
            FINAL_REMARKS, STA_DECISION,
            APPROVED_ON, APPROVED_BY,
            VERIFIED_ON, VERIFIED_BY
        )
        SELECT
            'NEW',
            CASE
                WHEN ISNULL(O.OBJECTION_COUNT, 0) > 0
                    THEN 'OBJECTION_RECORD_FOUND'
                ELSE 'NO_OBJECTION_RECORD_FOUND'
            END,
            A.APP_ID,
            A.APPLICATION_NUMBER,
            A.CREATED_ON,
            A.APPLICATION_STATUS,
            A.PAYMENT_STATUS,
            A.OWNER_NAME,
            A.REGISTRATION_NUMBER,
            A.MAKER_MODEL,
            A.ROUTE_ID,
            TRY_CONVERT(INT, R.NO_OF_VACANCIES),
            A.ROUTE,
            A.PERMIT_NUMBER,
            A.VALID_FROM,
            A.VALID_UPTO,
            A.FITNESS_VALID_UPTO,
            A.TAX_PAID_UPTO,
            A.IC_VALID_UPTO,
            A.PC_VALID_UPTO,
            A.FC_VALID_UPTO,
            TRY_CONVERT(DECIMAL(18,2), A.FEE),
            TRY_CONVERT(DECIMAL(18,2), A.PERMIT_FEE_AMOUNT),
            A.FEE_PAID_ON,
            A.FEE_PAY_TRANSACTION_ID,
            ISNULL(O.OBJECTION_COUNT, 0),
            O.OBJECTION_TYPE,
            O.OBJECTION_REMARKS,
            COALESCE(
                NULLIF(A.CS_COMMENTS, ''),
                NULLIF(A.SO_VERIFY_COMMENTS, ''),
                NULLIF(A.AST_VERIFY_COMMENTS, ''),
                NULLIF(A.VERIFY_COMMENTS, ''),
                NULLIF(A.USER_PERMISSION_COMMENTS, '')
            ),
            A.APPLICATION_STATUS,
            A.APPROVED_ON,
            A.APPROVED_BY,
            A.VERIFIED_ON,
            A.VERIFIED_BY
        FROM dbo.STA_PERMIT_APPLICATION_HDR A
        OUTER APPLY
        (
            SELECT
                COUNT_BIG(*) AS OBJECTION_COUNT,
                MAX(O.OBJECTION_TYPE) AS OBJECTION_TYPE,
                MAX(CONVERT(VARCHAR(1000), O.OBJECTOR_REMARKS))
                    AS OBJECTION_REMARKS
            FROM dbo.STA_PERMIT_OBJECTION_APPLICATION_HDR O
            WHERE O.OBJECTION_ON_APPLICATION_NUMBER = A.APPLICATION_NUMBER
        ) O
        LEFT JOIN dbo.STA_ROUTE_MSTR R
            ON R.ROUTE_ID = A.ROUTE_ID
        WHERE
            (@FROM_DATE IS NULL OR A.CREATED_ON >= @FROM_DATE)
            AND (@TO_DATE IS NULL OR A.CREATED_ON < DATEADD(DAY, 1, @TO_DATE))
            AND (@APPLICATION_STATUS IS NULL
                 OR A.APPLICATION_STATUS = @APPLICATION_STATUS)
            AND (@PAYMENT_STATUS IS NULL
                 OR A.PAYMENT_STATUS = @PAYMENT_STATUS)
            AND (@ROUTE_ID IS NULL OR A.ROUTE_ID = @ROUTE_ID)
            AND
            (
                @OBJECTION_FILTER = 'ANY'
                OR (@OBJECTION_FILTER = 'WITH_RECORD'
                    AND ISNULL(O.OBJECTION_COUNT, 0) > 0)
                OR (@OBJECTION_FILTER = 'WITHOUT_RECORD'
                    AND ISNULL(O.OBJECTION_COUNT, 0) = 0)
            );
    END;

    /* =====================================================
       2. RENEWAL OF PERMIT
       Source: STA_RENEWAL_OF_PERMIT_APPLICATION_HDR_NEW
       ===================================================== */

    IF @APPLICATION_TYPE IN ('ALL', 'RENEWAL')
    BEGIN
        INSERT INTO #APPLICATION_REPORT
        (
            APPLICATION_TYPE, REPORT_CATEGORY, APP_ID,
            APPLICATION_NUMBER, APPLICATION_DATE,
            APPLICATION_STATUS, PAYMENT_STATUS,
            APPLICANT_NAME, REGISTRATION_NUMBER,
            MAKER_MODEL, ROUTE_ID, ROUTE,
            PERMIT_NUMBER, PERMIT_VALID_FROM, PERMIT_VALID_UPTO,
            FITNESS_VALID_UPTO, TAX_PAID_UPTO,
            INSURANCE_VALID_UPTO, POLLUTION_VALID_UPTO,
            FC_VALID_UPTO,
            APPLICATION_FEE, PERMIT_FEE, FEE_PAID_ON,
            TRANSACTION_ID,
            FINAL_REMARKS, STA_DECISION,
            APPROVED_ON, APPROVED_BY,
            VERIFIED_ON, VERIFIED_BY
        )
        SELECT
            'RENEWAL',
            'RENEWAL',
            A.APP_ID,
            A.APPLICATION_NUMBER,
            A.CREATED_ON,
            A.APPLICATION_STATUS,
            A.PAYMENT_STATUS,
            A.OWNER_NAME,
            A.REGISTRATION_NUMBER,
            A.MAKER_MODEL,
            A.ROUTE_ID,
            R.ROUTE_NAME,
            A.PERMIT_NUMBER,
            A.LAST_VALID_FROM,
            A.LAST_VALID_UP_TO,
            A.FITNESS_VALID_UPTO,
            A.TAX_PAID_UPTO,
            A.IC_VALID_UPTO,
            A.PC_VALID_UPTO,
            A.FC_VALID_UPTO,
            TRY_CONVERT(DECIMAL(18,2), A.FEE),
            TRY_CONVERT(DECIMAL(18,2), A.PERMIT_FEE_AMOUNT),
            A.FEE_PAID_ON,
            A.FEE_PAY_TRANSACTION_ID,
            COALESCE(
                NULLIF(A.SO_VERIFY_COMMENTS, ''),
                NULLIF(A.AST_VERIFY_COMMENTS, ''),
                NULLIF(A.VERIFY_COMMENTS, ''),
                NULLIF(A.USER_PERMISSION_COMMENTS, '')
            ),
            A.APPLICATION_STATUS,
            A.APPROVED_ON,
            A.APPROVED_BY,
            A.VERIFIED_ON,
            A.VERIFIED_BY
        FROM dbo.STA_RENEWAL_OF_PERMIT_APPLICATION_HDR_NEW A
        LEFT JOIN dbo.STA_ROUTE_MSTR R
            ON R.ROUTE_ID = A.ROUTE_ID
        WHERE
            (@FROM_DATE IS NULL OR A.CREATED_ON >= @FROM_DATE)
            AND (@TO_DATE IS NULL OR A.CREATED_ON < DATEADD(DAY, 1, @TO_DATE))
            AND (@APPLICATION_STATUS IS NULL
                 OR A.APPLICATION_STATUS = @APPLICATION_STATUS)
            AND (@PAYMENT_STATUS IS NULL
                 OR A.PAYMENT_STATUS = @PAYMENT_STATUS)
            AND (@ROUTE_ID IS NULL OR A.ROUTE_ID = @ROUTE_ID)
            AND @OBJECTION_FILTER = 'ANY';
    END;

    /* =====================================================
       3. SURRENDER OF PERMIT
       Source: STA_SURRENDER_OF_PERMIT_APPLICATION_HDR
       ===================================================== */

    IF @APPLICATION_TYPE = 'SURRENDER'
    BEGIN
        INSERT INTO #APPLICATION_REPORT
        (
            APPLICATION_TYPE, REPORT_CATEGORY, APP_ID,
            APPLICATION_NUMBER, APPLICATION_DATE,
            APPLICATION_STATUS, PAYMENT_STATUS,
            APPLICANT_NAME, REGISTRATION_NUMBER,
            PERMIT_NUMBER, PERMIT_VALID_UPTO,
            FITNESS_VALID_UPTO, TAX_PAID_UPTO,
            INSURANCE_VALID_UPTO,
            APPLICATION_FEE, FEE_PAID_ON,
            TRANSACTION_ID,
            FINAL_REMARKS, STA_DECISION,
            APPROVED_ON, APPROVED_BY,
            VERIFIED_ON, VERIFIED_BY
        )
        SELECT
            'SURRENDER',
            'SURRENDER',
            A.APP_ID,
            A.APPLICATION_NUMBER,
            A.CREATED_ON,
            A.APPLICATION_STATUS,
            A.PAYMENT_STATUS,
            A.OWNER_NAME,
            A.REGISTRATION_NUMBER,
            A.PERMIT_NUMBER,
            A.VALID_UPTO,
            A.FITNESS_VALID_UPTO,
            A.TAX_PAID_UPTO,
            A.INS_VALID_UPTO,
            TRY_CONVERT(DECIMAL(18,2), A.FEE),
            A.FEE_PAID_ON,
            A.FEE_PAY_TRANSACTION_ID,
            COALESCE(
                NULLIF(A.SO_VERIFY_COMMENTS, ''),
                NULLIF(A.AST_VERIFY_COMMENTS, ''),
                NULLIF(A.VERIFY_COMMENTS, ''),
                NULLIF(A.COMMENTS, '')
            ),
            A.APPLICATION_STATUS,
            A.APPROVED_ON,
            A.APPROVED_BY,
            A.VERIFIED_ON,
            A.VERIFIED_BY
        FROM dbo.STA_SURRENDER_OF_PERMIT_APPLICATION_HDR A
        WHERE
            (@FROM_DATE IS NULL OR A.CREATED_ON >= @FROM_DATE)
            AND (@TO_DATE IS NULL OR A.CREATED_ON < DATEADD(DAY, 1, @TO_DATE))
            AND (@APPLICATION_STATUS IS NULL
                 OR A.APPLICATION_STATUS = @APPLICATION_STATUS)
            AND (@PAYMENT_STATUS IS NULL
                 OR A.PAYMENT_STATUS = @PAYMENT_STATUS)
            AND @ROUTE_ID IS NULL
            AND @OBJECTION_FILTER = 'ANY';
    END;

    /* =====================================================
       4. VEHICLE REPLACEMENT
       Source: STA_VEHICLE_REPLACE_APPLICATION_HDR
       ===================================================== */

    IF @APPLICATION_TYPE = 'REPLACEMENT'
    BEGIN
        INSERT INTO #APPLICATION_REPORT
        (
            APPLICATION_TYPE, REPORT_CATEGORY, APP_ID,
            APPLICATION_NUMBER, APPLICATION_DATE,
            APPLICATION_STATUS, PAYMENT_STATUS,
            APPLICANT_NAME, REGISTRATION_NUMBER,
            OLD_REGISTRATION_NUMBER, MAKER_MODEL,
            PERMIT_NUMBER,
            FITNESS_VALID_UPTO, TAX_PAID_UPTO,
            INSURANCE_VALID_UPTO, POLLUTION_VALID_UPTO,
            OLD_INSURANCE_VALID_UPTO,
            OLD_POLLUTION_VALID_UPTO,
            OLD_FITNESS_VALID_UPTO,
            OLD_TAX_VALID_UPTO,
            APPLICATION_FEE, FEE_PAID_ON,
            TRANSACTION_ID,
            FINAL_REMARKS, STA_DECISION,
            APPROVED_ON, APPROVED_BY,
            VERIFIED_ON, VERIFIED_BY
        )
        SELECT
            'REPLACEMENT',
            'VEHICLE_REPLACEMENT',
            A.APP_ID,
            A.APPLICATION_NUMBER,
            A.CREATED_ON,
            A.APPLICATION_STATUS,
            A.PAYMENT_STATUS,
            A.OWNER_NAME,
            A.REGISTRATION_NUMBER,
            A.OLD_REGISTRATION_NUMBER,
            A.MAKER_MODEL,
            A.PERMIT_NUMBER,
            A.FITNESS_VALID_UPTO,
            A.TAX_PAID_UPTO,
            A.IC_VALID_UPTO,
            A.PC_VALID_UPTO,
            A.OLD_INSURANCE_VALID_UPTO,
            A.OLD_POLLUTION_VALID_UPTO,
            A.OLD_FITNESS_VALID_UPTO,
            A.OLD_JHT_TAX_TOKEN_VALID_UPTO,
            TRY_CONVERT(DECIMAL(18,2), A.FEE),
            A.FEE_PAID_ON,
            A.FEE_PAY_TRANSACTION_ID,
            COALESCE(
                NULLIF(A.SO_VERIFY_COMMENTS, ''),
                NULLIF(A.AST_VERIFY_COMMENTS, ''),
                NULLIF(A.VERIFY_COMMENTS, '')
            ),
            A.APPLICATION_STATUS,
            A.APPROVED_ON,
            A.APPROVED_BY,
            A.VERIFIED_ON,
            A.VERIFIED_BY
        FROM dbo.STA_VEHICLE_REPLACE_APPLICATION_HDR A
        WHERE
            (@FROM_DATE IS NULL OR A.CREATED_ON >= @FROM_DATE)
            AND (@TO_DATE IS NULL OR A.CREATED_ON < DATEADD(DAY, 1, @TO_DATE))
            AND (@APPLICATION_STATUS IS NULL
                 OR A.APPLICATION_STATUS = @APPLICATION_STATUS)
            AND (@PAYMENT_STATUS IS NULL
                 OR A.PAYMENT_STATUS = @PAYMENT_STATUS)
            AND @ROUTE_ID IS NULL
            AND @OBJECTION_FILTER = 'ANY';
    END;

    /* =====================================================
       5. TRANSFER OF PERMIT
       Source: STA_TRANSFER_PERMIT_APPLICATION_HDR
       ===================================================== */

    IF @APPLICATION_TYPE IN ('ALL', 'TRANSFER')
    BEGIN
        INSERT INTO #APPLICATION_REPORT
        (
            APPLICATION_TYPE, REPORT_CATEGORY, APP_ID,
            APPLICATION_NUMBER, APPLICATION_DATE,
            APPLICATION_STATUS, PAYMENT_STATUS,
            APPLICANT_NAME, REGISTRATION_NUMBER,
            MAKER_MODEL, ROUTE_ID, ROUTE, PERMIT_NUMBER,
            PERMIT_VALID_FROM, PERMIT_VALID_UPTO,
            FITNESS_VALID_UPTO, TAX_PAID_UPTO,
            INSURANCE_VALID_UPTO, POLLUTION_VALID_UPTO,
            FC_VALID_UPTO,
            APPLICATION_FEE, FEE_PAID_ON,
            TRANSACTION_ID,
            FINAL_REMARKS, STA_DECISION,
            APPROVED_ON, APPROVED_BY,
            VERIFIED_ON, VERIFIED_BY
        )
        SELECT
            'TRANSFER',
            'PERMIT_TRANSFER',
            A.APP_ID,
            A.APPLICATION_NUMBER,
            A.CREATED_ON,
            A.APPLICATION_STATUS,
            A.PAYMENT_STATUS,
            A.OWNER_NAME,
            A.REGISTRATION_NUMBER,
            A.MAKER_MODEL,
            P.ROUTE_ID,
            R.ROUTE_NAME,
            A.PERMIT_NUMBER,
            NULL,
            NULL,
            A.FITNESS_VALID_UPTO,
            A.TAX_PAID_UPTO,
            A.IC_VALID_UPTO,
            A.PC_VALID_UPTO,
            A.FC_VALID_UPTO,
            TRY_CONVERT(DECIMAL(18,2), A.FEE),
            A.FEE_PAID_ON,
            A.FEE_PAY_TRANSACTION_ID,
            COALESCE(
                NULLIF(A.SO_VERIFY_COMMENTS, ''),
                NULLIF(A.AST_VERIFY_COMMENTS, ''),
                NULLIF(A.VERIFY_COMMENTS, '')
            ),
            A.APPLICATION_STATUS,
            A.APPROVED_ON,
            A.APPROVED_BY,
            A.VERIFIED_ON,
            A.VERIFIED_BY
        FROM dbo.STA_TRANSFER_PERMIT_APPLICATION_HDR A
        LEFT JOIN dbo.STA_PERMIT_APPLICATION_HDR P
            ON P.PERMIT_NUMBER = A.PERMIT_NUMBER
        LEFT JOIN dbo.STA_ROUTE_MSTR R
            ON R.ROUTE_ID = P.ROUTE_ID
        WHERE
            (@FROM_DATE IS NULL OR A.CREATED_ON >= @FROM_DATE)
            AND (@TO_DATE IS NULL OR A.CREATED_ON < DATEADD(DAY, 1, @TO_DATE))
            AND (@APPLICATION_STATUS IS NULL
                 OR A.APPLICATION_STATUS = @APPLICATION_STATUS)
            AND (@PAYMENT_STATUS IS NULL
                 OR A.PAYMENT_STATUS = @PAYMENT_STATUS)
            AND @ROUTE_ID IS NULL
            AND @OBJECTION_FILTER = 'ANY';
    END;

    /* =====================================================
       FINAL REPORT RESULT
       ===================================================== */

    SELECT
        ROW_NUMBER() OVER
        (
            ORDER BY APPLICATION_DATE DESC, APP_ID DESC
        ) AS SERIAL_NUMBER,
        *
    FROM #APPLICATION_REPORT
    WHERE UPPER(LTRIM(RTRIM(ISNULL(APPLICATION_STATUS, '')))) <> 'WITHDRAW'
    ORDER BY APPLICATION_DATE DESC, APP_ID DESC;

END;