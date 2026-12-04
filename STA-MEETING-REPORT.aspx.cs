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
        string fromDate = FormatReportDate(txtFromDate.Text);
        string toDate = FormatReportDate(txtToDate.Text);
        html.Append("<div class='meeting-report-sheet-header'>")
            .Append("<h2 class='meeting-report-org-title'>State Transport Authority, Jharkhand</h2>")
            .Append("<div class='meeting-report-main-title'>STA Meeting Report</div>")
            .Append("<div class='meeting-report-date-range'>Reporting Period: ")
            .Append(HttpUtility.HtmlEncode(fromDate)).Append(" to ").Append(HttpUtility.HtmlEncode(toDate))
            .Append("</div></div>");
        AppendReportSection(html, report, "NEW", "New Permit Application (Online) (Having Objection)", true, "OBJECTION_RECORD_FOUND", fromDate, toDate);
        AppendReportSection(html, report, "NEW", "New Permit Application (Online) (Having No Objection)", true, "NO_OBJECTION_RECORD_FOUND", fromDate, toDate);
        AppendReportSection(html, report, "RENEWAL", "Renewal Permit Application (Online)", false, null, fromDate, toDate);
        AppendReportSection(html, report, "TRANSFER", "Permit Name Transfer (Online)", false, null, fromDate, toDate);
        litMeetingReportTables.Text = html.ToString();
        pnlReportResults.Visible = report.Rows.Count > 0;
        pnlReportMessage.Visible = true;
        litReportMessage.Text = report.Rows.Count == 0
            ? "No applications found for the selected filters."
            : Server.HtmlEncode("Report generated successfully. " + report.Rows.Count.ToString(CultureInfo.InvariantCulture) + " record(s) found.");
    }

    private void AppendReportSection(StringBuilder html, DataTable report, string appType, string title, bool isNewPermit, string reportCategory, string fromDate, string toDate)
    {
        string filter = "APPLICATION_TYPE = '" + appType + "'";
        if (!String.IsNullOrWhiteSpace(reportCategory))
            filter += " AND REPORT_CATEGORY = '" + reportCategory + "'";
        DataRow[] rows = report.Select(
            filter,
            isNewPermit
                ? "ROUTE_ID ASC, APPLICATION_DATE DESC, APP_ID DESC"
                : "APPLICATION_DATE DESC, APP_ID DESC");
        if (rows.Length == 0) return;
        string tableId = "tbl" + appType + (String.IsNullOrWhiteSpace(reportCategory) ? "ALL" : reportCategory) + "MeetingReport";
        html.Append("<h3 class='meeting-report-section-title'>").Append(HttpUtility.HtmlEncode(title)).Append("</h3>");
        html.Append("<div class='meeting-report-section-dates'>From Date: ")
            .Append(HttpUtility.HtmlEncode(fromDate)).Append(" &nbsp;&nbsp; | &nbsp;&nbsp; To Date: ")
            .Append(HttpUtility.HtmlEncode(toDate)).Append("</div>");
        html.Append("<div class='table-responsive'><table id='").Append(tableId)
            .Append(isNewPermit ? "' class='table table-striped table-bordered table-hover meeting-report-table meeting-report-table-new' data-report-title='" : "' class='table table-striped table-bordered table-hover meeting-report-table' data-report-title='")
            .Append(HttpUtility.HtmlAttributeEncode(title)).Append("' data-from-date='")
            .Append(HttpUtility.HtmlAttributeEncode(fromDate)).Append("' data-to-date='")
            .Append(HttpUtility.HtmlAttributeEncode(toDate)).Append("'><thead><tr>");
        if (isNewPermit)
        {
            AppendHeader(html, "Sl. No."); AppendHeader(html, "Route"); AppendHeader(html, "Available Vacancies");
            AppendHeader(html, "Applicants in This Category"); AppendHeader(html, "Total Route Applicants"); AppendHeader(html, "Application No. / Applied Date");
            AppendHeader(html, "Name"); AppendHeader(html, "Reg No. / Model");
            AppendHeader(html, "Documents Validity"); AppendHeader(html, "Application Fee");
            AppendHeader(html, "Remarks"); AppendHeader(html, "STA Decision");
        }
        else
        {
            AppendHeader(html, "Sl. No."); AppendHeader(html, "Application No. / Applied Date");
            AppendHeader(html, "Route"); AppendHeader(html, "Name");
            AppendHeader(html, "Registration No. / Model"); AppendHeader(html, "Document Validity");
            AppendHeader(html, "Permit No."); AppendHeader(html, "Validity");
            AppendHeader(html, "Renewal Fee"); AppendHeader(html, "Remarks"); AppendHeader(html, "STA Decision");
        }
        html.Append("</tr></thead><tbody>");
        System.Collections.Generic.Dictionary<int, System.Collections.Generic.HashSet<int>> routeApplicants =
            new System.Collections.Generic.Dictionary<int, System.Collections.Generic.HashSet<int>>();
        if (isNewPermit)
        {
            // Count distinct New Permit applications per route across both objection categories.
            // Vacancy is route capacity; the applicant count is not capped by that capacity.
            foreach (DataRow applicantRow in report.Select("APPLICATION_TYPE = 'NEW'"))
            {
                int routeId, appId;
                if (!Int32.TryParse(Value(applicantRow, "ROUTE_ID"), out routeId) ||
                    !Int32.TryParse(Value(applicantRow, "APP_ID"), out appId)) continue;
                if (!routeApplicants.ContainsKey(routeId))
                    routeApplicants[routeId] = new System.Collections.Generic.HashSet<int>();
                routeApplicants[routeId].Add(appId);
            }
        }
        System.Collections.Generic.Dictionary<int, System.Collections.Generic.HashSet<int>> categoryApplicants =
            new System.Collections.Generic.Dictionary<int, System.Collections.Generic.HashSet<int>>();
        if (isNewPermit)
        {
            foreach (DataRow applicantRow in rows)
            {
                int routeId, appId;
                if (!Int32.TryParse(Value(applicantRow, "ROUTE_ID"), out routeId) ||
                    !Int32.TryParse(Value(applicantRow, "APP_ID"), out appId)) continue;
                if (!categoryApplicants.ContainsKey(routeId))
                    categoryApplicants[routeId] = new System.Collections.Generic.HashSet<int>();
                categoryApplicants[routeId].Add(appId);
            }
        }
        int serial = 1;
        System.Collections.Generic.HashSet<string> renderedRouteGroups =
            new System.Collections.Generic.HashSet<string>(StringComparer.OrdinalIgnoreCase);
        foreach (DataRow row in rows)
        {
            html.Append("<tr>");
            AddCell(html, serial.ToString(CultureInfo.InvariantCulture));
            string appAndDate = Value(row, "APPLICATION_NUMBER") + " / " + FormatDate(Value(row, "APPLICATION_DATE"));
            string vehicle = Value(row, "REGISTRATION_NUMBER") + " / " + Value(row, "MAKER_MODEL");
            string documents = BuildDocumentValidity(row);
            if (isNewPermit)
            {
                int routeId;
                Int32.TryParse(Value(row, "ROUTE_ID"), out routeId);
                string routeGroupKey = Value(row, "ROUTE_ID");
                if (String.IsNullOrWhiteSpace(routeGroupKey))
                    routeGroupKey = "APP:" + Value(row, "APP_ID");

                bool firstApplicationForRoute = renderedRouteGroups.Add(routeGroupKey);
                if (firstApplicationForRoute)
                {
                    AddCell(html, CleanRoute(Value(row, "ROUTE")));
                    AddCell(html, Value(row, "VACANCY"));
                    AddCell(html, categoryApplicants.ContainsKey(routeId) ? categoryApplicants[routeId].Count.ToString(CultureInfo.InvariantCulture) : "0");
                    AddCell(html, routeApplicants.ContainsKey(routeId) ? routeApplicants[routeId].Count.ToString(CultureInfo.InvariantCulture) : "0");
                }
                else
                {
                    // Route-level information is displayed once; subsequent rows list each applicant.
                    AddCell(html, String.Empty);
                    AddCell(html, String.Empty);
                    AddCell(html, String.Empty);
                    AddCell(html, String.Empty);
                }

                AddCell(html, appAndDate); AddCell(html, Value(row, "APPLICANT_NAME"));
                AddCell(html, vehicle); AddCell(html, documents); AddCell(html, Value(row, "APPLICATION_FEE"));
            }
            else
            {
                AddCell(html, appAndDate); AddCell(html, CleanRoute(Value(row, "ROUTE")));
                AddCell(html, Value(row, "APPLICANT_NAME")); AddCell(html, vehicle);
                AddCell(html, documents); AddCell(html, Value(row, "PERMIT_NUMBER"));
                AddCell(html, BuildPermitValidity(row)); AddCell(html, Value(row, "APPLICATION_FEE"));
            }
            // Intentionally blank: these columns are reserved for STA meeting entry.
            AddCell(html, String.Empty); AddCell(html, String.Empty);
            html.Append("</tr>");
            serial++;
        }
        html.Append("</tbody></table></div><div class='meeting-report-pagination' id='")
            .Append(tableId).Append("_pager'></div>");
    }

    private static void AppendHeader(StringBuilder html, string value)
    {
        html.Append("<th>").Append(HttpUtility.HtmlEncode(value)).Append("</th>");
    }

    private static string CleanRoute(string route)
    {
        if (String.IsNullOrWhiteSpace(route)) return String.Empty;
        string plainText = HttpUtility.HtmlDecode(route);
        plainText = System.Text.RegularExpressions.Regex.Replace(plainText, "<[^>]*>", String.Empty);
        plainText = plainText.Replace("\u00A0", " ");
        plainText = System.Text.RegularExpressions.Regex.Replace(plainText, "\\s+", " ").Trim();
        return plainText;
    }

    private static string BuildDocumentValidity(DataRow row)
    {
        return "Tax: " + FormatDate(Value(row, "TAX_PAID_UPTO")) +
            " | Fitness: " + FormatDate(Value(row, "FITNESS_VALID_UPTO")) +
            " | Insurance: " + FormatDate(Value(row, "INSURANCE_VALID_UPTO")) +
            " | FC: " + FormatDate(Value(row, "FC_VALID_UPTO"));
    }

    private static string BuildPermitValidity(DataRow row)
    {
        string from = FormatDate(Value(row, "VALID_FROM"));
        string upto = FormatDate(Value(row, "VALID_UPTO"));
        return String.IsNullOrWhiteSpace(from) && String.IsNullOrWhiteSpace(upto) ? String.Empty : from + " - " + upto;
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

    private static string FormatReportDate(string value)
    {
        DateTime date;
        if (DateTime.TryParseExact(value, "yyyy-MM-dd", CultureInfo.InvariantCulture,
                DateTimeStyles.None, out date))
            return date.ToString("dd/MM/yyyy", CultureInfo.InvariantCulture);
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
        litMeetingReportTables.Text = String.Empty;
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