# Deploying One Topic for Free (Render + Neon)

This repository includes a production `Dockerfile`, `render.yaml` Blueprint, and automatic database migration + RSS source seeding on startup.

## 1. Create a Free PostgreSQL Database on Neon

1. Sign in at [neon.tech](https://neon.tech) and create a new project.
2. Pick **AWS Asia Pacific (Singapore) `ap-southeast-1`** for lowest latency from Thailand.
3. Click **Connect** and copy the PostgreSQL connection string (`postgresql://...`).
   - Both the **Pooled** (`-pooler`) and **Direct** Neon URLs work out of the box (`config/runtime.exs` automatically configures SSL, `channel_binding`, and `prepare: :unnamed` for pooled hosts).

## 2. Deploy the Web Service on Render (Free Blueprint)

1. Sign in at [dashboard.render.com](https://dashboard.render.com).
2. Click **New + → Blueprint** and connect your GitLab repo (`sutipojr/one-topic`).
3. Render automatically reads `render.yaml` (`plan: free`, `region: singapore`, `runtime: docker`).
4. Fill in the prompted environment variables:
   - `DATABASE_URL` — paste the Neon connection string from Step 1
   - `ADMIN_PASSWORD` — choose a strong password for `/admin`
   - `OPENCODE_API_KEY` — your OpenCode Go API key (optional here; you can also set or change it later in `/admin/settings`)
5. Click **Apply**. On first boot, `/app/bin/server` automatically:
   - Runs `OneTopic.Release.migrate_and_seed/0` (Ecto migrations + all 32 curated Thai/World/Cyber RSS feeds)
   - Starts the Phoenix server on Render's `PORT` and `RENDER_EXTERNAL_HOSTNAME`
   - Boots `OneTopic.News.Autopilot`, which fetches fresh headlines and publishes today's Thai & English briefs automatically

## 3. Optional: Auto-Wake at 07:05 AM Thailand Time (Free Cloudflare Worker Cron)

Render's free web service sleeps after 15 minutes of inactivity. To have today's brief already published before you open the app each morning, add a tiny free **Cloudflare Worker** with a Cron Trigger (`5 0 * * *` = 07:05 AM `UTC+7`):

```js
export default {
  async scheduled(_event, _env, _ctx) {
    // Wakes Render -> Autopilot runs 5s after boot -> publishes today's TH + EN briefs
    await fetch("https://one-topic.onrender.com/health");
  },
};
```

> Replace `one-topic.onrender.com` with your actual Render URL or custom domain (`PHX_HOST`).

## Optional Production Env Vars

| Variable | Default | Purpose |
| :--- | :--- | :--- |
| `PHX_HOST` | `RENDER_EXTERNAL_HOSTNAME` | Set if you attach a custom domain |
| `POOL_SIZE` | `5` | Ecto DB pool size (5 fits Render 512MB RAM + Neon Free) |
| `RUN_MIGRATIONS` | `true` | Set to `false` if you run `/app/bin/migrate` separately |
| `RESEND_API_KEY` | *(unset)* | Optional Resend API key for daily subscriber emails |
| `MAIL_FROM` | `hello@one-topic.example` | Sender address when `RESEND_API_KEY` is configured |
