<%@ Page Title="STA Meeting Report" Language="C#" MasterPageFile="MasterPage.master" AutoEventWireup="true" CodeFile="STA-MEETING-REPORT.aspx.cs" Inherits="STA_MEETING_REPORT" %>

<asp:Content ID="Content1" ContentPlaceHolderID="head" runat="Server">
    <link href="assets/global/plugins/datatables/datatables.min.css" rel="stylesheet" type="text/css" />
    <style>
        .meeting-report-page { padding: 20px 0 35px; }
        .meeting-report-card { background: #fff; border: 1px solid #e5eaf0; border-radius: 8px; padding: 20px; margin-bottom: 18px; box-shadow: 0 2px 8px rgba(20,45,70,.05); }
        .meeting-report-title { color: #245b85; font-size: 20px; font-weight: 700; margin: 0; }
        .meeting-report-subtitle { color: #718096; margin-top: 5px; }
        .meeting-filter-label { font-weight: 600; color: #405268; margin-bottom: 6px; }
        .meeting-report-table { min-width: 1100px; }
        .meeting-report-sheet-header { text-align: center; padding: 22px 18px 18px; margin-bottom: 20px; border: 1px solid #d8e4ee; border-top: 5px solid #245b85; border-radius: 6px; background: linear-gradient(to bottom, #f7fbfe, #fff); color: #243f56; }
        .meeting-report-org-title { font-size: 21px; font-weight: 800; letter-spacing: .5px; margin: 0 0 5px; color: #174f78; text-transform: uppercase; }
        .meeting-report-main-title { font-size: 18px; font-weight: 700; margin: 0 0 12px; color: #405b72; }
        .meeting-report-date-range { display: inline-block; padding: 7px 18px; border-radius: 20px; background: #e8f1f8; color: #294b68; font-size: 14px; font-weight: 700; }
        .meeting-report-section-dates { margin: -5px 0 12px; color: #4b5f70; font-size: 13px; font-weight: 600; }
        .meeting-report-section-title { color: #174f78; font-size: 23px; line-height: 1.35; font-weight: 800; margin: 24px 0 12px; padding: 11px 15px; background: #eef5fa; border-left: 5px solid #2d719f; border-radius: 4px; letter-spacing: .15px; }
        .meeting-report-pagination { display: flex; justify-content: flex-end; align-items: center; gap: 8px; margin: 10px 0 18px; }
        .meeting-report-pagination button { padding: 5px 11px; border: 1px solid #d5dee7; background: #fff; border-radius: 4px; }
        .meeting-report-pagination button:disabled { opacity: .45; cursor: not-allowed; }
        .meeting-report-table th { background: #e5eff7; color: #203f59; font-weight: 800; font-size: 14px; white-space: nowrap; vertical-align: middle !important; }
        .meeting-report-table td { white-space: nowrap; vertical-align: middle !important; font-size: 13px; }
        .meeting-report-table-new td:nth-child(2), .meeting-report-table:not(.meeting-report-table-new) td:nth-child(3) { white-space: normal; min-width: 260px; max-width: 390px; line-height: 1.45; }
        .meeting-report-table-new td:nth-child(3), .meeting-report-table-new td:nth-child(4) { text-align: center; font-weight: 700; }
        .meeting-report-table tbody tr { height: 42px; }
        .meeting-report-note { background: #f3f8fc; border-left: 4px solid #4b8db8; padding: 12px 15px; color: #52677a; }
        .meeting-report-actions { display: flex; gap: 8px; align-items: end; }
        @media print { .no-print { display: none !important; } .meeting-report-card { box-shadow: none; } .meeting-report-sheet-header { background: #fff !important; border: 1px solid #777; border-top: 4px solid #000; } .meeting-report-org-title, .meeting-report-main-title, .meeting-report-date-range { color: #000 !important; background: #fff !important; } .meeting-report-section-title { color: #000 !important; background: #f1f1f1 !important; border-left: 4px solid #000; font-size: 20px; font-weight: 800; page-break-after: avoid; } .meeting-report-table th { font-weight: 800 !important; } }
    </style>
</asp:Content>

<asp:Content ID="Content2" ContentPlaceHolderID="ContentPlaceHolder1" runat="Server">
    <form id="formMeetingReport" runat="server" autocomplete="off">
    <div class="page-container meeting-report-page">
        <div class="page-content-wrapper">
            <div class="page-content">
                <div class="container-fluid">
                    <ul class="page-breadcrumb breadcrumb">
                        <li><a href="STA-DASHBOARD.aspx">Home</a><i class="fa fa-circle"></i></li>
                        <li><span>STA Meeting Report</span></li>
                    </ul>

                    <div class="meeting-report-card">
                        <div class="row">
                            <div class="col-md-8">
                                <h2 class="meeting-report-title"><i class="fa fa-file-text-o"></i> STA Meeting Report</h2>
                                <div class="meeting-report-subtitle">Consolidated application statement for STA review and meeting proceedings</div>
                            </div>
                            <div class="col-md-4 text-right no-print">
                                <button type="button" class="btn btn-default" onclick="window.print();"><i class="fa fa-print"></i> Print</button>
                                <button type="button" class="btn btn-success" onclick="exportMeetingReportCsv();"><i class="fa fa-file-excel-o"></i> Export CSV</button>
                            </div>
                        </div>
                    </div>

                    <div class="meeting-report-card no-print">
                        <div class="row">
                            <div class="col-md-3">
                                <div class="meeting-filter-label">From Date</div>
                                <asp:TextBox ID="txtFromDate" runat="server" CssClass="form-control" TextMode="Date" />
                            </div>
                            <div class="col-md-3">
                                <div class="meeting-filter-label">To Date</div>
                                <asp:TextBox ID="txtToDate" runat="server" CssClass="form-control" TextMode="Date" />
                            </div>
                            <div class="col-md-3">
                                <div class="meeting-filter-label">Application Type</div>
                                <asp:DropDownList ID="ddlApplicationType" runat="server" CssClass="form-control">
                                    <asp:ListItem Value="ALL">All Application Types</asp:ListItem>
                                    <asp:ListItem Value="NEW_PERMIT">New Permit</asp:ListItem>
                                    <asp:ListItem Value="RENEWAL">Renewal of Permit</asp:ListItem>
                                    <asp:ListItem Value="PERMIT_TRANSFER">Transfer of Permit</asp:ListItem>
                                </asp:DropDownList>
                            </div>
                            <div class="col-md-3">
                                <div class="meeting-filter-label">Application Status</div>
                                <asp:DropDownList ID="ddlApplicationStatus" runat="server" CssClass="form-control">
                                    <asp:ListItem Value="ALL">All Statuses</asp:ListItem>
                                    <asp:ListItem Value="PENDING">Pending</asp:ListItem>
                                    <asp:ListItem Value="APPROVED">Approved</asp:ListItem>
                                    <asp:ListItem Value="REJECTED">Rejected</asp:ListItem>
                                    <asp:ListItem Value="ISSUED">Issued</asp:ListItem>
                                </asp:DropDownList>
                            </div>
                        </div>
                        <div class="row" style="margin-top:15px;">
                            <div class="col-md-3">
                                <div class="meeting-filter-label">New Permit Objection Record</div>
                                <asp:DropDownList ID="ddlObjectionCategory" runat="server" CssClass="form-control">
                                    <asp:ListItem Value="ALL">Any</asp:ListItem>
                                    <asp:ListItem Value="WITH_RECORD">With Objection Record</asp:ListItem>
                                    <asp:ListItem Value="WITHOUT_RECORD">Without Objection Record</asp:ListItem>
                                </asp:DropDownList>
                            </div>
                            <div class="col-md-3">
                                <div class="meeting-filter-label">Route ID</div>
                                <asp:TextBox ID="txtRoute" runat="server" CssClass="form-control" MaxLength="10" TextMode="Number" placeholder="Optional numeric route ID" />
                            </div>
                            <div class="col-md-6 meeting-report-actions">
                                <asp:Button ID="btnGenerate" runat="server" Text="Generate Report" CssClass="btn btn-primary" OnClick="btnGenerate_Click" />
                                <asp:Button ID="btnReset" runat="server" Text="Reset" CssClass="btn btn-default" OnClick="btnReset_Click" CausesValidation="false" />
                            </div>
                        </div>
                        <div class="row" style="margin-top:12px;">
                            <div class="col-md-12 text-muted">
                                <small>Route filtering uses the numeric Route ID accepted by the procedure and currently applies to New Permit and Renewal only. Objection filtering checks record existence for New Permit; choosing a specific objection-record filter excludes the other application types under the current procedure.</small>
                            </div>
                        </div>
                    </div>

                    <asp:Panel ID="pnlReportMessage" runat="server" Visible="false" CssClass="meeting-report-card">
                        <div class="meeting-report-note">
                            <asp:Literal ID="litReportMessage" runat="server" />
                        </div>
                    </asp:Panel>

                    <asp:Panel ID="pnlReportResults" runat="server" Visible="false" CssClass="meeting-report-card">
                        <asp:Literal ID="litMeetingReportTables" runat="server" />
</asp:Panel>
                </div>
            </div>
        </div>
    </div>
    </form>
</asp:Content>

<asp:Content ID="Content3" ContentPlaceHolderID="ContentPlaceHolder2" runat="Server">
    <script>
        function paginateMeetingTables() {
            document.querySelectorAll('.meeting-report-table').forEach(function (table) {
                var rows = Array.prototype.slice.call(table.querySelectorAll('tbody tr'));
                var pageSize = 10, page = 1, pageCount = Math.max(1, Math.ceil(rows.length / pageSize));
                var pager = document.getElementById(table.id + '_pager');
                function render() {
                    rows.forEach(function (row, index) {
                        row.style.display = (index >= (page - 1) * pageSize && index < page * pageSize) ? '' : 'none';
                    });
                    if (pager) {
                        pager.innerHTML = '<button type="button" ' + (page === 1 ? 'disabled' : '') + ' data-step="-1">Previous</button>' +
                            '<span>Page ' + page + ' of ' + pageCount + ' (' + rows.length + ' records)</span>' +
                            '<button type="button" ' + (page === pageCount ? 'disabled' : '') + ' data-step="1">Next</button>';
                        pager.querySelectorAll('button').forEach(function (button) {
                            button.addEventListener('click', function () {
                                page = Math.min(pageCount, Math.max(1, page + Number(button.getAttribute('data-step'))));
                                render();
                            });
                        });
                    }
                }
                render();
            });
        }
        function exportMeetingReportCsv() {
            var tables = Array.prototype.slice.call(document.querySelectorAll('.meeting-report-table'));
            if (!tables.length) { alert('Generate the report before exporting.'); return; }
            var lines = [];
            var sheetHeader = document.querySelector('.meeting-report-sheet-header');
            if (sheetHeader) {
                sheetHeader.querySelectorAll('.meeting-report-org-title, .meeting-report-main-title, .meeting-report-date-range').forEach(function (item) {
                    lines.push('"' + (item.innerText || '').replace(/"/g, '""').trim() + '"');
                });
                lines.push('');
            }
            tables.forEach(function (table) {
                lines.push('"' + (table.getAttribute('data-report-title') || 'STA Meeting Report').replace(/"/g, '""') + '"');
                lines.push('"From Date" ,"' + (table.getAttribute('data-from-date') || '') + '"');
                lines.push('"To Date" ,"' + (table.getAttribute('data-to-date') || '') + '"');
                Array.prototype.forEach.call(table.querySelectorAll('thead tr, tbody tr'), function (row) {
                    var cells = Array.prototype.map.call(row.querySelectorAll('th,td'), function (cell) {
                        return '"' + (cell.innerText || '').replace(/"/g, '""').trim() + '"';
                    });
                    lines.push(cells.join(','));
                });
                lines.push('');
            });
            var blob = new Blob(['\uFEFF' + lines.join('\r\n')], { type: 'text/csv;charset=utf-8;' });
            var url = URL.createObjectURL(blob), link = document.createElement('a');
            link.href = url; link.download = 'STA-Meeting-Report.csv';
            document.body.appendChild(link); link.click(); document.body.removeChild(link); URL.revokeObjectURL(url);
        }
        document.addEventListener('DOMContentLoaded', paginateMeetingTables);
    </script>
</asp:Content>