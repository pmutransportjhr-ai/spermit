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
                                <button type="button" class="btn btn-success" onclick="exportMeetingReportExcel();"><i class="fa fa-file-excel-o"></i> Export Excel</button>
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
    <script src="https://cdn.jsdelivr.net/npm/exceljs@4.4.0/dist/exceljs.min.js"></script>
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
        async function exportMeetingReportExcel() {
            var tables = Array.prototype.slice.call(document.querySelectorAll('.meeting-report-table'));
            if (!tables.length) { alert('Generate the report before exporting.'); return; }
            if (typeof ExcelJS === 'undefined') {
                alert('Excel export library could not be loaded. Check your internet connection and try again.');
                return;
            }
            var workbook = new ExcelJS.Workbook();
            workbook.creator = 'State Transport Authority, Jharkhand';
            workbook.title = 'STA Meeting Report';
            var sheet = workbook.addWorksheet('STA Meeting Report', {
                pageSetup: { paperSize: 9, orientation: 'landscape', fitToPage: true, fitToWidth: 1, fitToHeight: 0 },
                views: [{ state: 'frozen', ySplit: 8 }]
            });
            var cols = 12;
            var org = document.querySelector('.meeting-report-org-title');
            var heading = document.querySelector('.meeting-report-main-title');
            var period = document.querySelector('.meeting-report-date-range');
            sheet.addRow([org ? org.innerText.trim() : 'STATE TRANSPORT AUTHORITY, JHARKHAND']);
            sheet.mergeCells(1, 1, 1, cols);
            sheet.addRow([heading ? heading.innerText.trim() : 'STA Meeting Report']);
            sheet.mergeCells(2, 1, 2, 4);
            sheet.addRow([period ? period.innerText.trim() : '']);
            sheet.mergeCells(3, 1, 3, 4);
            sheet.addRow([]);
            [1, 2, 3].forEach(function (n) {
                var r = sheet.getRow(n);
                r.alignment = { horizontal: 'center', vertical: 'middle' };
                r.font = { bold: true, color: { argb: 'FF174F78' }, size: n === 1 ? 16 : 12 };
            });
            sheet.getRow(1).height = 30;
            sheet.getRow(2).height = 25;
            sheet.getRow(3).height = 23;
            tables.forEach(function (table) {
                var titleRow = sheet.addRow([table.getAttribute('data-report-title') || 'STA Meeting Report']);
                sheet.mergeCells(titleRow.number, 1, titleRow.number, cols);
                titleRow.height = 28;
                titleRow.font = { bold: true, size: 13, color: { argb: 'FF174F78' } };
                titleRow.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFEEF5FA' } };
                titleRow.alignment = { vertical: 'middle' };
                var f = sheet.addRow(['From Date', table.getAttribute('data-from-date') || '']);
                var t = sheet.addRow(['To Date', table.getAttribute('data-to-date') || '']);
                [f, t].forEach(function (r) {
                    r.font = { bold: true, size: 10, color: { argb: 'FF405B72' } };
                    r.alignment = { vertical: 'middle' };
                });
                var htmlRows = Array.prototype.slice.call(table.querySelectorAll('thead tr, tbody tr'));
                var headerExcelRow = sheet.rowCount + 1;
                htmlRows.forEach(function (htmlRow, index) {
                    var vals = Array.prototype.map.call(htmlRow.querySelectorAll('th,td'), function (cell) {
                        return (cell.innerText || '').replace(/\\s+/g, ' ').trim();
                    });
                    var row = sheet.addRow(vals);
                    row.height = index === 0 ? 32 : 30;
                    row.eachCell(function (cell) {
                        cell.alignment = { vertical: 'middle', wrapText: true };
                        if (index === 0) {
                            cell.font = { bold: true, color: { argb: 'FF203F59' }, size: 10 };
                            cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFE5EFF7' } };
                            cell.alignment = { horizontal: 'center', vertical: 'middle', wrapText: true };
                            cell.border = { bottom: { style: 'thin', color: { argb: 'FF9FB5C7' } } };
                        } else {
                            cell.font = { size: 9 };
                            cell.border = { bottom: { style: 'hair', color: { argb: 'FFD8E1E8' } } };
                        }
                    });
                });

                // Merge route-level cells vertically for each grouped New Permit route.
                if (table.classList.contains('meeting-report-table-new')) {
                    var bodyRows = Array.prototype.slice.call(table.querySelectorAll('tbody tr'));
                    var groupStart = 0;
                    while (groupStart < bodyRows.length) {
                        var groupEnd = groupStart;
                        while (groupEnd + 1 < bodyRows.length) {
                            var nextRoute = bodyRows[groupEnd + 1].querySelectorAll('td')[1];
                            if (!nextRoute || (nextRoute.innerText || '').trim() !== '') break;
                            groupEnd++;
                        }
                        if (groupEnd > groupStart) {
                            var firstExcelRow = headerExcelRow + 1 + groupStart;
                            var lastExcelRow = headerExcelRow + 1 + groupEnd;
                            for (var col = 2; col <= 5; col++) {
                                sheet.mergeCells(firstExcelRow, col, lastExcelRow, col);
                            }
                        }
                        groupStart = groupEnd + 1;
                    }
                }
                sheet.addRow([]);
            });
            [8, 17, 18, 22, 28, 28, 42, 24, 42, 16, 18, 18].forEach(function (w, i) {
                sheet.getColumn(i + 1).width = w;
            });
            var buffer = await workbook.xlsx.writeBuffer();
            var blob = new Blob([buffer], { type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' });
            var url = URL.createObjectURL(blob);
            var a = document.createElement('a');
            a.href = url; a.download = 'STA-Meeting-Report.xlsx';
            document.body.appendChild(a); a.click(); document.body.removeChild(a);
            URL.revokeObjectURL(url);
        }
        document.addEventListener('DOMContentLoaded', paginateMeetingTables);
    </script>
</asp:Content>