using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;
using System.Data;
using System.Data.SqlClient;
using SoftEra.JHT.Infrastructure;
using System.IO;
using System.Configuration;

public partial class JHT_STA_CHANGE_PASSWORD : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        string employeeId = Convert.ToString(Session["EMPLOYEE_ID"]);
        string employeeName = Convert.ToString(Session["EMPLOYEE_NAME"]);
        string userRole = Convert.ToString(Session["USER_ROLE"]);
        string userType = Convert.ToString(Session["USER_TYPE"]);

        if (string.IsNullOrWhiteSpace(employeeId) ||
            string.IsNullOrWhiteSpace(employeeName) ||
            string.IsNullOrWhiteSpace(userRole) ||
            userType != "STA")
        {
            Response.Redirect("Login.aspx", true);
            return;
        }

        if (!Page.IsPostBack)
        {
            Session["salt"] = ConfigurationManager.AppSettings["SecurityKey"];
            if (string.IsNullOrEmpty(Convert.ToString(Session["salt"])))
                Response.Redirect("Login.aspx", true);
        }
    }

    protected void btnSave_Click(object sender, EventArgs e)
    {
        string salt = Convert.ToString(Session["salt"]);
        string oldBrowserHash = hfpwdold.Value ?? string.Empty;
        string newBrowserHash = hfpwd.Value ?? string.Empty;

        try
        {
            if (string.IsNullOrEmpty(salt) ||
                !System.Text.RegularExpressions.Regex.IsMatch(oldBrowserHash, @"\A[0-9a-fA-F]{128}\z") ||
                !System.Text.RegularExpressions.Regex.IsMatch(newBrowserHash, @"\A[0-9a-fA-F]{128}\z"))
            {
                ShowPasswordMessage("Please enter valid password details.");
                return;
            }

            // The stored password hash is never fetched into a hidden field.
            // The database verifies the old hash and updates history atomically.
            string oldPasswordHash = hashcodegenerate.GetSHA512(oldBrowserHash + salt);
            string newPasswordHash = hashcodegenerate.GetSHA512(newBrowserHash + salt);

            SqlParameter[] parameters = new SqlParameter[4];
            parameters[0] = new SqlParameter("@EMPLOYEE_ID", SqlDbType.NVarChar, 50)
                { Value = Convert.ToString(Session["EMPLOYEE_ID"]) };
            parameters[1] = new SqlParameter("@OLD_PASSWORD", SqlDbType.NVarChar, 128)
                { Value = oldPasswordHash };
            parameters[2] = new SqlParameter("@PASSWORD", SqlDbType.NVarChar, 128)
                { Value = newPasswordHash };
            parameters[3] = new SqlParameter("@MODE", SqlDbType.VarChar, 20)
                { Value = "EDIT_PSD" };

            DataSet data = SQLHelper.ExecuteDataset(
                SQLHelper.GetConnString(), CommandType.StoredProcedure,
                "STA_USER_MSTR_AED", parameters);

            string resultMessage = data != null && data.Tables.Count > 0 &&
                data.Tables[0].Rows.Count > 0
                ? Convert.ToString(data.Tables[0].Rows[0]["MSG"]) : string.Empty;

            if (resultMessage.IndexOf("Success", StringComparison.OrdinalIgnoreCase) >= 0)
                ShowPasswordMessage("Password changed successfully.");
            else if (resultMessage.IndexOf("OldPassword", StringComparison.OrdinalIgnoreCase) >= 0)
                ShowPasswordMessage("Old password does not match.");
            else if (resultMessage.IndexOf("Reuse", StringComparison.OrdinalIgnoreCase) >= 0)
                ShowPasswordMessage("Please choose a password you have not used recently.");
            else
                ShowPasswordMessage("Password was not changed. Please try again or contact the administrator.");
        }
        catch (Exception)
        {
            ShowPasswordMessage("Unable to change the password right now. Please contact the administrator.");
        }
    }

    private void ShowPasswordMessage(string message)
    {
        string safeMessage = HttpUtility.JavaScriptStringEncode(message);
        ScriptManager.RegisterStartupScript(this, GetType(), Guid.NewGuid().ToString(),
            "alert('" + safeMessage + "');window.location='" + "STA-DASHBOARD.aspx" + "';", true);
    }
}