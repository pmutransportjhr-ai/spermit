# Spermit application structure

## Current state

The application is a classic ASP.NET Web Forms application. The project file targets .NET Framework 4.5 and uses `CodeFile` page code-behind conventions and shared `App_Code` classes. The repository currently has 501 root-level ASPX pages, plus additional pages in existing directories.

This document describes the target structure. It does **not** claim that the legacy pages have already been relocated.

## Target layout

```text
Areas/
  Public/                  Public-facing application and tracking pages
  STA/
    STAPermit/             STA permit workflow
    CounterSignature/      STA counter-signature workflow
    Masters/               STA masters and configuration
    Reports/               STA reports and dashboards
  RTA/
    RTASchool/             RTA school-bus permit workflow
    Permit/                General RTA permit workflow
    Goods/                 Goods-carriage workflow
    Contract/               Contract-carriage workflow
    Auto/                  Auto-rickshaw workflow
    CounterSignature/      RTA counter-signature workflow
    Masters/               RTA masters and configuration
    Reports/               RTA reports and dashboards
Shared/
  MasterPages/
  Controls/
  Scripts/
  Styles/
Infrastructure/
  Data/
  Security/
  Payments/
  Logging/
App_Code/                  Existing Web Forms shared-code compatibility layer
App_Data/
```

## Rules for a safe migration

1. Move an ASPX page and its code-behind/designer trio as one unit.
2. Preserve each page's `Inherits`, `CodeFile`/ `CodeBehind`, `MasterPageFile`, `Register`, and `@ Import` directives.
3. Update the project content/compile items and verify that wildcard includes do not duplicate designer classes.
4. Update server-side navigation, menu data, `Response.Redirect`, `Server.Transfer`, hyperlinks, AJAX URLs, JavaScript URLs, download endpoints, and payment callback URLs.
5. Add explicit IIS rewrite compatibility only where old public URLs must remain valid. Do not rely on a broad catch-all rewrite.
6. Keep shared `App_Code` types in their current namespace until all consumers are migrated. Introduce namespaces incrementally and update every reference in the same change.
7. Migrate one workflow at a time and run a Web Forms compile plus browser regression tests before merging.

## Imports and namespaces

Web Forms does not have a single project-wide import mechanism for page markup. Imports can be declared with page-level `@ Import` directives or in `web.config` under `system.web/pages/namespaces`. Code-behind imports are C# `using` directives. User controls and master pages have their own registration and inheritance directives.

Do not add a global namespace import or rename existing classes blindly: many legacy pages use global-namespace partial classes and `CodeFile` compilation.

## Validation gate

A migration is complete only when the solution builds against the intended .NET Framework targeting pack, all page directives resolve, and public URLs, login/session flows, STA/RTA role navigation, postbacks, file uploads/downloads, payment callbacks, and QR/status pages pass staging tests.
