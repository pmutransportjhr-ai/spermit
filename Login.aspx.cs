using SoftEra.JHT.Infrastructure;
using System;
using System.Data;
using System.Data.SqlClient;
using System.Web;
using System.Web.UI;
using System.Configuration;
using System.Text.RegularExpressions;
using System.Security.Cryptography;
using System.Collections;


public partial class Login : System.Web.UI.Page
{
    string randumid = "";
    Random random = new Random();

    protected void Page_PreInit(object sender, EventArgs e)
    {
        Page.ViewStateUserKey = Session.SessionID;
        Response.Cache.SetCacheability(HttpCacheability.NoCache);
        Response.Cache.SetNoStore();
        Page.Theme = "";
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        if (!Page.IsPostBack)
        {
            txtLogin.Focus();
            Session["salt"] = ConfigurationManager.AppSettings["SecurityKey"];
            GenerateServerCaptcha();
        }
    }

    protected void btnCaptchaRefresh_Click(object sender, EventArgs e)
    {
        GenerateServerCaptcha();
    }

    private void GenerateServerCaptcha()
    {
        const string alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz123456789";
        byte[] randomBytes = new byte[6];
        using (RandomNumberGenerator generator = RandomNumberGenerator.Create())
            generator.GetBytes(randomBytes);

        char[] code = new char[6];
        for (int i = 0; i < code.Length; i++)
            code[i] = alphabet[randomBytes[i] % alphabet.Length];

        string captcha = new string(code);
        Session["LoginCaptcha"] = captcha;
        imgCaptcha.Text = captcha;
    }

    protected void btnLogin_Click1(object sender, EventArgs e)
    {
        try
        {
            login();
        }
        catch (Exception)
        {
            ShowLoginMessage("Unable to process login right now. Please try again later.");
        }
    }

    private void ShowLoginMessage(string message)
    {
        string safeMessage = HttpUtility.JavaScriptStringEncode(message ?? "Login failed.");
        ScriptManager.RegisterStartupScript(this, GetType(), Guid.NewGuid().ToString(),
            "alert('" + safeMessage + "');", true);
    }

    public void login()
    {
        string loginId = (txtLogin.Text ?? string.Empty).Trim();
        string userType = ddlType.SelectedValue;
        string browser = Request.Browser == null ? string.Empty : Request.Browser.Browser;
        string browserHash = hfpwd.Value ?? string.Empty;
        string salt = Convert.ToString(Session["salt"]);
        string submittedCaptcha = Convert.ToString(Request.Form["txtCaptcha"]);
        string expectedCaptcha = Convert.ToString(Session["LoginCaptcha"]);

        if (string.IsNullOrEmpty(expectedCaptcha) ||
            !string.Equals(submittedCaptcha.Trim(), expectedCaptcha, StringComparison.Ordinal))
        {
            GenerateServerCaptcha();
            ShowLoginMessage("Invalid security captcha. Please try again.");
            return;
        }
        GenerateServerCaptcha();

        if (userType != "STA" && userType != "RTA")
        {
            ShowLoginMessage("Please select a valid user type.");
            return;
        }

        if (loginId.Length == 0 || loginId.Length > 150 ||
            !Regex.IsMatch(browserHash, @"\A[0-9a-fA-F]{128}\z") ||
            string.IsNullOrEmpty(salt))
        {
            ShowLoginMessage("Please enter valid login details.");
            return;
        }

        string passwordHash = hashcodegenerate.GetSHA512(browserHash + salt);
        SqlParameter[] parameters = new SqlParameter[2];
        parameters[0] = new SqlParameter("@LOGIN_ID", SqlDbType.VarChar, 150) { Value = loginId };
        parameters[1] = new SqlParameter("@PASSWORD", SqlDbType.NVarChar, -1) { Value = passwordHash };

        DataSet dsUser = SQLHelper.ExecuteDataset(SQLHelper.GetConnString(), CommandType.StoredProcedure,
            userType == "STA" ? "STA_SP_LOGIN_VALIDATE_USER" : "RTA_SP_LOGIN_VALIDATE_USER", parameters);

        if (dsUser == null || dsUser.Tables.Count == 0 || dsUser.Tables[0].Rows.Count == 0)
        {
            ShowLoginMessage("Sorry! Invalid Login Details.");
            return;
        }

        DataRow user = dsUser.Tables[0].Rows[0];
        Session.Clear();
        Session["EMPLOYEE_ID"] = Convert.ToString(user["EMPLOYEE_ID"]);
        Session["EMPLOYEE_NAME"] = Convert.ToString(user["EMPLOYEE_NAME"]);
        Session["EMAIL_ID"] = Convert.ToString(user["EMAIL_ID"]);
        Session["DEPARTMENT"] = Convert.ToString(user["DEPARTMENT"]);
        Session["DESIGNATION"] = Convert.ToString(user["DESIGNATION"]);
        Session["STATUS"] = Convert.ToString(user["STATUS"]);
        Session["USER_TYPE"] = Convert.ToString(user["USER_TYPE"]);
        Session["RTO_CODE"] = Convert.ToString(user["RTO_CODE"]);
        Session["RTO_NAME"] = userType == "RTA" && dsUser.Tables[0].Columns.Contains("RTO_NAME")
            ? Convert.ToString(user["RTO_NAME"]) : string.Empty;
        Session["USER_LABEL"] = userType == "STA"
            ? (dsUser.Tables[0].Columns.Contains("USER_LABEL") ? Convert.ToString(user["USER_LABEL"]) : string.Empty)
            : (dsUser.Tables[0].Columns.Contains("USER_LEVEL") ? Convert.ToString(user["USER_LEVEL"]) : string.Empty);
        Session["BROWSER"] = browser;
        Session["USER_TYPES"] = userType;
        Session["USER_ROLE"] = string.IsNullOrWhiteSpace(Convert.ToString(user["USER_ROLE"]))
            ? "One" : Convert.ToString(user["USER_ROLE"]);
        Session["salt"] = salt;

        string sessionResult = ValidateSession.ValidateUserSession(
            Convert.ToString(user["EMPLOYEE_ID"]), getclientIP(), userType, browser);

        if (sessionResult == "Success")
        {
            RotateSessionAndRedirect(userType);
            return;
        }

        string nextCaptcha = Convert.ToString(Session["LoginCaptcha"]);
        Session.Clear();
        Session["salt"] = salt;
        Session["LoginCaptcha"] = nextCaptcha;
        if (sessionResult.IndexOf("already logged in", StringComparison.OrdinalIgnoreCase) >= 0)
            ShowLoginMessage("Sorry, you are already logged in from another browser or system.");
        else
            ShowLoginMessage("Unable to validate your session. Please try again later.");
    }

    private void RotateSessionAndRedirect(string userType)
    {
        // Transfer authenticated session values to a freshly generated session ID.
        // Global.Session_Start consumes this one-time server-side handoff.
        Hashtable sessionValues = new Hashtable();
        for (int i = 0; i < Session.Count; i++)
        {
            string key = Session.Keys[i];
            sessionValues[key] = Session[key];
        }

        System.Web.SessionState.SessionIDManager manager =
            new System.Web.SessionState.SessionIDManager();
        string newSessionId = manager.CreateSessionID(Context);
        string cacheKey = "Spermit.AuthSession." + newSessionId;

        System.Web.HttpRuntime.Cache.Insert(
            cacheKey, sessionValues, null,
            DateTime.UtcNow.AddMinutes(2),
            System.Web.Caching.Cache.NoSlidingExpiration);

        Session.Clear();
        Session.Abandon();

        bool redirected;
        bool cookieAdded;
        manager.SaveSessionID(Context, newSessionId, out redirected, out cookieAdded);

        Response.Redirect(
            userType == "STA" ? "STA-DASHBOARD.aspx" : "RTA-DASHBOARD.aspx",
            false);
        Context.ApplicationInstance.CompleteRequest();
    }

    protected void btnFP_Click(object sender, EventArgs e)
    {
        Response.Redirect("UserForgotPassword.aspx", false);
        Context.ApplicationInstance.CompleteRequest();
    }

    protected void btnBack_Click(object sender, EventArgs e)
    {
        Response.Redirect("PermitHomePage.aspx");
    }

    public static string getclientIP()
    {
        // Trust forwarded headers only after a trusted-proxy allow-list is configured.
        return Convert.ToString(HttpContext.Current.Request.ServerVariables["REMOTE_ADDR"]);
    }
}
