# HARDCODED_DATA_AUDIT

Date: 2026-05-24
Scope: `Karum.Api`, `admin-panel`, `merchant-dashboard`, `karum_retailer`

## Summary
- The largest hardcoded-data risk is in `karum_retailer/lib/data/repository.dart` and old screen fallbacks that still feed production routes.
- Two live web paths were fixed to stop silently injecting static location data when API data is missing.
- A scanner script was added: `scripts/audit-hardcoded-data.sh`.

## High-Risk Findings
| Path | Hardcoded/Static Source | Impact | Risk | Status |
|---|---|---|---|---|
| `karum_retailer/lib/data/repository.dart` | Full static catalogs (`CATS`, `MERCHANTS`, `PRODUCTS`, `ORDERS`, `USER`, etc.) | Retailer app can display demo business data instead of backend truth in multiple screens | Critical | Not fixed (large cross-screen migration) |
| `karum_retailer/lib/screens/account_screen.dart` | `?? USER.*` fallback for profile/stats | API failure/stale provider falls back to demo identity and numbers | High | Not fixed |
| `karum_retailer/lib/screens/edit_profile_screen.dart` | Form initialized from `USER` constants | Edit form starts from demo values before/without API data | High | Not fixed |
| `karum_retailer/lib/screens/checkout_screen.dart` | Merchant/address fallback to `MERCHANTS[0]` and `USER.*` | Checkout may show fallback business identity/address | High | Not fixed |
| `karum_retailer/lib/core/realtime/realtime_service.dart` | Default API host hardcoded to `http://192.168.10.176:5091/api` | Environment drift; real-time can point to wrong host | High | Not fixed |

## Medium-Risk Findings
| Path | Hardcoded/Static Source | Impact | Risk | Status |
|---|---|---|---|---|
| `Karum.Api/wwwroot/js/app.js` | `const BASRA_ZONES = [...]` legacy static zones | Legacy web client can diverge from DB `DeliveryZones` | Medium | Not fixed (legacy UI path) |
| `karum_retailer/lib/screens/register_screen.dart` | `_fallbackLocations` map | Registration can use fallback locations if location API is unavailable | Medium | Not fixed |
| `karum_retailer/lib/features/home/home_providers.dart` | `BannerItem.fallback(...)` demo banners | Home banners become marketing demo copy on failure | Medium | Not fixed |

## Fixed In This Audit
| Path | Issue | Fix |
|---|---|---|
| `admin-panel/src/pages/Merchants.tsx` | Static `FALLBACK_LOCATIONS` used when locations API fails | Removed fallback dataset; city selector now depends on API data and warns on failure |
| `merchant-dashboard/src/pages/Settings.tsx` | Static `FALLBACK_LOCATIONS` used when locations API fails | Removed fallback dataset; city/zones are API-backed only with explicit error message |

## Recommendation
- Prioritize removing `repository.dart` from active retailer routes (or fence it behind explicit demo mode) before closed beta.
