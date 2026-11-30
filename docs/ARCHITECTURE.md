# Architecture

```
 Guests / hosts                         Venue LED screen
 ┌──────────────┐  ┌──────────────┐     ┌──────────────┐
 │ Next.js web  │  │ Flutter app  │     │ /stage/:slug │
 └──────┬───────┘  └──────┬───────┘     └──────┬───────┘
        │ REST /api/v1 + Socket.IO /live        │
        └──────────────┬────────────────────────┘
               ┌───────▼────────┐  webhooks   ┌───────────┐
               │  NestJS API    │◄────────────│ Razorpay  │
               │  (+ workers)   │────────────►│ Meta WA / │
               └──┬─────────┬───┘   messages  │ MSG91     │
                  │         │                 └───────────┘
          ┌───────▼──┐  ┌───▼─────┐      ┌───────────────┐
          │ MongoDB  │  │  Redis  │      │ Local disk/S3 │
          └──────────┘  └─────────┘      └───────────────┘
```

## Backend (`backend/`)

NestJS 12 as ESM, with one module per domain under `src/`:

| Module | Responsibility |
| --- | --- |
| `auth` | Phone OTP (hashed and peppered, with cooldowns and attempt limits), password sign-in after the profile is completed, JWT access tokens, rotating refresh sessions with reuse detection, profile updates and account deletion |
| `access` | `WeddingAccessService`. Resolves the caller's role in a wedding from the database on every request (tenant isolation). |
| `weddings` | Wedding creation and settings, rooms and tiles, members, media, dashboard, public feed and invitation links |
| `ceremonies` | Itinerary, `.ics` export, reminder jobs |
| `guests` | Guest list (`Invitation`), CSV import and export, lead attribution |
| `dispatch` | WhatsApp invitation campaigns, sent through the `dispatch` queue with per-message status |
| `rsvp` | Guest RSVP within seat limits, summaries, CSV export |
| `registry` | Floor-plan state, tile locking, contributions, hold expiry, donor wall |
| `payments` | Pluggable provider (`mock` or `razorpay`), checkout, signature verification, webhooks (stored in `PaymentEvent` for idempotency) |
| `receipts` | Canonical receipt payload, HMAC signature, PDF rendering (pdfkit), public verification |
| `finance` | Escrow ledger and settlement workflow with dual control |
| `platform` | Flat catalog, wedding registration and approval, KYC, localized content, user directory, complaints, gift search, analytics and the audit log |
| `blessings` | Blessings with photo upload, profanity filter, moderation |
| `stage` | Stage-screen payload and QR codes |
| `notifications` | WhatsApp Cloud API and MSG91 drivers, with a console driver for development, a `NotificationLog` audit trail, the in-app inbox and device tokens |
| `realtime` | Socket.IO gateway (`/live`), Redis adapter, and a Redis emitter for worker processes |
| `storage` | Local disk or S3-compatible object storage |
| `jobs` | BullMQ queue registration |
| `database` | One Mongoose connection (`MONGODB_URI`), closed on shutdown |
| `models` | Schemas, indexes, ObjectId references, and application-level cascades |
| `health` | Liveness, database and Redis checks |

Cross-cutting concerns:

- A global JWT guard, with `@Public()` opting a route out.
- Zod validation through `@Body({ schema })` and `@Param`/`@Query` schemas.
- A global exception filter that produces the `{ statusCode, code, message, errors }` envelope.
- Throttling, Helmet, CORS from `CORS_ORIGINS`, and a raw body for webhook signatures.

### Data model (Mongoose, `backend/src/models/schemas.ts`)

Documents use an ObjectId `_id`. JSON responses expose it as `id` (24 hex characters). Relations are ObjectId references and are loaded with `populate` where the API used to join. Indexes are declared on the schemas and built when the process connects. Uniqueness that used to be a nullable SQL unique column (receipt number, provider order id) is a partial unique index, so several documents may omit the field.

There are no foreign-key cascades. `src/models/cascades.ts` deletes or clears dependent documents when an invitation, ceremony, wedding, or user is removed. Replacing rooms is refused while contributions exist (the old restrict rule).

- **Users and sessions:** `User` (phone is unique, plus `isPlatformAdmin`, a product `role` of `ADMIN`, `HOST`, `GUEST` or `USER`, optional password hash, occupation, locale, message opt-out and a block flag) and `Session` (hashed refresh token, rotation, reuse detection).
- **Weddings:**
  - `Wedding`: couple, property, rate per sq.ft. in paise, presets, cart hold TTL, escrow and RERA details, stage display mode. Also the approval state (`PENDING`, `APPROVED`, `REJECTED`, `CHANGES_REQUESTED`), link visibility (`PUBLIC`, `PRIVATE`, `PAUSED`), the assigned `flatId`, brick ratio, minimum gift, optional target amount, KYC fields and a flag that hides gift amounts from guests.
  - `WeddingMember`: HOST, CO_HOST, LEAD (with a label) or VENUE.
  - `Approval`: one decision record per review (admin, decision, reason).
- **Platform catalog and support:**
  - `Flat` and `FlatArea`: a home the admin can assign. Areas carry square feet and a rectangle (`x`, `y`, `w`, `h`) used by the architectural floor plan.
  - `PlatformContent`: disclaimer, intro screens, terms, privacy and message templates, each localized in English, Hindi and Telugu.
  - `Complaint`, `AuditLog`, `InAppNotification` and `DeviceToken`.
- **Guests:**
  - `Ceremony`.
  - `Invitation`: one per phone per wedding, holding cohort, seat limit, registry visibility, `refToken` magic link and `refLead`.
  - `InvitationCeremony` and `Rsvp`.
- **Registry:**
  - `RoomZone` (key, name, sq.ft.). On an assigned flat these are copied from `FlatArea`, including the floor-plan rectangle.
  - `FloorTile`: one document per sq.ft., with status `OPEN`, `HOLD` (plus `lockedUntil`) or `FUNDED`, linked to its contribution. Brick gifts also store `fundedBricks` and `heldBricks` against the wedding's brick ratio.
  - `BrickAllocation`: bricks held, funded or released on one tile for one contribution.
  - `Contribution`: `PENDING`, then `SUCCESS`, `FAILED`, `EXPIRED`, `CANCELLED` or `REFUND_REQUIRED`. `unitKind` is `SQFT`, `BRICK` or `AMOUNT`. It also stores the receipt number, hash and signature.
- **Money:** `LedgerEntry` (`CREDIT`, `DEBIT`, `REFUND`), `Settlement` (`REQUESTED` → `HOST_APPROVED` → `APPROVED` → `DISBURSED`, or `REJECTED`) and `PaymentEvent`.
- **Other:** `Blessing`, `Dispatch` with `DispatchMessage`, and `NotificationLog`.

### Gift lifecycle

1. **Lock.** The guest picks a room and a gift mode, and `POST /registry/lock-tile` runs:
   - `SQFT` takes a per-wedding Redis lock. Inside a MongoDB transaction it selects `OPEN` tiles, or held tiles whose hold has expired, and claims them with a conditional `updateMany` (the same tiles cannot be claimed twice). MongoDB has no `FOR UPDATE SKIP LOCKED`. It marks them `HOLD` until `now + cartHoldTtlSec`.
   - `BRICK` and `AMOUNT` use the same lock and transaction, but they fill remaining brick capacity on tiles (`brickRatio` bricks per square foot, default 10). An amount is converted to whole bricks at `ratePerSft / brickRatio`.
   - It creates a `PENDING` contribution, with an order from the provider. A wedding can require a minimum gift (`minGiftPaise`).
   - Each user can have at most 3 open holds.
2. **Pay.** The guest opens the signed `/pay/:id?t=` page, which uses Razorpay Checkout or the mock panel.
3. **Confirm.** Either the checkout signature (`/verify`) or the webhook confirms the payment. `confirmPaid` is idempotent:
   - Tiles become `FUNDED`, the contribution becomes `SUCCESS`, and a `CREDIT` ledger entry is written.
   - The receipt number is signed.
   - The `receipts` job renders the PDF and sends it on WhatsApp.
   - Live events are emitted.
4. **Late payments.** If the payment lands after the hold expired and the tiles were re-sold, the contribution becomes `REFUND_REQUIRED` and is shown to admins.
5. **Expiry.** The `maintenance` queue runs every 15 seconds. It releases expired holds and marks pending contributions `EXPIRED`.

### Settlements

```
Host or co-host requests  →  Host approves  →  Compliance approves  →  Compliance disburses
   (REQUESTED)              (HOST_APPROVED)       (APPROVED)            (DISBURSED, DEBIT entry)
```

- A request cannot exceed the available balance: the escrow balance minus settlements still in progress.
- Compliance approval must come from someone other than the requester and the host approver.
- Any step before disbursement can reject the settlement, with a reason.

### Background jobs (BullMQ on Redis)

| Queue | Jobs |
| --- | --- |
| `dispatch` | One job per invitation message. Updates `DispatchMessage` and emits `dispatch.progress`. |
| `receipts` | Render the receipt PDF and send it on WhatsApp |
| `reminders` | Delayed job per ceremony, 2 hours before the start, sent to guests attending that ceremony |
| `maintenance` | Repeating `expire-holds` job every 15 seconds |

Jobs retry 5 times with exponential backoff. Workers run in the API process when `RUN_WORKERS=1`,
and the same image can run as dedicated workers (see [DEPLOYMENT.md](DEPLOYMENT.md)).

### Realtime

`/live` is a Socket.IO namespace authenticated with the access token. Clients `join` a wedding
channel (`wedding`, `admin` or `stage`) after a role check. The Redis adapter fans events out
across API replicas, and worker-only processes publish through `@socket.io/redis-emitter`.

## Web (`frontend/web/`)

- **Framework:** Next.js 16 App Router with `cacheComponents`. Pages are thin server components that render client views inside `<Suspense>`.
- **Data:** TanStack Query fetches through `src/lib/api.ts`. It is a typed `fetch` wrapper that adds the bearer token, refreshes once on a 401 with single-flight, and normalises errors.
- **Auth:** `src/lib/auth.tsx` keeps tokens in `localStorage` and exposes `useAuth()`. `RequireAuth` shows the OTP sign-in inline.
- **Live updates:** `src/lib/live.ts` provides a typed `useLive(slug, channel, handlers)` hook that patches the query cache.
- **Styling:** Tailwind CSS 4, with design tokens and utilities in `app/globals.css`.

| Route | Purpose |
| --- | --- |
| `/` | Landing page and celebrations feed. Signed-in users also see their weddings. |
| `/login` | OTP sign-in, and password sign-in once a profile exists |
| `/register` | Wedding registration wizard: invitation card, couple, media, ceremonies (with a map pin) and review |
| `/welcome` | Post-sign-in welcome |
| `/profile` | Name, email, occupation, locale, message opt-out |
| `/notifications` | In-app inbox |
| `/w/[slug]` | Guest microsite (WhatsApp magic links add `?ref_token=`, which pre-fills sign-in): hero, countdown, itinerary, RSVP, architectural floor plan and gift sheet (sq.ft., bricks or amount), your gifts, donor wall, blessings |
| `/pay/[id]` | Checkout (Razorpay or mock) with a hold countdown |
| `/thank-you/[id]` | Gift certificate and receipt PDF |
| `/verify`, `/verify/[receiptNumber]` | Public receipt verification |
| `/why-gift`, `/security`, `/help` | Product explainer, security FAQ, and help |
| `/terms`, `/privacy` | Localized terms and privacy, served from platform content |
| `/admin` | My weddings, and create a wedding (`/admin/new`) |
| `/admin/[slug]` | Host console. Tabs are filtered by role: overview, guests, ceremonies, invitations, RSVPs, gifts, blessings, escrow and payouts, stage and QR, settings. |
| `/admin/platform` | Platform desk: wedding approvals, the flat catalog and users |
| `/admin/compliance` | Platform compliance desk for settlements |
| `/stage/[slug]` | Full-screen LED stage display |

## Mobile (`frontend/mobile/`)

The Flutter app uses Riverpod 3 for state, dio with a token-refresh interceptor, tokens in
`flutter_secure_storage`, and `socket_io_client` for live updates.

- First launch shows the localized intro screens, then a permissions prompt. Magic links (`app_links`) open a wedding.
- Guests get the invitation, RSVP, the architectural floor plan, gifting by square foot, brick or amount, blessings, and the live stage.
- Hosts register a wedding in the app and, with leads, also get the dashboard, WhatsApp dispatch and the stage screen.
- Payment and receipt pages open in the browser on the web app, so the payment flow and its compliance live in one place.

See [`frontend/mobile/README.md`](../frontend/mobile/README.md).
