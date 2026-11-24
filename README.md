# Mosque Information System (Sistem Informasi Masjid)

A decoupled mosque information system: a Laravel JSON API with three isolated
Filament admin panels, and a public Astro site built as static HTML.

This README describes the code that is actually in the repository. The public
website is the Astro build in `Frontend-Astro/`; the Laravel `GET /` route only
serves a small HTML5 UP "Dimension" landing page (`resources/views/home.blade.php`)
and is not the visitor-facing site.

---

## What is implemented

| Area | What exists | Where it is managed |
| :--- | :--- | :--- |
| Daily prayer times | Today's Subuh, Dzuhur, Ashar, Maghrib and Isya times for Jakarta, plus Imsak, Terbit and Dhuha. Fetched in the browser from the public MyQuran API and shown on the home page under the location section (`#jadwal-shalat`). | `PUBLIC_SHOLAT_KOTA` in `Frontend-Astro/.env` (default `1301`) |
| Event agenda | Upcoming, ongoing, finished and cancelled mosque activities with dates, speaker, location, poster and rich-text description. | Takmir panel → `JadwalKegiatan` |
| Financial transparency | Income/expense categories and transactions, plus a public dashboard with totals, monthly chart, category shares and a searchable ledger with CSV export. | Bendahara panel → `KategoriKeuangan`, `TransaksiKeuangan` |
| Admin access | Role-isolated panels at `/admin`, `/bendahara` and `/takmir`. | Seeded users (see below) |

What is **not** implemented: jamaah accounts or login/register endpoints, a
donation/donor entity, an announcements entity, and a working contact form
(the form action is `#`). Laravel Sanctum is installed but no authenticated
route uses it. `html5up-dimension/` is an unused design reference.

---

## Requirements

- **PHP** >= 8.3 with the extensions required by your chosen database (`pdo_pgsql` / `pdo_mysql` / `pdo_sqlite`), plus `mbstring`, `openssl`, `curl`, `intl`
- **Composer** 2.x
- **Node.js** >= 22.19 and npm (see `Frontend-Astro/.node-version`)
- **Database**: PostgreSQL, MySQL or SQLite

Verified with Laravel Framework 13, Filament v3, Astro 7 and Tailwind CSS 4.

---

## Installation

### 1. Clone the repository

```bash
git clone https://github.com/your-username/sistem-informasi-masjid-laravel.git
cd sistem-informasi-masjid-laravel
```

### 2. Laravel backend

```bash
composer install
cp .env.example .env
php artisan key:generate
```

Set the database connection in `.env`. The example file defaults to SQLite;
the local development setup can use PostgreSQL:

```env
DB_CONNECTION=pgsql
DB_HOST=127.0.0.1
DB_PORT=5432
DB_DATABASE=masjid
DB_USERNAME=your_db_username
DB_PASSWORD=your_db_password
```

Uploaded receipts and event posters are stored on the `public` disk, so create
the symlink before using the admin panels:

```bash
php artisan storage:link
php artisan migrate --seed
```

`--seed` creates the three demo accounts below, five income and five expense
categories, 24 months of sample transactions and 16 sample activities.

### 3. Astro frontend

```bash
cd Frontend-Astro
npm install
cp .env.example .env
```

Set these variables in `Frontend-Astro/.env`:

```env
SITE=https://your-domain.com
PUBLIC_API_BASE_URL=http://localhost:8000/api
PUBLIC_SHOLAT_KOTA=1301
```

| Variable | Purpose |
| :--- | :--- |
| `SITE` | Absolute public address used for canonical tags, Open Graph, sitemap and robots.txt. Without it every page ships `noindex` and points at `example.com`. |
| `PUBLIC_API_BASE_URL` | Base URL of the Laravel API. No trailing slash. |
| `PUBLIC_SHOLAT_KOTA` | MyQuran city code for prayer times. `1301` is Kota Jakarta; find other codes at `https://api.myquran.com/v1/sholat/kota/cari/<city name>`. Defaults to `1301` when unset. |

The `PUBLIC_` prefix makes these values available to browser code. The same
values must be present in the host's build environment when deploying.

---

## Running locally

Use two terminals.

**Terminal 1 — Laravel API and admin panels** (project root):

```bash
php artisan serve --port=8000
```

- API: `http://localhost:8000/api/v1/...`
- Bendahara: `http://localhost:8000/bendahara/login`
- Takmir: `http://localhost:8000/takmir/login`
- Admin: `http://localhost:8000/admin/login`

**Terminal 2 — public website** (`Frontend-Astro/`):

```bash
npm run dev
```

- Website: `http://localhost:4321`

The prayer schedule needs internet access to reach `api.myquran.com`. The
Laravel API must be running for the agenda and finance sections to load.

---

## Default accounts

Created by `php artisan migrate --seed`, password `password123` for all three:

| Role | Email | Panel | Access |
| :--- | :--- | :--- | :--- |
| Bendahara | `bendahara@masjid.com` | `/bendahara` | Transaction categories, transactions, finance widgets |
| Takmir | `takmir@masjid.com` | `/takmir` | Activity schedule, posters, activity widgets |
| Admin | `admin@masjid.com` | `/admin`, and the other two panels | All panels |

A bendahara cannot open `/takmir`, and a takmir cannot open `/bendahara`.
Change these passwords before exposing the site publicly.

---

## Public API

All four Laravel endpoints are public and unauthenticated. Responses are
wrapped as `{"status": "success", "data": ...}`.

| Endpoint | Returns |
| :--- | :--- |
| `GET /api/v1/keuangan/ringkasan` | Total income, total expense, cash balance, and formatted rupiah strings |
| `GET /api/v1/keuangan/transaksi` | Paginated transactions; optional `?jenis=pemasukan\|pengeluaran`, `?page`, `?limit` |
| `GET /api/v1/kegiatan` | Paginated activities, earliest first; optional `?status=`, `?page`, `?limit` |
| `GET /api/v1/kegiatan/{slug}` | One activity by slug |

Prayer times are **not** a Laravel endpoint: the browser calls MyQuran directly
(`https://api.myquran.com/v1/sholat/jadwal/{city}/{year}/{month}/{day}`) using
the current date in `Asia/Jakarta`, so the schedule is correct before 07:00 WIB
when the UTC date is still yesterday. No API key is required.

---

## Public pages

| Route | Content | Data source |
| :--- | :--- | :--- |
| `/` | Home: location, prayer schedule, upcoming activities, facilities, gallery, FAQ | Markdown + Laravel API + MyQuran API |
| `/jadwal/` | Event agenda with status filters | Laravel API |
| `/jadwal/{slug}/` | Static activity detail pages | Laravel API at build time |
| `/jadwal/detail/` | Client-side detail fallback | Laravel API |
| `/keuangan/` | Finance dashboard | Laravel API |
| `/about/`, `/contact/` | Static pages | Markdown collections |
| `/legal/{id}/` | Privacy and terms | Markdown collection |
| `/llms.txt`, `/robots.txt`, `/sitemap.xml` | Machine-readable files | Site config and content collections |

"Jadwal" in the navigation means the **event agenda**. The daily prayer
schedule is the `#jadwal-shalat` section on the home page.

---

## Checks and production build

From `Frontend-Astro/`:

```bash
npm run build          # static output -> dist/
npm run cms -- check   # editor config vs content schema
npm run check          # Astro/TypeScript diagnostics
```

`npm run build` fails on a missing or mistyped content field. At the time of
writing, `npm run check` still reports three pre-existing diagnostics in
`src/lib/site.ts` and `src/layouts/BaseLayout.astro`: the vendored `Locale`
type only allows `"en" | "tr"`, while this site uses `"id"`. They do not block
the build.

Before building for production, set `SITE`, `PUBLIC_API_BASE_URL` and
`PUBLIC_SHOLAT_KOTA` in the build environment. Deploy the contents of
`Frontend-Astro/dist/` to any static host. `Frontend-Astro/public/_headers`
already includes `https://api.myquran.com` in the CSP `connect-src`; hosts that
do not read `_headers` need the same allowance configured, or the prayer
schedule will be blocked by the browser. `Frontend-Astro/wrangler.jsonc`
contains the Cloudflare configuration.

On the Laravel server:

```bash
php artisan config:cache
php artisan route:cache
php artisan view:cache
php artisan icons:cache
```

`route:cache` works with the current closure-based API routes. If the Laravel
API is unreachable during a static build, no `/jadwal/{slug}/` pages are
generated; the `/jadwal/detail/` fallback still resolves those slugs in the
browser.

---

## Demo placeholders still in the code

- `Frontend-Astro/src/lib/site.ts` still has `info@example.com` and `+62 21 555 0142`; the build warns about them.
- The hero title in `Frontend-Astro/src/i18n/id.json` is still `Lore Ipsum Dolor Sit Amet`.
- The seeded events and transactions are sample data, not real mosque records.

---

## License

The project is open-sourced under the [MIT License](LICENSE). The Astro
frontend is derived from the Larkin template and carries its own
[`LICENSE.md`](Frontend-Astro/LICENSE.md) and image license.
