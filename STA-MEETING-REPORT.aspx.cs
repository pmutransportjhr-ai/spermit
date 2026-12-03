using System;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Text;
using System.Web;
using System.Web.UI;

public partial class STA_MEETING_REPORT : Page
{
    protected void Page_Init(object sender, EventArgs e)
    {
        string employeeId = Convert.ToString(Session["EMPLOYEE_ID"]);
        string employeeName = Convert.ToString(Session["EMPLOYEE_NAME"]);
        string userRole = Convert.ToString(Session["USER_ROLE"]);
        string userType = Convert.ToString(Session["USER_TYPE"]);

        if (String.IsNullOrWhiteSpace(employeeId) ||
            String.IsNullOrWhiteSpace(employeeName) ||
            !String.Equals(userType, "STA", StringComparison.OrdinalIgnoreCase) ||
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
            pnlReportMessage.Visible = false;
            pnlReportResults.Visible = false;
        }
    }

    protected void btnGenerate_Click(object sender, EventArgs e)
    {
        DateTime fromDate;
        DateTime toDate;

        if (!DateTime.TryParseExact(txtFromDate.Text, "yyyy-MM-dd",
                CultureInfo.InvariantCulture, DateTimeStyles.None, out fromDate) ||
            !DateTime.TryParseExact(txtToDate.Text, "yyyy-MM-dd",
                CultureInfo.InvariantCulture, DateTimeStyles.None, out toDate))
        {
            ShowMessage("Please select valid From and To dates.");
            return;
        }

        if (fromDate.Date > toDate.Date)
        {
            ShowMessage("From Date cannot be later than To Date.");
            return;
        }

        int? routeId = null;
        if (!String.IsNullOrWhiteSpace(txtRoute.Text))
        {
            int parsedRouteId;
            if (!Int32.TryParse(txtRoute.Text.Trim(), out parsedRouteId) || parsedRouteId <= 0)
            {
                ShowMessage("Enter a valid numeric Route ID. The stored procedure accepts @ROUTE_ID as an integer.");
                return;
            }
            routeId = parsedRouteId;
        }

        string applicationType = MapApplicationType(ddlApplicationType.SelectedValue);
        string objectionFilter = MapObjectionFilter(ddlObjectionCategory.SelectedValue);

        try
        {
            string connectionString = ConfigurationManager.ConnectionStrings["connectionstring"].ConnectionString;
            if (String.IsNullOrWhiteSpace(connectionString))
                throw new ConfigurationErrorsException("Connection string 'connectionstring' was not found in web.config.");

            DataTable report = new DataTable();
            using (SqlConnection connection = new SqlConnection(connectionString))
            using (SqlCommand command = new SqlCommand("dbo.SP_STA_APPLICATION_REPORT", connection))
            using (SqlDataAdapter adapter = new SqlDataAdapter(command))
            {
                command.CommandType = CommandType.StoredProcedure;
                command.CommandTimeout = 120;

                command.Parameters.Add("@APPLICATION_TYPE", SqlDbType.VarChar, 30).Value = applicationType;
                command.Parameters.Add("@FROM_DATE", SqlDbType.Date).Value = fromDate.Date;
                command.Parameters.Add("@TO_DATE", SqlDbType.Date).Value = toDate.Date;
                command.Parameters.Add("@APPLICATION_STATUS", SqlDbType.VarChar, 50).Value =
                    ddlApplicationStatus.SelectedValue == "ALL"
                        ? (object)DBNull.Value : ddlApplicationStatus.SelectedValue;
                command.Parameters.Add("@PAYMENT_STATUS", SqlDbType.VarChar, 50).Value = DBNull.Value;
                command.Parameters.Add("@ROUTE_ID", SqlDbType.Int).Value =
                    routeId.HasValue ? (object)routeId.Value : DBNull.Value;
                command.Parameters.Add("@OBJECTION_FILTER", SqlDbType.VarChar, 20).Value = objectionFilter;

                adapter.Fill(report);
            }

            if (!report.Columns.Contains("SERIAL_NUMBER") ||
                !report.Columns.Contains("APPLICATION_NUMBER") ||
                !report.Columns.Contains("APPLICATION_DATE"))
            {
                throw new DataException("The stored procedure returned an unexpected result set. Expected SERIAL_NUMBER, APPLICATION_NUMBER and APPLICATION_DATE columns.");
            }

            BindReport(report);
        }
        catch (SqlException ex)
        {
            pnlReportResults.Visible = false;
            ShowMessage("Unable to generate the report. Please verify that dbo.SP_STA_APPLICATION_REPORT exists, compiles successfully, and its source columns match the database. SQL error: " + ex.Message);
        }
        catch (Exception ex)
        {
            pnlReportResults.Visible = false;
            ShowMessage("Unable to generate the report: " + ex.Message);
        }
    }

    private string MapApplicationType(string value)
    {
        switch ((value ?? "ALL").ToUpperInvariant())
        {
            case "NEW_PERMIT": return "NEW";
            case "RENEWAL": return "RENEWAL";
            case "SURRENDER": return "SURRENDER";
            case "VEHICLE_REPLACEMENT": return "REPLACEMENT";
            case "PERMIT_TRANSFER": return "TRANSFER";
            default: return "ALL";
        }
    }

    private string MapObjectionFilter(string value)
    {
        switch ((value ?? "ALL").ToUpperInvariant())
        {
            case "WITH_RECORD": return "WITH_RECORD";
            case "WITHOUT_RECORD": return "WITHOUT_RECORD";
            default: return "ANY";
        }
    }

    private void BindReport(DataTable report)
    {
        StringBuilder html = new StringBuilder();

        foreach (DataRow row in report.Rows)
        {
            html.Append("<tr>");
            AddCell(html, Value(row, "SERIAL_NUMBER"));
            AddCell(html, Value(row, "APPLICATION_TYPE"));
            AddCell(html, Value(row, "APPLICATION_NUMBER"));
            AddCell(html, FormatDate(Value(row, "APPLICATION_DATE")));
            AddCell(html, Value(row, "APPLICANT_NAME"));
            AddCell(html, Value(row, "REGISTRATION_NUMBER"));
            AddCell(html, Value(row, "MAKER_MODEL"));
            AddCell(html, Value(row, "ROUTE"));
            AddCell(html, Value(row, "PERMIT_NUMBER"));
            AddCell(html, FormatDate(Value(row, "TAX_PAID_UPTO")));
            AddCell(html, FormatDate(Value(row, "FITNESS_VALID_UPTO")));
            AddCell(html, FormatDate(Value(row, "INSURANCE_VALID_UPTO")));
            AddCell(html, FormatDate(Value(row, "FC_VALID_UPTO")));
            AddCell(html, Value(row, "APPLICATION_FEE"));
            string remarks = Value(row, "OBJECTION_REMARKS");
            if (String.IsNullOrWhiteSpace(remarks))
                remarks = Value(row, "FINAL_REMARKS");
            AddCell(html, remarks);
            AddCell(html, Value(row, "STA_DECISION"));
            html.Append("</tr>");
        }

        tbodyMeetingReport.InnerHtml = html.ToString();
        pnlReportResults.Visible = report.Rows.Count > 0;
        pnlReportMessage.Visible = true;

        if (report.Rows.Count == 0)
            litReportMessage.Text = "No applications found for the selected filters.";
        else
            litReportMessage.Text = Server.HtmlEncode("Report generated successfully. " +
                report.Rows.Count.ToString(CultureInfo.InvariantCulture) + " record(s) found.");
    }

    private static string Value(DataRow row, string column)
    {
        if (!row.Table.Columns.Contains(column) || row[column] == DBNull.Value)
            return String.Empty;
        return Convert.ToString(row[column], CultureInfo.CurrentCulture);
    }

    private static string FormatDate(string value)
    {
        DateTime date;
        if (DateTime.TryParse(value, out date))
            return date.ToString("dd-MMM-yyyy", CultureInfo.CurrentCulture);
        return value;
    }

    private static void AddCell(StringBuilder html, string value)
    {
        html.Append("<td>");
        html.Append(HttpUtility.HtmlEncode(value ?? String.Empty));
        html.Append("</td>");
    }

    protected void btnReset_Click(object sender, EventArgs e)
    {
        txtFromDate.Text = DateTime.Today.AddMonths(-1).ToString("yyyy-MM-dd");
        txtToDate.Text = DateTime.Today.ToString("yyyy-MM-dd");
        ddlApplicationType.SelectedValue = "ALL";
        ddlApplicationStatus.SelectedValue = "ALL";
        ddlObjectionCategory.SelectedValue = "ALL";
        txtRoute.Text = String.Empty;
        tbodyMeetingReport.InnerHtml = String.Empty;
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