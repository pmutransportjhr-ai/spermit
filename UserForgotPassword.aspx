<%@ Page Language="C#" AutoEventWireup="true" CodeFile="UserForgotPassword.aspx.cs" Inherits="UserForgotPassword" ViewStateEncryptionMode="Always" %>
<!DOCTYPE html>
<html xmlns="http://www.w3.org/1999/xhtml" lang="en">
<head runat="server">
    <meta charset="utf-8" />
    <title>Forgot Password | Transport Department, Government of Jharkhand</title>
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <link href="assets/bootstrap-5.3.8/css/bootstrap.min.css" rel="stylesheet" />
    <link href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.0/css/all.min.css" rel="stylesheet" />
    <style>
        body { min-height:100vh; margin:0; display:flex; flex-direction:column; background:#f1f5f9; font-family:"Segoe UI",Arial,sans-serif; color:#1e293b; }
        .topbar { background:linear-gradient(135deg,#1b4332,#2d6a4f 60%,#0070c0); color:#fff; padding:16px 24px; }
        .topbar img { height:48px; width:auto; }
        .portal-title { font-size:20px; font-weight:800; line-height:1.25; }
        .portal-subtitle { font-size:13px; color:#e2e8f0; }
        main { flex:1; display:flex; align-items:center; justify-content:center; padding:36px 16px; }
        .reset-card { width:100%; max-width:560px; background:#fff; border:1px solid #e2e8f0; border-radius:18px; box-shadow:0 16px 40px rgba(15,23,42,.10); padding:34px; }
        .heading-icon { width:48px; height:48px; display:flex; align-items:center; justify-content:center; border-radius:14px; background:#edf7e8; color:#46741d; font-size:21px; }
        h1 { font-size:23px; font-weight:800; margin:0; }
        .subtext { color:#64748b; font-size:13px; }
        .form-label { font-size:13px; font-weight:700; color:#334155; }
        .form-control,.form-select { min-height:44px; border-radius:9px; }
        .btn-reset { min-height:46px; width:100%; border:0; border-radius:9px; color:#fff; font-weight:700; background:linear-gradient(135deg,#5c9429,#46741d); }
        .btn-reset:hover { color:#fff; background:#355815; }
        .message { display:block; padding:10px 12px; border-radius:8px; font-size:13px; margin:16px 0; }
        .notice { background:#f8fafc; border-left:3px solid #5c9429; padding:11px 13px; border-radius:7px; color:#64748b; font-size:12px; line-height:1.5; }
        footer { text-align:center; background:#1e293b; color:#cbd5e1; padding:15px; font-size:12px; }
        @media(max-width:575px) { .reset-card { padding:24px 18px; } .topbar { padding:13px 16px; } }
    </style>
    <script type="text/javascript">
        function validateReset() {
            var p = document.getElementById('<%= txtNewPassword.ClientID %>').value;
            var c = document.getElementById('<%= txtConfirmPassword.ClientID %>').value;
            var re = /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*#?&]).{8,20}$/;
            if (!p) { alert('Enter your new password.'); return false; }
            if (!re.test(p)) { alert('Password must be 8-20 characters and include uppercase, lowercase, number and special character.'); return false; }
            if (p !== c) { alert('New password and confirm password do not match.'); return false; }
            return confirm('Continue and change your password?');
        }
    </script>
</head>
<body>
    <header class="topbar">
        <div class="container d-flex align-items-center gap-3">
            <img src="assets/img/logo.png" alt="Government of Jharkhand emblem" />
            <div>
                <div class="portal-title">Government of Jharkhand</div>
                <div class="portal-subtitle">Transport Department · Online State Permit System</div>
            </div>
        </div>
    </header>
    <main>
        <form id="form1" runat="server" class="reset-card" autocomplete="off">
            <div class="d-flex align-items-center gap-3 mb-2">
                <div class="heading-icon"><i class="fa fa-key"></i></div>
                <div>
                    <h1>Reset Your Password</h1>
                    <div class="subtext">Confirm your registered username and email address.</div>
                </div>
            </div>
            <asp:Label ID="lblMessage" runat="server" EnableViewState="false" />
            <div class="mb-3 mt-4">
                <label class="form-label" for="<%= ddlType.ClientID %>">User Type <span class="text-danger">*</span></label>
                <asp:DropDownList ID="ddlType" runat="server" CssClass="form-select">
                    <asp:ListItem Value="">-- Select STA / RTA --</asp:ListItem>
                    <asp:ListItem Value="STA">STA - State Transport Authority</asp:ListItem>
                    <asp:ListItem Value="RTA">RTA - Regional Transport Authority</asp:ListItem>
                </asp:DropDownList>
            </div>
            <div class="mb-3">
                <label class="form-label" for="<%= txtLoginId.ClientID %>">Login ID / Username <span class="text-danger">*</span></label>
                <asp:TextBox ID="txtLoginId" runat="server" CssClass="form-control" MaxLength="150" autocomplete="username" />
            </div>
            <div class="mb-3">
                <label class="form-label" for="<%= txtEmail.ClientID %>">Registered Email Address <span class="text-danger">*</span></label>
                <asp:TextBox ID="txtEmail" runat="server" CssClass="form-control" MaxLength="100" TextMode="Email" autocomplete="email" />
            </div>
            <hr class="my-4" />
            <div class="mb-3">
                <label class="form-label" for="<%= txtNewPassword.ClientID %>">New Password <span class="text-danger">*</span></label>
                <asp:TextBox ID="txtNewPassword" runat="server" CssClass="form-control" TextMode="Password" MaxLength="20" autocomplete="new-password" />
                <div class="form-text">8-20 characters, including uppercase, lowercase, number and special character.</div>
            </div>
            <div class="mb-4">
                <label class="form-label" for="<%= txtConfirmPassword.ClientID %>">Confirm New Password <span class="text-danger">*</span></label>
                <asp:TextBox ID="txtConfirmPassword" runat="server" CssClass="form-control" TextMode="Password" MaxLength="20" autocomplete="new-password" />
            </div>
            <asp:Button ID="btnResetPassword" runat="server" Text="Reset Password" CssClass="btn-reset"
                OnClientClick="return validateReset();" OnClick="btnResetPassword_Click" />
            <div class="notice mt-4">
                <i class="fa fa-shield-halved me-1"></i>
                Password reset is permitted only when the selected user type, username and registered email match an active account. No OTP is used in this process.
            </div>
            <div class="text-center mt-3">
                <a href="Login.aspx" class="text-decoration-none"><i class="fa fa-arrow-left me-1"></i>Back to Login</a>
            </div>
        </form>
    </main>
    <footer>All Rights Reserved © Government of Jharkhand, Transport Department.</footer>
</body>
</html>
