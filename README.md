# PlotTheirFuture

Wedding microsites with a **fractional home registry**. A couple registers their wedding, a platform
admin approves it and assigns a flat, and guests receive a WhatsApp invitation. Guests RSVP and
gift square feet, bricks, or a rupee amount on a live floor plan. Every gift gets a signed
marriage-gift receipt (Income Tax Act Sec. 56(2)(x)). Gifts flow into an escrow ledger that the
couple can settle with platform compliance approval, and a live LED stage screen celebrates gifts
and blessings at the venue.

| Folder | Stack | What it is |
| --- | --- | --- |
| [`backend/`](backend) | NestJS 12, Mongoose + MongoDB, Redis + BullMQ, Socket.IO, Zod | REST API, auth, business logic, workers, realtime |
| [`frontend/web/`](frontend/web) | Next.js 16 (App Router), React 19, Tailwind CSS 4, TanStack Query | Guest microsite, checkout, receipts, host console, platform desk, compliance desk, stage screen |
| [`frontend/mobile/`](frontend/mobile) | Flutter (Dart 3.13), Riverpod 3, dio, socket_io_client | Guest and host companion app (Android, iOS, web) |
| [`docs/`](docs) | — | Architecture, API reference, environment variables, deployment |

## Features

- **Accounts**:
  - Phone OTP sign-in over WhatsApp, with MSG91 SMS as the fallback.
  - Password sign-in after the profile is completed (name, occupation, password).
  - Profile fields include email, locale (`en`, `hi`, `te`) and a message opt-out. A user can delete their account.
  - Short-lived JWT access tokens and rotating refresh tokens, with reuse detection.
- **Wedding registration**:
  - A signed-in user submits the couple, city, date, contact number, invitation card, cover, video and ceremonies.
  - Uploading an invitation card (image or PDF) fills in the couple names and city when the file text can be read.
  - Ceremony venues are pinned on an OpenStreetMap picker.
  - The wedding stays private until a platform admin approves it.
- **Platform desk** (`/admin/platform`, platform admins only):
  - **Approvals**: approve, reject or request changes, and assign an available flat when approving.
  - **Flats**: catalog of homes (project, location, type, price per sq.ft., brick ratio, amenities, photos and a drawn floor plan). Statuses are `AVAILABLE`, `RESERVED`, `COMPLETED` and `ARCHIVED`.
  - **Users**: search, assign `ADMIN`, `HOST`, `GUEST` or `USER`, and block or unblock.
  - Also covers KYC review, complaints, localized site content, gift search, analytics and an audit log.
- **Weddings and roles**:
  - The host (bride or groom) and co-host get full control.
  - Family leads manage their guest list and invitations.
  - Venue staff can moderate and run the stage.
  - Platform admins run the platform desk and the compliance desk.
  - A wedding link can be `PUBLIC`, `PRIVATE` or `PAUSED`.
- **Guest management**: cohorts, seat limits, per-ceremony invitations, CSV import and export, family-lead attribution, and a follow-up nudge for guests who have not RSVP'd.
- **WhatsApp dispatch**: approved templates and per-guest magic links, sent through a BullMQ queue with live progress.
- **Ceremonies**: itinerary, maps, photos, live streams, `.ics` calendar files, and automatic WhatsApp reminders two hours before each ceremony.
- **RSVP**: party size within the invitation limit, per-ceremony attendance, food preference (`VEG`, `NON_VEG`, `JAIN`, `OTHER`), dietary needs, travel, stay and shuttle details, a WhatsApp confirmation, a host summary and CSV export.
- **Home registry**:
  - Guests gift in three modes: whole square feet (`SQFT`), bricks inside a square foot (`BRICK`, using the wedding's brick ratio), or a rupee amount that buys whole bricks (`AMOUNT`).
  - Square feet are reserved atomically with a Redis lock and a conditional update inside a MongoDB transaction. Bricks are allocated across open tiles. Each user can hold at most three pending gifts, and holds expire after the wedding's cart TTL.
  - Payment is through Razorpay (UPI, cards, netbanking) with signature verification and webhooks, or a built-in mock provider for development.
  - Expired holds are released automatically, and late payments are flagged for refund.
  - Hosts can hide gift amounts from guests and set a minimum gift.
- **Receipts**: an HMAC-signed receipt number, a PDF certificate, a public verification page, and delivery over WhatsApp.
- **Blessings**: text blessings pass a profanity filter and go live immediately. Photo blessings wait for a moderator. All appear on a live wall.
- **Finance**:
  - An escrow ledger with credit, debit and refund entries.
  - Settlements to a builder escrow or home loan account need two approvals: the host or co-host requests, the host approves, then a separate compliance officer approves and records the disbursement.
  - Contributions can be exported as CSV.
- **Live updates**: registry tiles, gifts, blessings, RSVPs and dispatch progress are pushed over Socket.IO, scaled across instances through Redis.
- **Stage screen**: a full-screen display with the floor-plan fill, celebration overlays, a blessing ticker and table QR codes.
- **Inbox**: in-app notifications and device-token registration for iOS, Android and web.
- **Content**: intro screens, the gifting disclaimer, terms and privacy are stored per locale (`en`, `hi`, `te`) and edited by a platform admin.

## Quick start (Docker)

```bash
cp backend/.env.example backend/.env    # defaults work for local use
docker compose up --build -d
docker compose --profile tools run --rm seed   # optional demo data
```

- Web: <http://localhost:3000>
- API: <http://localhost:5000/api/v1>
- API docs (Swagger): <http://localhost:5000/api/docs>

## MongoDB Atlas

The API connects with `MONGODB_URI`. Transactions (gift checkout, settlements, guest import) need a replica set. Atlas clusters are replica sets.

1. Create a cluster and a database user with read/write access to one database.
2. Under Network Access, allow the IP of the machine that runs the API.
3. In Atlas, choose Connect → Drivers and copy the `mongodb+srv://` connection string.
4. Copy `backend/.env.example` to `backend/.env` (that file is gitignored). Set:
   - `MONGODB_URI=mongodb+srv://<username>:<password>@<cluster-url>/<database-name>`
   - `JWT_SECRET` to any non-empty value. Access tokens are signed with `JWT_ACCESS_SECRET`, and links with `JWT_LINK_SECRET`. Both of those, plus `OTP_PEPPER` and `RECEIPT_SIGNING_SECRET`, must be at least 32 characters (`openssl rand -hex 32`).
5. Do not commit `.env` or put a real password in `.env.example`.

Existing PostgreSQL data is not copied. Pointing `MONGODB_URI` at an empty database starts a new one. Mongoose creates indexes on connect.

Docker Compose can run a single-node replica set instead of Atlas. The set advertises the hostname `mongo`, which resolves only on the Compose network, so the API container uses it. A process on the host (`pnpm start:dev`) should use Atlas.

## Quick start (local development)

Prerequisites: Node.js 22+, pnpm 10, a MongoDB replica set (Atlas, or the Compose `mongo` service for the containerised API), Redis 7+, and Flutter with Dart 3.13+ for the mobile app.

```bash
# 1. Redis (and Mongo, if you are not using Atlas)
docker compose up -d redis

# 2. API
cd backend
cp .env.example .env        # then set MONGODB_URI and the secrets
pnpm install
pnpm db:seed                # demo wedding "sanvi-santosh"
pnpm start:dev              # http://localhost:5000

# 3. Web
cd ../frontend/web
cp .env.example .env.local
pnpm install
pnpm dev                # http://localhost:3000

# 4. Mobile (optional)
cd ../mobile
flutter pub get
flutter run --dart-define=API_URL=http://10.0.2.2:5000 --dart-define=WEB_URL=http://10.0.2.2:3000
```

### Demo accounts (after `pnpm db:seed`)

In development (`EXPOSE_DEV_OTP=1`), the one-time code is shown on the sign-in screen and printed
in the API log.

| Role | Phone |
| --- | --- |
| Host (bride) | `+919000000001` |
| Co-host (groom) | `+919000000002` |
| Family lead (`rao-family`) | `+919000000003` |
| Venue staff | `+919000000004` |
| Platform compliance admin | `+919000000099` |
| Guest (Ravi Teja) | `+919848012345` |

Open <http://localhost:3000/w/sanvi-santosh> as a guest, <http://localhost:3000/admin> as a host,
or <http://localhost:3000/admin/platform> as the platform admin. New couples register at
<http://localhost:3000/register>.

## Tests and checks

```bash
cd backend && pnpm lint && pnpm test && pnpm test:e2e   # e2e starts an in-memory MongoDB replica set and needs Redis (see docs/DEPLOYMENT.md)
cd frontend/web && pnpm lint && pnpm build
cd frontend/mobile && flutter analyze && flutter test
```

The same checks run in GitHub Actions ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)).

## Documentation

- [Architecture](docs/ARCHITECTURE.md): components, data model, money flow, realtime, background jobs.
- [API reference](docs/API.md): every endpoint, its roles and the live events. An interactive version is served at `/api/docs`.
- [Environment variables](docs/ENVIRONMENT.md): backend, web and mobile configuration, plus WhatsApp template formats.
- [Deployment](docs/DEPLOYMENT.md): Docker Compose, containers, managed services, Razorpay and WhatsApp go-live checklist.
- [Original specifications](docs/specs): product PDFs and mockups.
