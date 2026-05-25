# Retailer App Configuration

The retailer app uses `--dart-define` values at build/run time.

## Required for production

- `API_URL` (example: `https://api.karum.iq/api`)

Production builds fail on startup if `API_URL` is missing.

## Optional for development/testing

- `DEMO_MODE=true` enables demo fallback data in supported screens.
- If `DEMO_MODE` is not enabled, no demo business data is used.
- Development builds can use localhost API default (`http://localhost:5092/api`) only when `API_URL` is not provided.

## Examples

```bash
flutter run --dart-define=API_URL=https://api.karum.iq/api
```

```bash
flutter run --dart-define=API_URL=http://localhost:5092/api --dart-define=DEMO_MODE=true
```
