using System;
using System.Web.UI;

public partial class STA_MEETING_REPORT : Page
{
    protected void Page_Init(object sender, EventArgs e)
    {
        // Keep this page restricted to the STA Super Admin role.
        string employeeId = Convert.ToString(Session["EMPLOYEE_ID"]);
        string employeeName = Convert.ToString(Session["EMPLOYEE_NAME"]);
        string userRole = Convert.ToString(Session["USER_ROLE"]);
        string userType = Convert.ToString(Session["USER_TYPE"]);

        if (String.IsNullOrWhiteSpace(employeeId) ||
            String.IsNullOrWhiteSpace(employeeName) ||
            String.IsNullOrWhiteSpace(userRole) ||
            userType != "STA" ||
            !String.Equals(userRole, "Super Admin", StringComparison.OrdinalIgnoreCase))
        {
            Response.Redirect("Login.aspx", true);
            return;
        }
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        if (!IsPostBack)
        {
            txtFromDate.Text = DateTime.Today.AddMonths(-1).ToString("yyyy-MM-dd");
            txtToDate.Text = DateTime.Today.ToString("yyyy-MM-dd");
            litReportMessage.Text = "Select a date range and filters, then choose Generate Report. The report data connection will be enabled after the approved STA meeting-report stored procedure and its output columns are confirmed.";
        }
    }

    protected void btnGenerate_Click(object sender, EventArgs e)
    {
        DateTime fromDate;
        DateTime toDate;
        if (!DateTime.TryParse(txtFromDate.Text, out fromDate) ||
            !DateTime.TryParse(txtToDate.Text, out toDate))
        {
            ShowMessage("Please select valid From and To dates.");
            return;
        }

        if (fromDate.Date > toDate.Date)
        {
            ShowMessage("From Date cannot be later than To Date.");
            return;
        }

        // Intentionally no SQL call until the production procedure contract is supplied.
        // This avoids guessing table columns, objection rules, payment states or approval history.
        ShowMessage("Filters are ready. The report query will be connected once the STA meeting-report stored procedure and result-set schema are confirmed.");
    }

    protected void btnReset_Click(object sender, EventArgs e)
    {
        txtFromDate.Text = DateTime.Today.AddMonths(-1).ToString("yyyy-MM-dd");
        txtToDate.Text = DateTime.Today.ToString("yyyy-MM-dd");
        ddlApplicationType.SelectedValue = "ALL";
        ddlApplicationStatus.SelectedValue = "ALL";
        ddlObjectionCategory.SelectedValue = "ALL";
        txtRoute.Text = String.Empty;
        pnlReportResults.Visible = false;
        ShowMessage("Filters have been reset. Select a date range and choose Generate Report.");
    }

    private void ShowMessage(string message)
    {
        pnlReportMessage.Visible = true;
        litReportMessage.Text = Server.HtmlEncode(message);
        pnlReportResults.Visible = false;
    }
}