# Shared application infrastructure

Target location for cross-cutting services: data access, security/session validation, payment integrations, logging, file handling, and external service clients.

The existing `App_Code` directory remains the compatibility location for current Web Forms code. Move classes incrementally, preserving public method signatures and namespace compatibility until all consumers are updated.
