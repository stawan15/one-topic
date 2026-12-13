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
- **Live news deck** — real headlines with images from Thai, world, cyber, and
  CVE feeds in a swipeable phone view. Separate from the curated daily brief.
- **RSS candidates** — fetch headlines from public feeds and pick one in the admin.
- **Simple admin** — write, preview, publish, unpublish, and delete topics.
- **Email subscriptions** — double opt-in, confirmation email, one-click unsubscribe.
- **Daily email** — send today's brief to confirmed subscribers. Duplicate sends are blocked.
- **Demo content** — a welcome brief and two accurate explainers, so the site is not empty.

---

## Thai version and swipe mode

- Switch between English and Thai with the **EN / ไทย** button in the header.
- On a first visit, a browser that prefers Thai is sent to the Thai site automatically.
- Thai briefs use Thai dates (Buddhist year) and Thai fonts. The topic form has a
  **Language** field, so one site can publish both languages.
- The daily email picks the right language for each subscriber.
- Open `/swipe` on a phone for a card deck: **swipe left** for the next brief,
  **swipe right** to go back, and **tap** a card to read it. Buttons and keyboard
  arrows work too.
- Mobile readers get a bottom tab bar: Today, Swipe, Archive, Subscribe.

### Thai news sources

The seed file adds these Thai RSS feeds:

| Source | Category | Feed |
| --- | --- | --- |
| BBC Thai | World | `feeds.bbci.co.uk/thai/rss.xml` |
| ไทยรัฐ | World | `thairath.co.th/rss/news` |
| ข่าวสด | World | `khaosod.co.th/feed` |
| มติชน | World | `matichon.co.th/feed` |
| ประชาไท | Politics | `prachatai.com/rss` |
| The Standard | Culture | `thestandard.co/feed/` |
| ประชาชาติธุรกิจ | Business | `prachachat.net/feed` |
| อมรินทร์ทีวี | World | `amarintv.com/rss/news` |

`mix one_topic.fetch_news` fetches every active source. In the admin, the
Candidates page shows the headlines that match the language you are using.

### Cyber, CVE, and tech feeds

- **Cyber/CVE:** The Hacker News, BleepingComputer, Krebs on Security, The Record,
  CyberScoop, Dark Reading, SecurityWeek, CISA Advisories, SANS ISC, Exploit-DB,
  CVEfeed, and The Register Security.
- **Thai tech:** Beartai, Techsauce, and The Standard Tech.

### Live news deck (`/news`)

The public news deck is for keeping up with real headlines. It is separate from
the curated daily brief.

- Filters: **ทั้งหมด / ไทย / ต่างประเทศ / ไซเบอร์** (All / Thai / World / Cyber).
- Swipe left for the next story, right to go back, tap to open the publisher.
- Cards use the image from the RSS item when the publisher provides one. If not,
  the app fetches the page's `og:image` and caches it for a week; sources with no
  usable image get a styled placeholder.
- `mix one_topic.fetch_news` refreshes the deck. Existing URLs are updated in
  place, so summaries, images, and dates stay fresh.
- The deck shows publisher-provided RSS headlines and short summaries, and
  always links to the original. The curated daily brief follows the stricter
  content rules below.
- On this Mac, a `launchd` job runs the fetch at **00:30, 06:30, 12:30, and 18:30** every day (every 6 hours).
  Logs go to `log/news_fetch.log`.

---

## Quick start

### 1. Start PostgreSQL

Use a local PostgreSQL server. On macOS with Homebrew:

```bash
brew services start postgresql@18
```

If your database user, password, or host differs, edit `config/dev.exs` and
`config/test.exs`.

### 2. Install dependencies and set up the database

```bash
mix setup
```

This installs dependencies, creates the database, runs migrations, and seeds:

- 3 demo briefs
- 9 public RSS sources

### 3. Start the site

```bash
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

```bash
mix one_topic.fetch_news
```

Or use **Admin → Candidates → Fetch latest news**.

This stores headlines from the active RSS sources as candidate articles. They
appear immediately in the public `/news` swipe deck. It does not publish a
curated daily brief; that still needs an editor.

### 2. Pick one story

Open **Admin → Candidates**, read the headline and summary, and press
**Use this story**.

The topic form opens with the title, summary, category, source name, and source
link filled in. Write 3 bullets and a short "why it matters". Add 2–4 words to
know. Check the facts. Publish.

### 3. Send the daily email

```bash
mix one_topic.send_daily
```

Or use **Admin → Send email**.

Only confirmed subscribers receive it. The `deliveries` table makes sure each
subscriber gets a topic at most once.

### 4. Schedule it

Use cron, macOS `launchd`, Windows Task Scheduler, or a platform scheduler.

On this Mac, a LaunchAgent at
`~/Library/LaunchAgents/com.stawan15.onetopic.fetch-news.plist` refreshes the
news deck at **00:30, 06:30, 12:30, and 18:30** every day (every 6 hours). Logs are in `log/news_fetch.log`.
Remove it with `launchctl bootout gui/$(id -u) <path-to-plist>`.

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
| `lib/one_topic_web/locale.ex` | English/Thai dictionary, dates, category names |
| `lib/one_topic_web/live/news_live.ex` | Public swipe deck for real headlines (`/news`) |
| `lib/one_topic_web/live/` | Public and admin LiveViews, including `/swipe` |
| `assets/js/swipe_deck.js` | Shared swipe gesture for the news and brief decks |
| `lib/one_topic_web/controllers/locale_controller.ex` | Stores the EN/TH choice |
| `lib/one_topic_web/router.ex` | Public routes and the protected `/admin` area |
| `priv/repo/seeds.exs` | Demo briefs and RSS sources |
| `test/` | Context, email, and LiveView tests |

---

## Commands

```bash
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
