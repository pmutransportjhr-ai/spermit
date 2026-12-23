# Security audit remediation status

This branch contains application-code changes that can be made without changing the production IIS configuration, database schema, or authentication stored procedures.

## Implemented in application code

- Added baseline response headers in `Global.asax`: `X-Frame-Options: DENY`, `X-Content-Type-Options: nosniff`, a restrictive Referrer Policy, and a Permissions Policy.
- Emit HSTS only for HTTPS requests. This does not replace enabling HTTPS and HTTP-to-HTTPS redirection at the hosting layer.
- Reject the unused TRACE and TRACK HTTP methods with 405.
- Mark response cookies HttpOnly and mark them Secure when the request is HTTPS.
- Set the ASP.NET session inactivity timeout to 30 minutes.
- Validate login user type, username and password-hash input on the server.
- Stop returning exception stack traces to the login client.
- JavaScript-encode login validation messages before placing them in an alert.
- Stop trusting the client-supplied X-Forwarded-For header for the login audit IP. If Spermit is behind a trusted reverse proxy, configure and validate that proxy explicitly before using forwarded addresses.

## Not yet remediated / requires hosting, database, or coordinated changes

- HTTPS certificate, HTTPS-only binding, and HTTP-to-HTTPS redirect.
- IIS/Web.config configuration: debug off, custom errors, cache policy, allowed verbs, request filtering, removal of server/version headers, and cookie policy.
- Content Security Policy. The application contains inline scripts and external assets; enforcing a policy without inventory/testing can break pages. Start with a tested report-only policy.
- SameSite cookie attribute. The project targets .NET Framework 4.5, whose HttpCookie API does not expose SameSite; upgrade/runtime or hosting-level cookie rewriting is required.
- Database-backed failed-login counters, account lockout, and IP/account rate limiting. These require changes to the STA/RTA login validation stored procedures and a reviewed lockout/unlock policy.
- Login CAPTCHA is currently generated and validated in browser JavaScript, with the expected value sent in a hidden field. It is not a security control. Replace it with a server-generated, session-bound CAPTCHA and server-side validation before claiming this finding is fixed.
- Session ID rotation after authentication. This needs a tested session lifecycle change; simply replacing the session cookie mid-request would discard the authenticated session on the next request.
- CSRF anti-forgery tokens on state-changing Web Forms actions. Referer checks alone are not sufficient; implementation needs page-by-page coverage and validation of AJAX/postback flows.
- Host header allow-listing requires confirmation of all legitimate hostnames and proxy/IIS bindings.
- Password recovery enumeration and password policy/rotation require review of the actual user-facing recovery workflow, stored procedures, and departmental policy.
- Remove framework/version disclosure and duplicate headers at IIS/reverse-proxy level where applicable.

## Compatibility and verification

- The project targets .NET Framework 4.5. Cookie SameSite APIs available in newer framework versions must not be used until the target framework/runtime is upgraded.
- This branch has not been built or run against the department's IIS/SQL Server environment. Test login, STA/RTA session validation, redirects, all authenticated pages, file downloads, payment callbacks, and browser cookie behavior in a staging environment before deployment.
