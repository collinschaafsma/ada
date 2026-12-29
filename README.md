# Ada — Personal Local AI Assistant (Pure Blood)

Ada is a native, local-first personal assistant written in **[Blood](https://blood-lang.org/)** (`v0.0.25`) — zero Python, zero Node, zero Playwright. It compiles to a single native ELF binary (`~/.local/bin/ada`) that:

- Drives local Chromium directly over raw TCP + RFC 6455 WebSocket **Chrome DevTools Protocol (CDP)** to collect X.com timelines/lists into daily AI briefings
- Pulls **AI Research & Engineering** developments outside X via a native multi-source fetcher (Hugging Face Daily Papers & Trending Models APIs, OpenAI/DeepMind/Google Research/Hugging Face/Anthropic blogs, Simon Willison/Raschka/Interconnects/Latent Space/Import AI/Lil'Log, HN AI stories >100 pts, and keyword-filtered arXiv)
- Connects to **Gmail / IMAP** (App Password) and **Google Workspace OAuth2** (`gmail_api` + **Google Calendar**) to scan, analyze, and silently archive inbox noise every 3 hours, surface open loops & recurring subscriptions, and send weekday morning meeting prep briefs (`ada cal today` / `ada cal prep`)
- Connects to **Monarch Money** via its official read-only MCP server (`scope=mcp:read` OAuth2 PKCE + local `Get*`/`List*` allowlist) for weekly personal finance & recurring-bills briefs (`ada finance`)
- Connects to **Strava API v3** (read-only OAuth2 `read,activity:read_all,profile:read_all`) to sync bike rides, Zwift sessions, hikes, and gear mileage into SQLite (`ada strava`) and feed the Sunday Weekly Agency Mirror
- Tracks **personal agency** locally in SQLite: voice/CLI captures (`ada cap`), goals (`ada goals`), workouts (`ada workout`), active learning queue & 3x/week deep dives (`ada learn`), and Sunday Weekly Agency Mirror (`ada review`)
- Persists state, deduplication, sender rules, and audit logs in pure-Blood SQLite (`bsqlite`)
- Serves a private, mobile-first **pure-Blood WASM PWA** (`ada serve`, built on [`anomalyco/blood-web`](https://github.com/anomalyco/blood-web) + Blood's native `http` server, exposed privately over Tailscale HTTPS) with 5 tabs: Today, Briefs Reader, Tasks & Goals, Strava Fitness, and Mail Undo

## Repository Structure

```text
~/Projects/ada/
├── package.blood              # Blood manifest (`bsqlite`, `toml`, `md`, `http`, `xml`)
├── package.lock
├── main.blood                 # Top-level `ada` CLI
├── automations/               # Timed automation subsystem (`ada auto ...`)
│   ├── models.blood           # Types, errors, JSON structs
│   ├── config.blood           # ~/.config/ada/config.toml, .env, jobs/*.toml
│   ├── db.blood               # Pure-Blood `bsqlite` runs, dedupe items, KV memory
│   ├── cdp.blood              # Pure-Blood TCP + RFC 6455 WebSocket Chromium CDP client
│   ├── x_fetch.blood          # X.com GraphQL interceptor, DOM fallback, login & cookie seeding
│   ├── ai_fetch.blood         # Multi-source AI fetcher (HF Papers/Models, HN AI, arXiv, blogs)
│   ├── extra_fetch.blood      # RSS/Atom (`xml.Scanner`) + shell-command fetchers
│   ├── agent.blood            # Headless `agy -p` / `claude` / `codex` invocation
│   ├── email.blood            # `md.to_html` + RFC 5322 MIME + OpenSSL `curl` SMTP
│   ├── systemd.blood          # `ada-<id>.{service,timer}` sync + lossless TOML toggle
│   ├── runner.blood           # Flock -> fetch -> bsqlite -> agy -> archive -> deliver
│   ├── cli.blood              # `ada auto ...` subcommands
│   └── tests.blood            # Automations unit & integration tests
├── mail/                      # Multi-account inbox triage subsystem (`ada mail ...`)
│   ├── models.blood           # Account, message, rule, and triage types
│   ├── config.blood           # ~/.config/ada/mail.toml multi-account loader
│   ├── db.blood               # SQLite tables (`mail_messages`, `mail_rules`, `mail_actions`)
│   ├── imap.blood             # Pure-Blood IMAPS client over OpenSSL TLS + RFC 2047 decoder
│   ├── google_auth.blood      # Google OAuth2 authorization + automatic token refresh
│   ├── gmail_api.blood        # Pure-Blood Gmail REST API client (metadata, batchModify archive/undo)
│   ├── calendar.blood         # Google Calendar v3 client & morning meeting prep (`ada cal`)
│   ├── triage.blood           # Two-tier rules + `agy -p` JSON classifier & 5k backlog analyzer
│   ├── radar.blood            # Open-loop life-admin radar & recurring subscriptions audit
│   ├── cli.blood              # `ada mail ...` subcommands & 3-hour systemd timers
│   └── tests.blood            # Mail unit & integration tests
├── finance/                   # Read-only Monarch Money MCP subsystem (`ada finance ...`)
│   ├── monarch_auth.blood     # OAuth2 PKCE dynamic registration (`scope=mcp:read`) + auto-refresh
│   ├── monarch_mcp.blood      # Streamable HTTP MCP client + strict read-only tool allowlist
│   ├── cli.blood              # `ada finance <auth|status|tools|call|snapshot>`
│   └── tests.blood
├── strava/                    # Read-only Strava API v3 subsystem (`ada strava ...`)
│   ├── models.blood
│   ├── auth.blood             # Read-only OAuth2 + rotating refresh-token persistence
│   ├── api.blood              # Activities & athlete gear API v3 client + JSON parsers
│   ├── db.blood               # SQLite tables (`strava_activities`, `strava_gear`) + review feed
│   ├── cli.blood              # `ada strava <auth|status|sync|list|stats|gear|sync-timer>`
│   └── tests.blood
├── life/                      # Personal agency subsystem (`cap`, `goals`, `workout`, `learn`, `review`)
│   ├── models.blood
│   ├── db.blood               # SQLite tables (`captures`, `goals`, `workouts`, `learning_queue`)
│   ├── cli.blood              # Voice/CLI capture, goals, workouts, learning & weekly git mirror
│   └── tests.blood
├── serve/                     # Pure-Blood HTTP API + static PWA server (`ada serve`)
│   ├── api.blood              # Live JSON API (/api/overview, /api/digest, captures, goals, Strava, mail undo)
│   ├── http.blood             # Blood `http.App` layer + strict route/path-safety guards
│   ├── cli.blood              # `ada serve [--port 8910]` + `install-service`
│   └── tests.blood            # In-memory `http.call` integration tests
├── web/                       # Pure-Blood `blood-web` WASM mobile PWA (zero Node/npm/TS)
│   ├── workspace.blood
│   ├── build.sh               # Compiles `ada-app.wasm` (`wasm32-unknown-unknown --opt z`) + PWA bundle
│   ├── app/                   # `model.blood`, `reduce.blood`, `draw.blood`, `root.blood`, `app_tests.blood`
│   └── static/                # `index.html`, `manifest.json`, `sw.js`, `styles.css`, `icon.svg`
└── skills/ada/SKILL.md        # Agent skill for running/extending Ada on demand
```

## Runtime Layout (kept outside this repo)

- **Binary**: `~/.local/bin/ada`
- **Config**: `~/.config/ada/`
  - `config.toml` — shared SMTP, browser, and `agy` defaults
  - `.env` — secrets (`SMTP_PASSWORD`, etc., `chmod 600`, never committed)
  - `mail.toml` — multi-account mail triage config (`personal`, `work`, etc.)
  - `automations/jobs/*.toml` & `prompts/*.md` — scheduled automation jobs
- **State & archives**: `~/.local/share/ada/`
  - `ada.db` — SQLite DB (runs, deduplicated items, KV memory, mail rules & audit log)
  - `profiles/<name>/` — persistent Chromium login profiles
  - `digests/<job_id>/` — archived Markdown & HTML digests
  - `locks/` — per-job advisory file locks
- **Timers**: `~/.config/systemd/user/ada-*.{service,timer}`

## Build & Install

Requires [Blood](https://blood-lang.org/) (`v0.0.25`) and Clang 16+:

```bash
blood check
blood test
blood build -o target/ada
install -m 755 target/ada ~/.local/bin/ada
```

## Quick Start

### 1. Initialize & configure SMTP
```bash
ada init
cp ~/.config/ada/.env.example ~/.config/ada/.env && chmod 600 ~/.config/ada/.env
# Fill in ~/.config/ada/.env, then verify:
ada test-email
```

### 2. Twice-daily X.com AI Briefing (`ada auto`)
```bash
# Sign into X once on desktop (or seed cookies headlessly over SSH):
ada auto login x
# or over SSH:
ada auto set-cookies x

# Dry-run & inspect (iterate on prompts without reopening Chromium via --skip-fetch):
ada auto run x-ai-digest --dry-run --print --verbose

# Activate twice-daily systemd timers (8:00 AM & 7:00 PM, Persistent=true):
ada auto sync
ada auto status
```

### 3. Inbox Triage (`ada mail`)
```bash
ada mail init
ada mail scan personal -v                         # Scan INBOX headers into SQLite
ada mail analyze personal --top 150 -v            # Preview AI-proposed sender rules
ada mail analyze personal --top 150 --apply -v    # Save rules to ada.db
ada mail clean personal --dry-run                 # Preview backlog cleanup
ada mail clean personal -v                        # Silently archive noise to All Mail
ada mail sync                                     # Enable 3-hour systemd triage timer

# Audit & undo anytime:
ada mail log personal -n 30
ada mail undo personal <action_id>
```
