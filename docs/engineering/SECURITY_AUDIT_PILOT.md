# Security Audit (Pilot)

## Fixed
- Removed permissive `AllowAnyOrigin` CORS in production path.
- Added authenticated order-claim endpoint with phone verification.

## Still open
- Password-based endpoints still use plain password comparison in some auth paths.
- Several API 500 handlers expose `ex.Message`.
- OTP send/verify rate limits are not yet explicit.
- Catalog submit has validation but should add stronger max lengths and sanitization across all inputs.
