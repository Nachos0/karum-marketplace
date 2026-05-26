# Retailer First Order And Login Flow

1. Retailer opens `/m/{merchantSlug}` catalog.
2. Retailer adds items and submits guest order with name/phone/shop/area/address.
3. API stores guest order via `POST /api/catalog/{merchantSlug}/orders`.
4. UI prompts OTP login after order confirmation.
5. After OTP login, UI calls `POST /api/catalog/orders/{orderNumber}/claim`.
6. API links order to authenticated retailer only if retailer phone == guest order phone.
7. Retailer reads history from `GET /api/orders/me` and may use `POST /api/orders/quick-reorder`.

Security note: claiming orders by entering a phone number alone is not allowed.
