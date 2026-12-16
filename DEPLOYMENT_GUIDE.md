# BH FINDER — Free Cloud Deployment Guide ($0/Month)

This guide deploys **BH FINDER** completely free (no credit card required) using:
- **MySQL Database:** [TiDB Cloud Serverless](https://tidbcloud.com/) *(easiest)* or [Aiven Free MySQL](https://aiven.io/)
- **Laravel 13 API (`backend/`):** [Render](https://render.com/) (Free Docker Web Service via `render.yaml`)
- **Flutter Web Frontend (`frontend/`):** [Vercel](https://vercel.com/) (Free Static CDN)

---

## Step 1: Create Your Free Cloud MySQL Database

### Option 1A — TiDB Cloud Serverless *(Recommended — Easiest TLS Setup)*
1. Sign up free at **https://tidbcloud.com/** (no credit card required).
2. Click **Create Cluster** → choose **Starter (Free Serverless)** → pick the region closest to you (e.g., Singapore).
3. Click **Connect** → click **Generate Password** and save:
   - `DB_HOST` (e.g., `gateway01.ap-southeast-1.prod.aws.tidbcloud.com`)
   - `DB_PORT` (`4000`)
   - `DB_USERNAME` (e.g., `2abcXYZ.root`)
   - `DB_PASSWORD`
4. Open the TiDB SQL Editor (or connect via MySQL CLI) and run:
   ```sql
   CREATE DATABASE IF NOT EXISTS bh_finder_laravel CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
   ```
5. Keep `MYSQL_ATTR_SSL_CA=/etc/ssl/certs/ca-certificates.crt` (already set in `render.yaml`!).

### Option 1B — Aiven Free MySQL 8
1. Sign up free at **https://aiven.io/** → **Create Service** → **MySQL** → **Free Plan**.
2. Copy `Host`, `Port`, `User`, `Password`, `Database` (`defaultdb` or create `bh_finder_laravel`), and download **CA Certificate (`ca.pem`)**.
3. On Render (Step 2), set `MYSQL_ATTR_SSL_CA` to blank and paste the contents of `ca.pem` into `MYSQL_ATTR_SSL_CA_CONTENT` (the Docker entrypoint automatically writes `/tmp/mysql-ca.pem` and configures PDO SSL).

---

## Step 2: Push Your Repo to GitHub & Deploy `backend/` on Render

1. Initialize Git and push `C:\laragon\www\bh_finder` to a GitHub repository (make sure `.env` is ignored — `.gitignore` already excludes it).
2. Generate a fresh Laravel `APP_KEY` locally:
   ```powershell
   cd C:\laragon\www\bh_finder\backend
   php artisan key:generate --show
   ```
3. Go to **https://dashboard.render.com/** → **New +** → **Blueprint** → select your GitHub repository (Render automatically reads `render.yaml`).
4. Fill in the prompted environment variables:
   - `APP_KEY`: the `base64:...` key generated above
   - `APP_URL`: `https://bh-finder-api.onrender.com` *(match your Render service URL)*
   - `FRONTEND_URL`: `https://your-app.vercel.app` *(update this once Vercel gives you your live URL in Step 3!)*
   - `DB_HOST`, `DB_PORT`, `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD` from Step 1
   - `SEED_ADMIN_EMAIL` & `SEED_ADMIN_PASSWORD`: your production Admin login credentials
5. Click **Apply** and wait ~3–5 minutes for the Docker build.
   - On startup, `backend/docker/entrypoint.sh` automatically runs migrations, imports the initial seeded properties/rooms, restores the 16 seeded room photos, and runs `php artisan ai:train`.
6. Test your live API health endpoint:
   ```
   https://bh-finder-api.onrender.com/api/health
   ```
   Expected response: `{"success":true,"status":"ok","service":"bh-finder-api"}`
   *(Optional: After the first successful boot, you can set `RUN_LEGACY_SEED=false` on Render for faster cold starts.)*

---

## Step 3: Deploy `frontend/` (Flutter Web) on Vercel

### Method A — Fastest & Most Reliable (Vercel CLI, ~15 seconds)
Build locally with your live Render API URL, then push the built bundle straight to Vercel:
```powershell
cd C:\laragon\www\bh_finder\frontend
flutter build web --release --dart-define=API_BASE_URL=https://bh-finder-api.onrender.com/api
cd build\web
npx vercel --prod
```
*(Because `frontend/web/vercel.json` is automatically copied into `build/web/vercel.json`, all GoRouter URLs like `/map`, `/search`, `/owner/dashboard`, and `/admin/ai-models` work seamlessly on page refresh!)*

### Method B — GitHub Auto-Deploy on Vercel
1. Go to **https://vercel.com/new** → import your GitHub repository.
2. Set **Root Directory** to `frontend` (Vercel reads `frontend/vercel.json` and runs `scripts/vercel-build.sh`).
3. Under **Environment Variables**, add:
   - `API_BASE_URL` = `https://bh-finder-api.onrender.com/api`
4. Click **Deploy**. *(First build takes ~3–5 minutes because it downloads the Flutter stable SDK.)*

---

## Step 4: Final CORS Sync & Live Checklist

1. Copy your final Vercel URL (e.g., `https://bh-finder.vercel.app`) with **no trailing slash**.
2. In **Render → Environment**, set `FRONTEND_URL=https://bh-finder.vercel.app` and click **Save Changes** (triggers a quick restart).
3. Verify live:
   - Visit `https://bh-finder.vercel.app/` → cities load from your live MySQL database
   - Visit `https://bh-finder.vercel.app/map` → all 17 boarding houses & OpenStreetMap tiles load
   - Visit `https://bh-finder.vercel.app/login` → sign in with your `SEED_ADMIN_EMAIL` / `SEED_ADMIN_PASSWORD` (or seeded owner `juan.delacruz@email.com` / `password`)
   - Check room photos load over HTTPS with zero Mixed Content or CORS errors

---

## Free-Tier Notes to Keep in Mind
- **Render Cold Start:** Render's free Web Service sleeps after 15 minutes of inactivity. The first request after sleeping takes ~30–50 seconds; subsequent requests are instant.
- **Newly Uploaded Room Photos on Render Free Tier:** The 16 seeded room photos are bundled in the Docker image and always persist. Any *new* photos uploaded by owners on Render's free tier are stored on ephemeral container disk and will reset when Render redeploys/restarts. To make newly uploaded photos permanent for free, connect a free **Supabase Storage** or **Cloudinary** bucket in `backend/config/filesystems.php`.
