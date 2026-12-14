# Karum merchant dashboard

[Open the demo](https://nachos0.github.io/karum-marketplace/) or run the same build locally. You’ll need Node.js 22.12 or later and npm. The commands below were tested with Node 26 and npm 11.

## Run the demo

```sh
git clone https://github.com/Nachos0/karum-marketplace.git
cd karum-marketplace/merchant-dashboard
npm ci
npm run build:demo
npm run preview:demo
```

Open the local URL Vite prints. The demo entry point is [demo/main.tsx](demo/main.tsx). It uses [sample data](demo/sample.ts) ending on 30 November 2026. It needs no database, account or API keys. The Arabic font is bundled with its [license](demo/public/LICENSE.txt).

## Run the browser tests

From the same directory, after building the demo, run

```sh
npx playwright install chromium
npm run test:demo
```

If you already have Chromium, set `PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH` to its executable path instead of downloading it. The tests start their own preview on port 4382. They check the four date ranges, comparison control, keyboard navigation, order filters, phone layout and outgoing requests.

## Connect the normal app

For the signed-in version you need a development API and an existing test merchant account. If someone else runs the API, skip straight to the dashboard settings.

1. Install the .NET 10 SDK and PostgreSQL. Create a separate local development database. The [API startup code](../Karum.Api/Program.cs) runs migrations and other schema updates when it starts.
2. In your API terminal, set `ASPNETCORE_ENVIRONMENT` to `Development`, `ConnectionStrings__DefaultConnection` to your development database connection string and `Jwt__Secret` to your own randomly generated signing secret. Keep them out of the repo.
3. From `merchant-dashboard`, run `dotnet run --project ../Karum.Api --no-launch-profile --urls http://localhost:5092`. For sign-in you’ll also need the environment’s configured verification service or local test flow.
4. In `merchant-dashboard/.env.local`, set `VITE_API_URL=/api`. The [Vite proxy](vite.config.ts) forwards API requests to localhost port 5092 by default. Set `KARUM_API_ORIGIN` in the shell before starting Vite if your API uses another local address.
5. In a second terminal, run `npm run dev` from `merchant-dashboard` and open the printed URL. For a separate API origin, set `VITE_API_URL` to its full URL ending in `/api`. Allow the dashboard origin in the development API.

Run `npm run build` for the normal client. Its output goes to `dist/`. The public demo is the separate `demo/dist/` output. Only that directory belongs on the `gh-pages` branch.

## Things to check before a live release

- Keep signing keys and database credentials on the server. Vite exposes client configuration to anyone who loads the page.
- Confirm sign-out clears the last merchant’s data on shared devices. Check that a new order refreshes the overview, then try temporarily disconnecting.
- Test a real development account against a disposable database. The browser tests above only cover the standalone demo.

See [architecture and data notes](../docs/merchant-overview.md) for the API contract and known limitations.
