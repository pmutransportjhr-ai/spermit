/*
    Spermit - User self-service password reset
    Procedure: dbo.USER_FORGOT_PASSWORD_RESET

    Required existing columns:
      STA_USER_MSTR / RTA_USER_MSTR:
        EMPLOYEE_ID, LOGIN_ID, EMAIL_ID, PASSWORD, STATUS,
        MODIFIED_BY, MODIFIED_ON, FAILED_LOGIN_ATTEMPTS, LOCKED_UNTIL

      USER_PASSWORD_HISTORY:
        EMPLOYEE_ID (currently varchar(max)),
        USER_TYPE (currently varchar(150)),
        PASSWORD (currently nvarchar(max))

    No OTP is used. Username + registered email is the identity check.
    Review the security implications before production deployment.
*/
CREATE OR ALTER PROCEDURE dbo.USER_FORGOT_PASSWORD_RESET
(
    @TYPE       VARCHAR(3),
    @LOGIN_ID   VARCHAR(150),
    @EMAIL_ID   VARCHAR(100),
    @PASSWORD   NVARCHAR(128)
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE
        @EMPLOYEE_ID INT,
        @CURRENT_PASSWORD NVARCHAR(MAX),
        @MATCH_COUNT INT = 0,
        @NOW DATETIME2(0) = SYSDATETIME(),
        @EMPLOYEE_ID_TEXT VARCHAR(20);

    IF @TYPE NOT IN ('STA', 'RTA')
       OR NULLIF(LTRIM(RTRIM(@LOGIN_ID)), '') IS NULL
       OR NULLIF(LTRIM(RTRIM(@EMAIL_ID)), '') IS NULL
       OR NULLIF(@PASSWORD, N'') IS NULL
    BEGIN
        SELECT 'INVALID_DETAILS' AS RESET_STATUS;
        RETURN;
    END;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF @TYPE = 'STA'
        BEGIN
            SELECT @MATCH_COUNT = COUNT(*)
            FROM dbo.STA_USER_MSTR WITH (UPDLOCK, HOLDLOCK)
            WHERE UPPER(LTRIM(RTRIM(LOGIN_ID))) = UPPER(LTRIM(RTRIM(@LOGIN_ID)))
              AND UPPER(LTRIM(RTRIM(EMAIL_ID))) = UPPER(LTRIM(RTRIM(@EMAIL_ID)))
              AND STATUS = 'Active';

            IF @MATCH_COUNT = 1
            BEGIN
                SELECT
                    @EMPLOYEE_ID = EMPLOYEE_ID,
                    @CURRENT_PASSWORD = PASSWORD
                FROM dbo.STA_USER_MSTR WITH (UPDLOCK, HOLDLOCK)
                WHERE UPPER(LTRIM(RTRIM(LOGIN_ID))) = UPPER(LTRIM(RTRIM(@LOGIN_ID)))
                  AND UPPER(LTRIM(RTRIM(EMAIL_ID))) = UPPER(LTRIM(RTRIM(@EMAIL_ID)))
                  AND STATUS = 'Active';
            END;
        END
        ELSE
        BEGIN
            SELECT @MATCH_COUNT = COUNT(*)
            FROM dbo.RTA_USER_MSTR WITH (UPDLOCK, HOLDLOCK)
            WHERE UPPER(LTRIM(RTRIM(LOGIN_ID))) = UPPER(LTRIM(RTRIM(@LOGIN_ID)))
              AND UPPER(LTRIM(RTRIM(EMAIL_ID))) = UPPER(LTRIM(RTRIM(@EMAIL_ID)))
              AND STATUS = 'Active';

            IF @MATCH_COUNT = 1
            BEGIN
                SELECT
                    @EMPLOYEE_ID = EMPLOYEE_ID,
                    @CURRENT_PASSWORD = PASSWORD
                FROM dbo.RTA_USER_MSTR WITH (UPDLOCK, HOLDLOCK)
                WHERE UPPER(LTRIM(RTRIM(LOGIN_ID))) = UPPER(LTRIM(RTRIM(@LOGIN_ID)))
                  AND UPPER(LTRIM(RTRIM(EMAIL_ID))) = UPPER(LTRIM(RTRIM(@EMAIL_ID)))
                  AND STATUS = 'Active';
            END;
        END;

        IF @MATCH_COUNT <> 1 OR @EMPLOYEE_ID IS NULL
        BEGIN
            COMMIT TRANSACTION;
            SELECT 'INVALID_DETAILS' AS RESET_STATUS;
            RETURN;
        END;

        SET @EMPLOYEE_ID_TEXT = CONVERT(VARCHAR(20), @EMPLOYEE_ID);

        -- Prevent reuse of the current password or any of the three most
        -- recently retained historical passwords.
        IF @CURRENT_PASSWORD = @PASSWORD
           OR EXISTS
           (
               SELECT 1
               FROM
               (
                   SELECT TOP (3) PASSWORD
                   FROM dbo.USER_PASSWORD_HISTORY WITH (UPDLOCK, HOLDLOCK)
                   WHERE EMPLOYEE_ID = @EMPLOYEE_ID_TEXT
                     AND USER_TYPE = @TYPE
                   ORDER BY ID DESC
               ) H
               WHERE H.PASSWORD = @PASSWORD
           )
        BEGIN
            COMMIT TRANSACTION;
            SELECT 'PASSWORD_REUSED' AS RESET_STATUS;
            RETURN;
        END;

        -- Preserve the old password in history before replacing it.
        IF NULLIF(@CURRENT_PASSWORD, N'') IS NOT NULL
        BEGIN
            INSERT INTO dbo.USER_PASSWORD_HISTORY
                (EMPLOYEE_ID, USER_TYPE, PASSWORD)
            VALUES
                (@EMPLOYEE_ID_TEXT, @TYPE, @CURRENT_PASSWORD);
        END;

        IF @TYPE = 'STA'
        BEGIN
            UPDATE dbo.STA_USER_MSTR
            SET
                PASSWORD = @PASSWORD,
                MODIFIED_ON = @NOW,
                FAILED_LOGIN_ATTEMPTS = 0,
                LOCKED_UNTIL = NULL,
                FORGOT_PASS_CODE = NULL,
                FORGOT_PASS_CODE_EXPIRES_ON = NULL
            WHERE EMPLOYEE_ID = @EMPLOYEE_ID
              AND STATUS = 'Active';
        END
        ELSE
        BEGIN
            UPDATE dbo.RTA_USER_MSTR
            SET
                PASSWORD = @PASSWORD,
                MODIFIED_ON = @NOW,
                FAILED_LOGIN_ATTEMPTS = 0,
                LOCKED_UNTIL = NULL,
                FORGOT_PASS_CODE = NULL,
                FORGOT_PASS_CODE_EXPIRES_ON = NULL
            WHERE EMPLOYEE_ID = @EMPLOYEE_ID
              AND STATUS = 'Active';
        END;

        IF @@ROWCOUNT <> 1
        BEGIN
            THROW 50001, 'Password reset did not update exactly one account.', 1;
        END;

        COMMIT TRANSACTION;
        SELECT 'SUCCESS' AS RESET_STATUS;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
