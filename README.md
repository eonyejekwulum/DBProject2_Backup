# Anna's Flooring — full-stack development package

A local Windows development foundation for a flooring sales and installation business. Stack: **Apache 2.4 frontend web server + Node.js/Express REST API + MySQL 8**.

## Included

- Complete MySQL schema for accounts, client profiles, admins, clearly fake demo-card records, product catalog, project requests, rooms, room products, photos, quote revisions, quote line items, negotiation messages, installation orders, actual material usage, bill revisions, bill items, disputes, and payments.
- Seven sample flooring products with the example prices from the project brief.
- Express API with bcrypt password hashing, JWT authentication, client/admin role checks, rate-limited login/register, project/photo handling, quote negotiation and acceptance, order/material tracking, bill/dispute handling, payment record support, and ten admin reports.
- Browser frontend for registration/login, product catalog, multi-room requests, quote viewing and negotiation, order viewing, bills/disputes, product management, project rejection/quoting, installation updates, material usage, bill creation, and reports.
- Windows PowerShell helpers, Apache virtual-host examples, ER diagram, SQL report queries, and this setup guide.

## Requirements

- Node.js 20 or newer (Node 22 LTS recommended) and npm
- MySQL Server 8.0.16 or newer (for enforced CHECK constraints)
- MySQL Workbench
- Apache HTTP Server 2.4 with `mod_proxy`, `mod_proxy_http`, and `mod_headers`
- Windows PowerShell

## 1. Extract the project

Extract this ZIP to `C:\Projects\annas-flooring`. Paths below assume that location. The project root contains `backend`, `database`, `frontend`, `windows`, `deploy`, and `docs`.

## 2. Create the database

1. Open MySQL Workbench and connect as a database administrator.
2. Open and execute `database/schema.sql`.
3. Open and execute `database/seed.sql`.
4. Open `windows/setup-database.sql`, replace the example password, and execute it as a database administrator. The API account receives only SELECT/INSERT/UPDATE/DELETE privileges; it does not receive schema-administration privileges.

The schema creates database `annas_flooring`. For a clean installation, import this updated schema before the seed data. If you imported an earlier version of this project schema, back up any data and recreate the local development database before importing this version, because the `payment_methods` table has changed from provider-token fields to fake demo-card fields. Seed data creates seven products: solid oak hardwood ($7.50/sq. ft.), engineered wood ($6.25/sq. ft.), luxury vinyl plank ($4.25/sq. ft.), laminate ($3.50/sq. ft.), porcelain tile 12x24 ($3.95/sq. ft.), ceramic tile 12x12 ($2.75/sq. ft.), and carpet ($3.25/sq. ft.).

Verify with:

```sql
USE annas_flooring;
SELECT COUNT(*) AS products FROM product_catalog;
SHOW TABLES;
```

Expected product count after the first seed run: `7`.

## 3. Configure and start the Express API

Open PowerShell:

```powershell
cd C:\Projects\annas-flooring
.\windows\start-api.ps1
```

The first run copies `backend/.env.example` to `backend/.env` and opens it. Set:

- `DB_USER=annas_app`
- `DB_PASSWORD` to the password you set in `windows/setup-database.sql`
- `JWT_SECRET` to a long random secret (at least 32 characters)
- `FRONTEND_ORIGIN=http://annas-flooring.local`

Save the file and run the script again. It installs npm packages and starts the API on port 3000. Keep the terminal open.

You can generate a JWT secret in PowerShell:

```powershell
[guid]::NewGuid().ToString('N') + [guid]::NewGuid().ToString('N')
```

Health test: open `http://127.0.0.1:3000/api/health`. Expected JSON includes `"status":"ok"` and `"database":"connected"`.

## 4. Create Anna's administrator account

Open a second PowerShell window:

```powershell
cd C:\Projects\annas-flooring\backend
npm run create-admin -- anna@example.com "Use-A-Long-Unique-Password" Anna Johnson
```

Choose a unique strong password. This command creates the user and matching admin profile. Do not register Anna as an ordinary client.

## 5. Configure Apache

1. Locate Apache's `httpd.conf`.
2. Ensure the following modules are enabled (remove leading `#` if present):

```apache
LoadModule proxy_module modules/mod_proxy.so
LoadModule proxy_http_module modules/mod_proxy_http.so
LoadModule headers_module modules/mod_headers.so
```

3. Include or copy `windows/apache-vhost.conf` into Apache's configuration. Update `C:/Projects/annas-flooring/frontend` if your project is in a different folder.
4. Add this line to the Windows hosts file at `C:\Windows\System32\drivers\etc\hosts` (edit as Administrator):

```text
127.0.0.1 annas-flooring.local
```

5. Validate and restart Apache. For example, from Apache's `bin` folder:

```powershell
.\httpd.exe -t
.\httpd.exe -k restart
```

6. Open `http://annas-flooring.local`.

Apache serves the static frontend and proxies `/api` requests to Express on port 3000. During early development, you can also open `frontend/index.html` through a local static server, but use Apache for the intended setup.

## 6. Main user workflows

### Client

- Register with name, email, password, phone, and address.
- Browse the product catalog.
- Submit a project request with multiple rooms, dimensions or area, requested product, removal requirement, installation preference, dates, budget, notes, and up to five images.
- Review quote revisions, send negotiation messages/counterproposals, accept, or reject a quote.
- View accepted installation orders.
- View bills and submit disputes.

### Anna / administrator

- Sign in using the administrator account.
- Review project requests, reject with a reason, or create and send a quote revision.
- Manage products (add/archive).
- Update installation status and completion details; record actual material usage.
- Generate bill revisions and respond to disputes.
- Run all ten dashboard reports. For the accepted-sales report, select a year and month.

## 7. API summary

- `POST /api/auth/register`, `POST /api/auth/login`, `GET /api/auth/me`
- `GET /api/products`, `POST/PUT/DELETE /api/products`
- `GET /api/projects`, `POST /api/projects`, `GET /api/projects/:id`
- `POST /api/projects/:id/photos`, `GET /api/projects/:id/photos/:photoId`
- `POST /api/projects/:id/quotes`, `GET /api/projects/:id/quotes`, `POST /api/quotes/:id/respond`
- `GET /api/orders`, `PATCH /api/orders/:id`, `POST /api/orders/:id/material-usage`
- `GET /api/bills`, `POST /api/orders/:id/bills`, `POST /api/bills/:id/disputes`
- `GET /api/payment-methods`, `POST /api/payment-methods`, `DELETE /api/payment-methods/:id`
- `POST /api/bills/:id/payments` (client-facing simulated demo payment), `GET /api/admin/disputes`, `POST /api/disputes/:id/respond`
- `GET /api/admin/reports/:name`; names: `bestCustomers`, `windowShoppers`, `salesByMonth`, `inactiveClients`, `largestProject`, `popularMaterials`, `materialOverrun`, `overdueBills`, `problemCustomers`, `excellentCustomers`.

Authenticated endpoints require `Authorization: Bearer <JWT>`. Admin endpoints require the admin role.

## 8. Security and production-readiness notes

- **Demo-only card records:** Registration saves a fake card identifier such as `DEMO-0001`, cardholder name, brand, and expiration date in `payment_methods`. The database constraint rejects ordinary card-number formats because the identifier must begin with `DEMO-`. CVV is not collected or stored. Never enter real payment-card information in this local simulation.
- **Simulated payments:** Clients can select a saved demo card and pay a bill using the application. The API writes a successful demo transaction to `payments` and updates the bill balance/status. No bank, card network, or external payment provider is contacted; the simulated payment is not a real transfer of funds. The payment API is `POST /api/bills/:id/payments`. The registration form accepts only a synthetic identifier such as `DEMO-0001`; the database also checks the `DEMO-` prefix. The fake identifier is not a usable payment-card number.
- The current frontend uses a lightweight browser UI and prompt-based actions for a few administrative steps. It is a functional development interface, not a polished production UX.
- Add email verification, password reset, CSRF strategy if cookie sessions are adopted, stronger audit logging, backup/restore, HTTPS, antivirus/image scanning, upload retention controls, and automated tests before public deployment.
- Protect `.env`, use HTTPS in production, restrict CORS, run Node under a process manager/service account, and store uploaded photos outside the public document root. Photo files are stored under `storage/uploads` outside Apache’s public document root; photo downloads are authenticated through the API.
- This package does not include production payment gateway credentials, live card charging, email/SMS delivery, or a hosted production deployment.

## 9. Database design and reports

See `docs/ER-DIAGRAM.md` for the ER diagram, cardinality notes, participation assumptions, and design decisions. `database/reports.sql` contains all ten dashboard queries in SQL form. The dashboard API uses equivalent parameterized query definitions; the month/year report requires `year` and `month` query parameters.

## 10. Validation performed for this package

The Node.js source files were syntax-checked with `node --check`. The SQL schema and report scripts are supplied for execution against your local MySQL 8 server; this package was not connected to your local database or Apache instance during generation. After importing the schema, run the health check and perform the end-to-end workflow tests above.
