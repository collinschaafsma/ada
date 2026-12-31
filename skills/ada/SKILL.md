---
name: ada
description: >-
  Run, manage, or extend Ada — a local personal AI assistant CLI (`~/.local/bin/ada`,
  written in Blood at `~/Projects/ada`). Activate on demand when the user asks to check or
  summarize X.com ("what's new on X", "AI news from X"), check AI research outside X ("what's
  new in AI", "AI research brief"), clean up or triage email ("clean up my personal inbox",
  "check what Ada archived", "undo an archived email", "subscription audit", "open loops"),
  capture quick thoughts/errands/workouts ("capture ...", "brain dump", "jot this down",
  "remind me to ...", "log a ride/workout", "new goal for this week", "show my goals",
  "weekly review"), review personal finances/recurring bills/spending via Monarch Money
  ("check my finances", "recurring bills", "where did I overspend", "finance brief"), check
  or sync Strava rides/hikes/training stats ("sync strava", "my recent rides", "how many
  miles did I ride", "bike mileage"), add or study items in the learning queue ("add to
  learning queue", "deep dive"), or add new modules/jobs to Ada.
---

# Ada — Personal Assistant Runbook

Ada (`~/.local/bin/ada`) is a native Blood binary (`~/Projects/ada`) backed by SQLite
(`~/.local/share/ada/ada.db`), headless `agy -p`, and `systemd --user` timers.

## Key Paths

- **Source repo**: `~/Projects/ada/` (Blood `v0.0.28`; compiler at `~/.blood/bin/blood`)
- **Installed binary**: `~/.local/bin/ada`
- **Config**:
  - `~/.config/ada/config.toml` — shared SMTP, Chromium, and `agy` defaults
  - `~/.config/ada/context.md` — private personal context injected into Ada briefings & reviews
  - `~/.config/ada/.env` — secrets (`chmod 600`; **never print or echo secrets**)
  - `~/.config/ada/mail.toml` — mail accounts (`personal`, and future `work`), VIPs, Dutch/TLD rules
  - `~/.config/ada/automations/jobs/*.toml` & `prompts/*.md` — scheduled automation jobs
- **State & archives**:
  - `~/.local/share/ada/ada.db` — SQLite DB (`runs`, `items`, `kv`, `mail_messages`, `mail_rules`, `mail_actions`)
  - `~/.local/share/ada/profiles/x/` — persistent logged-in Chromium profile for X.com
  - `~/.local/share/ada/digests/<job_id>/` — archived Markdown & HTML briefings

---

## On-Demand Workflows

### 1. "What's new on X?" / On-demand X.com AI briefing
- **Fresh on-demand briefing (no email sent, doesn't consume scheduled digest state):**
  ```bash
  ada auto run x-ai-digest --dry-run --print -v
  ```
- **Or check the most recent archived briefing** first if the user just wants what Ada already sent:
  ```bash
  ls -t ~/.local/share/ada/digests/x-ai-digest/*.md | head -n 5
  ```
- **Send a real briefing to inbox** (marks fetched tweets digested in `ada.db`):
  ```bash
  ada auto run x-ai-digest -v
  ```
- **Iterate on prompt without re-opening Chromium** (uses cached tweets in `ada.db`):
  ```bash
  ada auto run x-ai-digest --skip-fetch --dry-run --print
  ```
- **If X session expired** (`SessionExpired`): do NOT try to bypass login/CAPTCHA walls. Tell the user to refresh cookies over SSH (`ada auto set-cookies x`) or sign in at the desktop (`ada auto login x`).

### 1b. "What's new in AI / research?" (Outside X.com: HF Papers, Trending Models, Lab/Practitioner Blogs, HN, Filtered arXiv)
- **Fresh on-demand research brief (no email sent, doesn't consume scheduled digest state):**
  ```bash
  ada auto run ai-research-digest --dry-run --print -v
  ```
- **Or check the most recent archived morning brief:**
  ```bash
  ls -t ~/.local/share/ada/digests/ai-research-digest/*.md | head -n 5
  ```
- **Send a real morning brief now** (marks fetched papers/posts digested in `ada.db`):
  ```bash
  ada auto run ai-research-digest -v
  ```

### 2. "Clean up / triage my personal inbox"
- **Routine triage (scans new mail → Tier 1 deterministic rules → Tier 2 `agy -p` for unknown → silent archive to All Mail):**
  ```bash
  ada mail triage personal -v
  ```
  Use `--dry-run` first if the user wants a preview before archiving, or `-n <N>` to cap the batch size.
- **Bulk backlog cleanup** (e.g., if lots of new repeat senders accumulated):
  ```bash
  ada mail scan personal -v
  ada mail analyze personal --top 100 -v          # dry-run first; add --apply to save rules
  ada mail clean personal --dry-run               # preview deterministic cleanup
  ada mail clean personal -v                      # execute silent archive
  ```
- **Audit & Undo** (every archive is reversible from `[Gmail]/All Mail` via `X-GM-MSGID`):
  ```bash
  ada mail log personal -n 30
  ada mail undo personal <action_id>
  ```
- **Manage sender/domain rules** (exact-email rules override domain-wide rules; VIP `allow` rules override noise and `.nl`/Dutch rules):
  ```bash
  ada mail rules personal                               # list saved rules
  ada mail rules personal allow <email|domain>          # always keep in INBOX
  ada mail rules personal block <email|domain>          # always archive silently
  ada mail rules work receipt <email|domain>            # archive + apply Receipts label (when receipts_label is set)
  ada mail rules work label <category> <email|domain>   # archive + apply custom Gmail label from [accounts.<id>.category_labels]
  ada mail rules personal remove <email|domain>         # remove rule (falls back to Tier 2)
  ```
- **Safety rules**:
  - Never delete emails — Ada only archives silently out of `INBOX` into `[Gmail]/All Mail`.
  - Keep the user's own email address allowed so Ada never archives her own briefings.
  - Never auto-archive OTP / 2FA verification code senders.

- **Open-Loop Radar & Subscriptions Audit**:
  ```bash
  ada mail radar personal                               # inspect open loops & errands context
  ada auto run life-admin-radar --dry-run --print -v    # AI open-loop & upcoming deadlines brief
  ada mail audit personal                               # fast billing/subscription sender list
  ada mail audit personal --ai                          # AI-grouped recurring charges & renewals audit
  ```

- **Work Google Workspace (OAuth2 Gmail API + Google Calendar)**:
  ```bash
  ada mail auth work                                     # one-time OAuth2 login (SSH-friendly)
  ada mail scan work -v && ada mail triage work --dry-run -v
  ada cal today work                                     # today's meetings + video links
  ada cal prep work                                      # meeting prep + attendee email context
  ada auto run work-morning-brief --dry-run --print -v   # full weekday morning prep brief
  ```

### 3. Capture, Brain Dumps, Goals, Workouts, Learning & Weekly Agency Mirror

When the user gives a **brain dump** ("here's a brain dump...", "jot this down...", "new goal for this week..."):
- **Split multi-item brain dumps cleanly** into individual entries using the right Ada command instead of dumping one giant blob:
  - Goals ("new goal for this week: ...") → `ada goals add "<title>" --area company|health|learning|personal --target "<timeframe>"`
  - Workouts / rides ("went on a 45 min ride...") → `ada workout <cycling|dirtbike|gym|run|other> <minutes> "<notes>"`
  - Papers / articles / topics to study → `ada learn add "<title or url>" --topic <tag>`
  - Errands, ideas, BFS tasks, misc notes → one `ada cap "<item>" --kind <errand|bfs|health|learn|idea|note>` per distinct item
- Confirm back in a short bullet list with the saved `#id`s so the user sees everything was filed cleanly.

```bash
# Voice/CLI capture (auto-tags errand, bfs, health, learn, idea, note)
ada cap "order brake pads for dirt bike"
ada cap list
ada cap done <id>

# Goals & Workouts
ada goals
ada goals add "Ship v1 milestone" --area company --target "Q2"
ada workout cycling 60 "Zone 2 gravel"
ada workout list

# Active Learning Queue & 5-Min Deep Dive
ada learn add "https://arxiv.org/abs/..." --topic agents
ada learn list
ada auto run learning-deep-dive --dry-run --print -v

# Weekly Agency Mirror (goals + git commits across ~/Work & ~/Projects + workouts + errands)
ada review --days 7
ada auto run weekly-agency-review --dry-run --print -v
```

### 4. Personal Finance (Monarch Money Read-Only MCP)
Strictly read-only (`mcp:read` OAuth2 PKCE + local `Get*`/`List*` tool allowlist; tokens stored `chmod 600` in `~/.local/share/ada/tokens/monarch.json`):
```bash
ada finance auth                                         # one-time SSH-friendly OAuth2 PKCE login
ada finance status                                       # verify scope=mcp:read & token refresh
ada finance tools                                        # list Monarch MCP tools (write tools blocked)
ada finance snapshot --days 60 -v                        # accounts, recurring bills, cash flow, budget, recent txns
ada finance call GetRecurring '{"intent":"bills_and_subscriptions"}'
ada finance call GetSpendingByCategory '{"intent":"spending_analysis","start_date":"2026-12-01","end_date":"2026-12-31"}'
ada auto run personal-finance-brief --dry-run --print -v # preview weekly finance & recurring bills brief
```

### 5. Strava Cycling, Hikes & Gear (Read-Only API v3)
Strictly read-only (`read,activity:read_all,profile:read_all`; credentials in `~/.config/ada/.env`, rotating tokens `chmod 600` in `~/.local/share/ada/tokens/strava.json`):
```bash
ada strava auth                        # one-time SSH-friendly OAuth2 login
ada strava status                      # athlete info, token expiry, synced counts
ada strava sync --days 180 -v          # sync activities & bikes/gear into ada.db
ada strava list --days 30              # recent rides/hikes with miles, ft, W, bpm
ada strava stats --days 30             # volume, elevation, sport breakdown & bike mileage
ada strava gear                        # bikes/shoes & lifetime mileage
ada strava sync-timer                  # install/enable 6-hour systemd --user sync timer
```
Synced Strava activities automatically appear in `ada review` and the Sunday Weekly Agency Mirror.

### 6. Pure-Blood Mobile PWA (`ada serve` + `web/`)
```bash
sh ~/Projects/ada/web/build.sh                  # build wasm32 PWA -> ~/.local/share/ada/web/
ada serve --port 8910                           # run loopback HTTP + JSON API server
ada serve install-service --port 8910           # enable persistent systemd --user `ada-web.service`
tailscale serve --bg http://127.0.0.1:8910      # expose privately over HTTPS on Tailnet
```

### 7. Timers, Status & Logs
```bash
ada auto list
ada auto status
ada auto logs -n 10
ada mail accounts
systemctl --user list-timers --all 'ada-*' --no-pager
```
Sync timers after editing schedules or job/mail configs:
```bash
ada auto sync
ada mail sync
```

---

## Developing & Extending Ada

When adding a new automation job or Ada subsystem:
1. **New timed automation**: add `~/.config/ada/automations/jobs/<id>.toml` (fetch types: `x_browser`, `ai_research`, `rss`, `command`, `none`; deliver types: `email`, `notify`, `file`, `command`) and run `ada auto sync`.
2. **New Blood code** in `~/Projects/ada/`:
   - Follow the Blood v0.0.28 skill at `~/.blood/toolchains/v0.0.28/share/skill/SKILL.md`.
   - Rebuild & install:
     ```bash
     cd ~/Projects/ada
     ~/.blood/bin/blood check
     ~/.blood/bin/blood test
     ~/.blood/bin/blood build -o target/ada
     install -m 755 target/ada ~/.local/bin/ada
     ```
3. **Keep this skill up to date**: whenever you add a new subcommand, account (e.g., `work`), or module to Ada, update `~/Projects/ada/skills/ada/SKILL.md` in the same change.
