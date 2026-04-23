---
trigger: always_on
---

# Kārum B2B Wholesale Marketplace - Project Memory

## 🏗️ Project Overview

**Kārum** is an asset-light B2B wholesale marketplace designed for the Iraqi market. It connects wholesale merchants with local retailers. The platform does not take on inventory risks or process online payments (strictly Cash on Delivery / COD).

*   **Repository Location:** `/home/nachos/Documents/karum_the_app`
*   **Database:** PostgreSQL (`karum_db`, user: `karum_admin`)
*   **Backend Base URL:** `http://localhost:5091`

## 🧰 Tech Stack

*   **Backend:** C# ASP.NET Core Web API, Entity Framework Core, PostgreSQL
*   **Frontend (Retailer App):** Flutter, Riverpod (State Management), Hive (Offline caching)
*   **Frontend (Merchant Dashboard):** Vanilla JavaScript, HTML, CSS (served directly by ASP.NET Core)
*   **Design Theme:** Copper/Bronze (`#B87333`)
*   **Data Models:** `User` (Base), `Merchant`, `Retailer`, `SuperAdmin`, `Product`, `Order`, `OrderItem`, `SystemSetting`, `OtpCode`

## ✅ Completed Features & Integrations

### Database & Foundational Logic
*   Removed all mock data to transition the DB to a production-ready state.
*   Fixed foreign key constraints and ID leakage issues.
*   Standardized order IDs to a short, readable 6-character format (`#XXXXXX`).

### Live Exchange Rate Engine
*   Prices in the database are stored in USD (`BasePriceUSD`).
*   Implemented a `SystemSettings` table to store a dynamic USD-to-IQD exchange rate.
*   The dashboard allows merchants to update this rate.
*   The Flutter app fetches the live rate and calculates all display prices and cart totals dynamically in IQD.

### Merchant & Order Logic
*   **Single-Merchant Cart Enforcement:** A single cart/order can only contain items from ONE specific merchant.
*   **Minimum Order Value (MOV):** Merchants define an MOV (in IQD). The Flutter app validates cart totals against this MOV before allowing checkout (shows progress banners).
*   **Inventory Tracking:** Products now have a `StockQuantity`.
    *   Fulfilling (`AcceptOrder`) an order automatically decrements the stock.
    *   Products table in the Dashboard allows inline editing of stock quantities.
    *   Flutter app displays visual indicators (grayscale image, "Out of Stock" badges, low stock warnings) and disables the Add to Cart button when stock is 0.

### Authentication System
*   **Primary Flow:** Shifted from Email/Password to **Phone Number + OTP**.
*   **Backend:** `AuthController` has `/send-otp` and `/verify-otp` endpoints. Stores OTPs in a dedicated table. Implemented phone number normalization (ensures `+964` format). Automatically creates a `Retailer` account if verified phone number doesn't exist.
*   **Flutter:** Implemented `PhoneLoginScreen` (input with fixed prefix) and `OtpScreen` (6-digit auto-advancing boxes, countdown timer).
*   **Security:** Issues real JWT tokens with 90-day expiry.
*   *Legacy email and Google Auth endpoints remain in the code for compatibility but aren't prominent in the primary user flow.*

### UI Enhancements
*   **Categories:** Replaced slow network images (Unsplash) with instant-render local assets (Gradients + Emojis) to completely eliminate network latency and loading failures in the Flutter app.
*   **Filters:** Implemented functional category tabs in the Flutter app (All, Companies, Offers) using Riverpod State Management to toggle layout views.
*   **Dashboard Polish:** Added live stats, shortened order IDs, and status change dropdowns for past orders.

## 🐛 Current Open Issues / Bugs

1.  **OTP Verification Failure:** The user reported that "the otp is always wrong".
    *   *Investigation Notes:* The OTPs are successfully saving to the database. The bug appears to be related to timezone handling during verification. The `ExpiresAt` gets saved with local DB timezone (`+03:00`), but the C# backend verifies expiration against `DateTime.UtcNow`. This mismatch causes valid codes to be evaluated as expired if the kind mismatch isn't handled correctly when EF reads it back, or there might be an issue with phone number string normalization between the send and verify steps.

## 🗺️ Roadmap & Next Steps

Based on previous sprint planning:

*   **Sprint 2 (Next Immediate Priority): Retailer Profile & Fulfillment Data**
    *   Force Retailers to complete their profile (Exact Address/Location, Full Name) before checkout so merchants can actually deliver the orders.
*   **Sprint 3: Notifications & Convenience**
    *   WhatsApp integration (link generation or Twilio API) for order status updates.
    *   Reorder functionality for retailers.
    *   In-app notifications.
*   **Sprint 4: Analytics & UX**
    *   More advanced analytics in the dashboard.
    *   Favorites / Wishlist in the Flutter app.
*   **Sprint 5: Admin & Document Generation**
    *   PDF invoice generation for merchants.
    *   Super Admin panel for platform-wide oversight.

## ⚖️ Unbreakable Rules for this Agent
1.  Single-merchant checkout is mandatory. No mixed carts.
2.  Prices must be stored in USD and converted dynamically to IQD format.
3.  Mobile app must function Offline-First (caching text/prices via Hive, network for images).
4.  A Force Update mechanism is required to block usage of outdated mobile app versions.
5.  All payments are strictly Cash On Delivery (COD) – do not implement online payment gateways.

