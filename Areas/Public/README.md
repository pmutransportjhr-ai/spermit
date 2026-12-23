# Public portal area

## Migrated page

- `PermitHomePage.aspx` — public portal landing page. Its original code-behind remains at the repository root temporarily and is referenced by the relocated page using `CodeFile="../PermitHomePage.aspx.cs"`.
- The original `/PermitHomePage.aspx` URL is retained as a compatibility redirect to `/Areas/Public/PermitHomePage.aspx`.

The page uses the existing root `JHTRANSPORT.master`. A root-aware base URL is set in its head content so existing relative asset links and legacy root-level links continue to resolve when the page is served from this subfolder.

## Next candidates

The following public-facing pages should be migrated only after checking their callers, payment integrations, query-string contracts, file-download paths, and master-page dependencies:

- Application status and payment
- Client payment status
- Application number lookup
- Public vehicle details and permit verification
- Office notices and public QR verification pages

Payment request/response endpoints, authentication pages, download handlers, and withdrawal flows are intentionally not moved in this first batch because they are integration-sensitive.

## Migration rule

Move one page at a time, retain the old URL as a compatibility redirect, preserve the existing page class and code-behind contract, and test both the new route and legacy route in IIS before proceeding.
