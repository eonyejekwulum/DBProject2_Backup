# Anna's Flooring — ER diagram and assumptions

The diagram uses Mermaid ER notation. `||` is exactly one, `o|` is zero or one, and `o{` is zero or many.

```mermaid
erDiagram
    USERS ||--o| CLIENTS : "has client profile"
    USERS ||--o| ADMINS : "has admin profile"
    CLIENTS ||--o{ PAYMENT_METHODS : "stores fake demo-card records"
    CLIENTS ||--o{ PROJECT_REQUESTS : submits
    PROJECT_REQUESTS ||--|{ ROOMS : contains
    ROOMS ||--o{ ROOM_PRODUCTS : requests
    PRODUCT_CATEGORIES ||--o{ PRODUCT_CATALOG : classifies
    PRODUCT_CATALOG ||--o{ ROOM_PRODUCTS : selected_for
    PROJECT_REQUESTS ||--o{ PROJECT_PHOTOS : has
    PROJECT_REQUESTS ||--o{ QUOTES : receives
    QUOTES ||--o{ QUOTE_LINE_ITEMS : contains
    QUOTES o|--o{ QUOTES : supersedes
    QUOTES ||--o{ NEGOTIATION_MESSAGES : has
    QUOTES ||--o| INSTALLATION_ORDERS : accepted_as
    INSTALLATION_ORDERS ||--o{ MATERIAL_USAGE : records
    PRODUCT_CATALOG ||--o{ MATERIAL_USAGE : installed
    QUOTE_LINE_ITEMS o|--o{ MATERIAL_USAGE : estimated_by
    INSTALLATION_ORDERS ||--o{ BILLS : billed_by
    BILLS ||--o{ BILL_LINE_ITEMS : contains
    BILLS ||--o{ BILL_DISPUTES : disputed_by
    BILLS ||--o{ PAYMENTS : paid_by
    PAYMENT_METHODS o|--o{ PAYMENTS : used_for
```

## Assumptions and design decisions

1. `users` is the authentication identity table. `clients` and `admins` are role-specific profiles. A user has one role in this implementation; the schema permits one client or admin profile per user.
2. IDs are generated with `AUTO_INCREMENT`. Email is unique. Passwords are stored only as bcrypt hashes.
3. A project belongs to exactly one client and has one or more rooms. Each room can request multiple products through `room_products`. Width and length are stored in feet; `area_sqft` may be supplied directly. The API calculates area when both dimensions are present and no explicit area is supplied.
4. Each project can have up to five photos. The API enforces this under a project-row lock. Files are stored on the server; the database stores metadata and paths. Photo retrieval is authenticated.
5. Product prices are catalog prices at the time the quote is built; quote line items retain their own unit price and extended amount so later catalog price changes do not rewrite historic quotes.
6. Each quote revision is a new `quotes` row with a revision number and `supersedes_quote_id`. Line items and negotiation messages remain attached to the specific revision. A quote can create at most one installation order.
7. An accepted quote creates the installation order in a transaction. An order records the agreed total, schedule, actual install date, completion date, and status.
8. Material usage stores estimated and actual quantities separately, along with the actual unit cost used for the overrun report. It is recorded per installed product/order.
9. Each bill revision is a new `bills` row linked to the previous revision. Bill line items, disputes, and payments remain historical records. The latest revision can be identified by highest revision number per order.
10. This is a classroom/local simulation. `payment_methods` stores a synthetic card identifier beginning with `DEMO-`, cardholder name, brand, expiration month/year, and a display suffix. It rejects ordinary card-number formats and never collects or stores CVV. Do not enter real payment-card data.
11. The `payments` table records simulated successful transactions with unique `DEMO-TXN-` references. A client can pay the outstanding bill balance using a saved demo card. No bank, card network, or external payment processor is contacted; the payment is only a database record.
12. Money uses `DECIMAL`, not floating-point columns. Dates use MySQL `DATE` for service dates and timestamps for events. Foreign keys protect referential integrity; checks enforce nonnegative values and valid dimensions.
13. Soft product archival uses `is_active`; historical quote/order records continue to reference archived products.
14. `reports.sql` defines the ten requested business reports. Dashboard report endpoints run equivalent parameterized SQL. Query 8 treats a bill as overdue when its due date has passed by more than seven days; query 9 evaluates late payment relative to the due date. Query 10 requires every bill for a client to have been paid within 24 hours of bill creation.

## Participation and key constraints

- A client may have zero or many projects; every project must reference one client.
- A project must have at least one room at submission (API validation); a room must reference one project.
- A quote must belong to one project and have one or more line items at creation (API validation).
- An installation order references exactly one accepted quote; the unique constraint on `installation_orders.quote_id` prevents duplicate orders for the same quote.
- A bill must reference one installation order. An order may have multiple bill revisions.
- A payment references one bill; a bill may have zero or many payment transactions.
- A dispute references one bill and the user who opened it; a bill may have multiple dispute records over time.
