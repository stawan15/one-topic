# One Topic

**One important news story each day, in about 90 seconds. Simple English, no endless feed.**

Repository: <https://github.com/stawan15/one-topic>

One Topic is a small daily news brief. It picks one story, explains what happened,
why it matters, and the words you need to know. Readers can switch between a
1-minute and a 3-minute version, listen with the browser voice, and open the
original source at the bottom.

The site never copies a full article. Every brief is a short summary with a link
to the publisher.

---

## Features

- **Today's brief** — one published topic per day, newest first in the archive.
- **1 min / 3 min reading modes** — skim the summary and 3 bullets, or read the full brief.
- **Words to know** — a small glossary for difficult words.
- **Listen** — uses the browser's built-in text-to-speech. No audio files.
- **RSS candidates** — fetch headlines from public feeds and pick one in the admin.
- **Simple admin** — write, preview, publish, unpublish, and delete topics.
- **Email subscriptions** — double opt-in, confirmation email, one-click unsubscribe.
- **Daily email** — send today's brief to confirmed subscribers. Duplicate sends are blocked.
- **Demo content** — a welcome brief and two accurate explainers, so the site is not empty.

---

## Quick start

### 1. Start PostgreSQL

On this Windows machine, the development database lives in
`C:\Users\eemevuo\source\tools\pgdata`:

```powershell
pg_ctl -D "C:\Users\eemevuo\source\tools\pgdata" -l "C:\Users\eemevuo\source\tools\postgresql.log" -o "-p 5432" start
```

If you use another PostgreSQL server, edit `config/dev.exs` and `config/test.exs`.

### 2. Install dependencies and set up the database

```powershell
mix setup
```

This installs dependencies, creates the database, runs migrations, and seeds:

- 3 demo briefs
- 9 public RSS sources

### 3. Start the site

```powershell
mix phx.server
```

Open <http://localhost:4000>.

### 4. Open the admin

Open <http://localhost:4000/admin>.

Development login:

- **Username:** `admin`
- **Password:** `admin`

Change `ADMIN_PASSWORD` before deploying.

---

## Daily workflow

### 1. Fetch the morning headlines

```powershell
mix one_topic.fetch_news
```

Or use **Admin → Candidates → Fetch latest news**.

This stores headlines from the active RSS sources as candidate articles. It does
not publish anything.

### 2. Pick one story

Open **Admin → Candidates**, read the headline and summary, and press
**Use this story**.

The topic form opens with the title, summary, category, source name, and source
link filled in. Write 3 bullets and a short "why it matters". Add 2–4 words to
know. Check the facts. Publish.

### 3. Send the daily email

```powershell
mix one_topic.send_daily
```

Or use **Admin → Send email**.

Only confirmed subscribers receive it. The `deliveries` table makes sure each
subscriber gets a topic at most once.

### 4. Schedule it

Use Windows Task Scheduler, cron, or a platform scheduler.

Example cron (run the fetch early, then send after you publish):

```cron
30 5 * * * cd /path/to/one_topic && mix one_topic.fetch_news
0 7 * * * cd /path/to/one_topic && mix one_topic.send_daily
```

For a production release, call the functions through the release:

```bash
bin/one_topic eval "OneTopic.News.Fetcher.fetch_all()"
bin/one_topic eval "OneTopic.Newsletter.send_daily()"
```

This version sends when the task runs. Run it at the time you want readers to
get the email. Per-timezone scheduling is a next step.

---

## News sources

The seed file adds these public RSS feeds:

| Source | Category | Feed |
| --- | --- | --- |
| BBC World | World | `feeds.bbci.co.uk/news/world/rss.xml` |
| BBC Technology | Technology | `feeds.bbci.co.uk/news/technology/rss.xml` |
| The Guardian World | World | `theguardian.com/world/rss` |
| The Guardian Science | Science | `theguardian.com/science/rss` |
| NPR News | World | `feeds.npr.org/1001/rss.xml` |
| Al Jazeera | World | `aljazeera.com/xml/rss/all.xml` |
| Ars Technica | Technology | `feeds.arstechnica.com/arstechnica/index` |
| NASA | Science | `nasa.gov/feed/` |
| ESPN | Sports | `espn.com/espn/rss/news` |

You can add or disable sources in the `sources` table. Check each publisher's
terms before using their feed. Do not republish full articles.

---

## Email

### Development

The app uses the Swoosh **Local** adapter. Emails do not leave your computer.

- Confirmation emails and admin-sent daily emails appear at
  <http://localhost:4000/dev/mailbox>.
- The `mix one_topic.send_daily` task runs in a separate process, so its emails
  may not appear in the running server's mailbox. Use the admin button if you
  want to preview the daily email locally.

### Production

Set these environment variables:

| Variable | Purpose |
| --- | --- |
| `DATABASE_URL` | PostgreSQL connection string |
| `SECRET_KEY_BASE` | Phoenix secret (`mix phx.gen.secret`) |
| `PHX_HOST` | Public hostname |
| `ADMIN_USER` | Admin username |
| `ADMIN_PASSWORD` | Strong admin password (required in prod) |
| `MAIL_FROM` | Verified sender address, e.g. `hello@yourdomain.com` |
| `RESEND_API_KEY` | Resend API key for confirmation and daily emails |

The production mailer uses [Resend](https://resend.com). The free tier is enough
for a small daily list. Set up SPF, DKIM, and DMARC for your domain before
sending to real readers.

---

## Project layout

| Path | What it does |
| --- | --- |
| `lib/one_topic/news.ex` | Context: topics, sources, candidates, subscribers, deliveries |
| `lib/one_topic/news/topic.ex` | Topic schema and validations |
| `lib/one_topic/news/fetcher.ex` | RSS/Atom fetch and parse with `Req` + `SweetXml` |
| `lib/one_topic/newsletter.ex` | Confirmation and daily email builder |
| `lib/one_topic_web/live/` | Public and admin LiveViews |
| `lib/one_topic_web/router.ex` | Public routes and the protected `/admin` area |
| `priv/repo/seeds.exs` | Demo briefs and RSS sources |
| `test/` | Context, email, and LiveView tests |

---

## Commands

```powershell
mix phx.server                  # start the site
mix test                        # run tests
mix precommit                   # format, compile with warnings as errors, test
mix one_topic.fetch_news        # fetch RSS candidates
mix one_topic.send_daily        # send today's brief to confirmed subscribers
mix ecto.reset                  # drop, recreate, migrate, and seed (destroys local data)
```

---

## Roadmap

- Per-timezone daily scheduling (Oban or a platform scheduler).
- AI draft helper: turn a selected article into a first simple-English draft.
- Admin screens to add, edit, and disable RSS sources.
- Category filters and "surprise me" archive browsing.
- Open Graph images and a sitemap for sharing and SEO.
- Deployment guide (Render, Fly.io, or Kamal).

---

## Content rules

- Write your own summary. Do not copy the full article.
- Always link to the original source.
- Quote at most one or two sentences.
- Check names, numbers, and dates before publishing.
- AI tools may help with a first draft, but a human publishes.
- Use simple English: short sentences, common words, and a small glossary.

---

## License

No license has been added yet. Add one before accepting outside contributions.
