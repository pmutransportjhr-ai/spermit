using SoftEra.JHT.Infrastructure;
using System;
using System.Data;
using System.Data.SqlClient;
using System.Text.RegularExpressions;
using System.Web;
using System.Web.UI;

public partial class UserForgotPassword : System.Web.UI.Page
{
    private const string ResetProcedure = "USER_FORGOT_PASSWORD_RESET";

    protected void Page_PreInit(object sender, EventArgs e)
    {
        Page.ViewStateUserKey = Session.SessionID;
        Response.Cache.SetCacheability(HttpCacheability.NoCache);
        Response.Cache.SetNoStore();
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        if (!IsPostBack)
        {
            pnlClearSensitiveFields();
        }
    }

    private void pnlClearSensitiveFields()
    {
        txtNewPassword.Text = string.Empty;
        txtConfirmPassword.Text = string.Empty;
    }

    protected void btnResetPassword_Click(object sender, EventArgs e)
    {
        lblMessage.Text = string.Empty;

        string userType = (ddlType.SelectedValue ?? string.Empty).Trim();
        string loginId = (txtLoginId.Text ?? string.Empty).Trim();
        string email = (txtEmail.Text ?? string.Empty).Trim();
        string newPassword = txtNewPassword.Text ?? string.Empty;
        string confirmPassword = txtConfirmPassword.Text ?? string.Empty;

        if (userType != "STA" && userType != "RTA")
        {
            ShowMessage("Please select STA or RTA user type.", true);
            return;
        }

        if (loginId.Length == 0 || loginId.Length > 150)
        {
            ShowMessage("Please enter a valid Login ID.", true);
            return;
        }

        if (email.Length == 0 || email.Length > 100 ||
            !Regex.IsMatch(email, @"\A[^\s@]+@[^\s@]+\.[^\s@]+\z"))
        {
            ShowMessage("Please enter a valid registered email address.", true);
            return;
        }

        if (!IsStrongPassword(newPassword))
        {
            ShowMessage("Password must be 8-20 characters and contain at least one uppercase letter, one lowercase letter, one number and one special character.", true);
            return;
        }

        if (!string.Equals(newPassword, confirmPassword, StringComparison.Ordinal))
        {
            ShowMessage("New password and confirm password do not match.", true);
            return;
        }

        string salt = Convert.ToString(System.Configuration.ConfigurationManager.AppSettings["SecurityKey"]);
        if (string.IsNullOrEmpty(salt))
        {
            ShowMessage("Password security configuration is unavailable. Please contact the system administrator.", true);
            return;
        }

        try
        {
            // Preserve the existing Login.aspx hashing sequence:
            // SHA512(SHA512(SHA512(plain password) + salt) + salt)
            string firstHash = hashcodegenerate.GetSHA512(newPassword);
            string browserHash = hashcodegenerate.GetSHA512(firstHash + salt);
            string storedPasswordHash = hashcodegenerate.GetSHA512(browserHash + salt);

            SqlParameter[] parameters = new SqlParameter[]
            {
                new SqlParameter("@TYPE", SqlDbType.VarChar, 3) { Value = userType },
                new SqlParameter("@LOGIN_ID", SqlDbType.VarChar, 150) { Value = loginId },
                new SqlParameter("@EMAIL_ID", SqlDbType.VarChar, 100) { Value = email },
                new SqlParameter("@PASSWORD", SqlDbType.NVarChar, 128) { Value = storedPasswordHash }
            };

            object result = SQLHelper.ExecuteScalar(
                SQLHelper.GetConnString(),
                CommandType.StoredProcedure,
                ResetProcedure,
                parameters);

            string status = Convert.ToString(result);
            if (string.Equals(status, "SUCCESS", StringComparison.OrdinalIgnoreCase))
            {
                txtNewPassword.Text = string.Empty;
                txtConfirmPassword.Text = string.Empty;
                txtLoginId.Text = string.Empty;
                txtEmail.Text = string.Empty;
                ddlType.SelectedIndex = 0;
                ShowMessage("Your password has been reset successfully. You can now log in with your new password.", false);
            }
            else if (string.Equals(status, "PASSWORD_REUSED", StringComparison.OrdinalIgnoreCase))
            {
                ShowMessage("Please choose a password that you have not used recently.", true);
            }
            else
            {
                // Keep the response generic to avoid revealing which account detail matched.
                ShowMessage("The supplied details could not be verified, or the account is not eligible for password reset.", true);
            }
        }
        catch (Exception ex)
        {
            System.Diagnostics.Trace.TraceError("UserForgotPassword reset error: " + ex.ToString());
            ShowMessage("Unable to reset the password right now. Please try again later.", true);
        }
    }

    private bool IsStrongPassword(string password)
    {
        return !string.IsNullOrEmpty(password) &&
            Regex.IsMatch(password, @"\A(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*#?&]).{8,20}\z");
    }

    private void ShowMessage(string message, bool isError)
    {
        lblMessage.Text = HttpUtility.HtmlEncode(message);
        lblMessage.CssClass = "message " + (isError
            ? "alert alert-danger"
            : "alert alert-success");
    }
}
