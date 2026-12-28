---
name: ada
description: >-
  Run, manage, or extend Ada — a local personal AI assistant CLI (`~/.local/bin/ada`,
  written in Blood at `~/Projects/ada`). Activate on demand when the user asks to check or
  summarize X.com ("what's new on X", "AI news from X", "run my X digest"), check AI research
  and developments outside X ("what's new in AI", "AI research brief", "latest arXiv/HuggingFace
  papers"), clean up or triage email ("clean up my personal inbox", "triage my inbox", "check
  what Ada archived", "undo an archived email", "allow/block a sender"), inspect or run timed
  automations, check Ada timers or logs, or add new modules/jobs to Ada.
---

# Ada — Personal Assistant Runbook

Ada (`~/.local/bin/ada`) is a native Blood binary (`~/Projects/ada`) backed by SQLite
(`~/.local/share/ada/ada.db`), headless `agy -p`, and `systemd --user` timers.

## Key Paths

- **Source repo**: `~/Projects/ada/` (Blood `v0.0.25`; compiler at `~/.blood/bin/blood`)
- **Installed binary**: `~/.local/bin/ada`
- **Config**:
  - `~/.config/ada/config.toml` — shared SMTP, Chromium, and `agy` defaults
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
- **Manage sender/domain rules** (VIP `allow` rules always override noise and `.nl`/Dutch rules):
  ```bash
  ada mail rules personal                         # list saved rules
  ada mail rules personal allow <email|domain>    # always keep in INBOX
  ada mail rules personal block <email|domain>    # always archive silently
  ada mail rules personal remove <email|domain>   # remove rule (falls back to Tier 2)
  ```
- **Safety rules**:
  - Never delete emails — Ada only archives silently out of `INBOX` into `[Gmail]/All Mail`.
  - Keep the user's own email address allowed so Ada never archives her own briefings.
  - Never auto-archive OTP / 2FA verification code senders.

### 3. Timers, Status & Logs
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
   - Follow the Blood v0.0.25 skill at `~/.blood/toolchains/v0.0.25/share/skill/SKILL.md`.
   - Rebuild & install:
     ```bash
     cd ~/Projects/ada
     ~/.blood/bin/blood check
     ~/.blood/bin/blood test
     ~/.blood/bin/blood build -o target/ada
     install -m 755 target/ada ~/.local/bin/ada
     ```
3. **Keep this skill up to date**: whenever you add a new subcommand, account (e.g., `work`), or module to Ada, update `~/Projects/ada/skills/ada/SKILL.md` in the same change.
