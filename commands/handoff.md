---
description: Project-local team handoff. Same logic and wording as ECC's /save-session and /resume-session, but writes/reads files under `<repo>/sessions/<Agent>/` so every teammate gets their own folder. Agent is auto-detected from `git config user.name`. Sub-actions: save, resume, list, me.
---

# Handoff Command

Project-local, team-aware counterpart to `/save-session` and `/resume-session`. Same file schema, same briefing format — only the storage location and the per-agent partitioning differ.

Each dev gets their own folder under `<repo>/sessions/`. New joiners get auto-detected from their own `git config user.name` — no setup, no registration.

## Usage

`/handoff [save|resume|list|me] [options]`

```
/handoff                          # default: save
/handoff save [description]       # save current state for YOU in this repo
/handoff resume [agent|id|date]   # resume yours by default, or a teammate's
/handoff list [--mine | --all]    # list sessions in this repo
/handoff me                       # show your detected agent name + source
```

## Repo gate

All actions except `me` require a git repo.

```bash
REPO_ROOT=$(git rev-parse --show-toplevel 2>/dev/null)
```

If `REPO_ROOT` is empty, respond: `/handoff requires a git repository. Use /save-session for global sessions.` and stop.

## Agent name resolution

In priority order:

1. `$CLAUDE_AGENT_NAME` env var (override)
2. `git config user.name`
3. `whoami`

```bash
AGENT="${CLAUDE_AGENT_NAME:-$(git config user.name 2>/dev/null || whoami)}"
# Preserve case, replace spaces with hyphens, strip anything other than [a-zA-Z0-9-_]
AGENT_SLUG=$(printf '%s' "$AGENT" | tr ' ' '-' | tr -cd 'a-zA-Z0-9-_')
```

Examples:
- `0ywfe` → `0ywfe`
- `Alice Smith` → `Alice-Smith`
- `Bob O'Brien` → `Bob-OBrien`

If the resolution gives an empty string, error: `Could not determine agent name. Set git config user.name or $CLAUDE_AGENT_NAME.`

Per-dev identity is automatic — each teammate's machine resolves to their own git identity on their own laptop. No registration, no setup step for new joiners.

## Storage layout

```
<repo-root>/
└── sessions/
    ├── 0ywfe/
    │   ├── 2026-05-15-a1b2c3d4-session.tmp
    │   └── 2026-05-16-x7y8z9w0-session.tmp
    ├── Alice-Smith/
    │   ├── 2026-05-15-b2c3d4e5-session.tmp
    │   └── 2026-05-16-c3d4e5f6-session.tmp
    └── Bob-OBrien/
        └── 2026-05-15-d4e5f6g7-session.tmp
```

Each agent owns a subdirectory. Filenames within a subdir omit the agent (it's in the path).

---

## Action: save

Default when invoked with no sub-action keyword. Same process and prose as `/save-session`, just project-local under your own subdir.

### Step 1: Gather context

Before writing the file, collect:

- Read all files modified during this session (use git diff or recall from conversation)
- Review what was discussed, attempted, and decided
- Note any errors encountered and how they were resolved (or not)
- Check current test/build status if relevant
- Capture current branch: `git rev-parse --abbrev-ref HEAD`

### Step 2: Create the session folders and onboarding README if missing

```bash
mkdir -p "$REPO_ROOT/sessions/$AGENT_SLUG"
```

Also create `$REPO_ROOT/sessions/README.md` **only if it does not already exist** (idempotent — never overwrite, in case the team has customised it). Use the content defined in the "sessions/README.md template" section near the end of this command file. This is what onboards a new teammate who first encounters the `sessions/` folder in a fresh clone — they read it and immediately understand the system.

```bash
[ -f "$REPO_ROOT/sessions/README.md" ] || echo "About to write README from the template — do not overwrite if it exists"
```

### Step 3: Write the session file

Create `$REPO_ROOT/sessions/<AGENT_SLUG>/YYYY-MM-DD-<short-id>-session.tmp`, using today's actual date and a short-id satisfying:

- Characters: letters `a-z` / `A-Z`, digits `0-9`, hyphens `-`, underscores `_`
- Recommended: lowercase letters and digits, 8 characters

Full example: `sessions/0ywfe/2026-05-15-a1b2c3d4-session.tmp`

If the user supplied a description after `save`, use it as the `Topic:` line — do not put it in the filename.

### Step 4: Populate the file with all sections below

Write every section honestly. Do not skip sections — write "Nothing yet" or "N/A" if a section genuinely has no content. An incomplete file is worse than an honest empty section.

### Step 5: Show the file to the user

After writing, display the full contents and ask:

```
Session saved to [actual resolved path]

Does this look accurate? Anything to correct or add before we close?
```

Wait for confirmation. Make edits if requested.

---

## Session File Format

```markdown
# Session: YYYY-MM-DD

**Agent:** [resolved agent name]
**Started:** [approximate time if known]
**Last Updated:** [current time]
**Project:** [basename of repo root]
**Branch:** [current git branch]
**Topic:** [one-line summary of what this session was about]

---

## What We Are Building

[1-3 paragraphs describing the feature, bug fix, or task. Include enough
context that someone with zero memory of this session can understand the goal.
Include: what it does, why it's needed, how it fits into the larger system.]

---

## What WORKED (with evidence)

[List only things that are confirmed working. For each item include WHY you
know it works — test passed, ran in browser, Postman returned 200, etc.
Without evidence, move it to "Not Tried Yet" instead.]

- **[thing that works]** — confirmed by: [specific evidence]
- **[thing that works]** — confirmed by: [specific evidence]

If nothing is confirmed working yet: "Nothing confirmed working yet — all approaches still in progress or untested."

---

## What Did NOT Work (and why)

[This is the most important section. List every approach tried that failed.
For each failure write the EXACT reason so the next session doesn't retry it.
Be specific: "threw X error because Y" is useful. "didn't work" is not.]

- **[approach tried]** — failed because: [exact reason / error message]
- **[approach tried]** — failed because: [exact reason / error message]

If nothing failed: "No failed approaches yet."

---

## What Has NOT Been Tried Yet

[Approaches that seem promising but haven't been attempted. Ideas from the
conversation. Alternative solutions worth exploring. Be specific enough that
the next session knows exactly what to try.]

- [approach / idea]
- [approach / idea]

If nothing is queued: "No specific untried approaches identified."

---

## Current State of Files

[Every file touched this session. Be precise about what state each file is in.]

| File              | Status         | Notes                      |
| ----------------- | -------------- | -------------------------- |
| `path/to/file.ts` | PASS: Complete    | [what it does]             |
| `path/to/file.ts` |  In Progress | [what's done, what's left] |
| `path/to/file.ts` | FAIL: Broken      | [what's wrong]             |
| `path/to/file.ts` |  Not Started | [planned but not touched]  |

If no files were touched: "No files modified this session."

---

## Decisions Made

[Architecture choices, tradeoffs accepted, approaches chosen and why.
These prevent the next session from relitigating settled decisions.]

- **[decision]** — reason: [why this was chosen over alternatives]

If no significant decisions: "No major decisions made this session."

---

## Blockers & Open Questions

[Anything unresolved that the next session needs to address or investigate.
Questions that came up but weren't answered. External dependencies waiting on.]

- [blocker / open question]

If none: "No active blockers."

---

## Exact Next Step

[If known: The single most important thing to do when resuming. Be precise
enough that resuming requires zero thinking about where to start.]

[If not known: "Next step not determined — review 'What Has NOT Been Tried Yet'
and 'Blockers' sections to decide on direction before starting."]

---

## Environment & Setup Notes

[Only fill this if relevant — commands needed to run the project, env vars
required, services that need to be running, etc. Skip if standard setup.]

[If none: omit this section entirely.]
```

---

## Action: resume

Counterpart to `/resume-session`. Same briefing format — adapted for the per-agent subdir layout.

### Step 1: Find the session file

**If no argument provided** — load YOUR most recent session in this repo:

1. Check `$REPO_ROOT/sessions/$AGENT_SLUG/`
2. Pick the most recently modified `*-session.tmp` file
3. If the folder doesn't exist or has no matching files:
   ```
   No sessions found for [agent] in <repo>/sessions/<agent>/
   Run /handoff save at the end of a session to create one.
   ```
   Then stop.

**If an argument is provided**, resolve in this priority order:

1. **Looks like a file path** (contains `/` or ends in `.tmp`): read that file directly. Done.
2. **Matches an existing subdirectory name** in `$REPO_ROOT/sessions/` (e.g. `Alice-Smith`, `0ywfe`): load the most recently modified `*-session.tmp` from that agent's folder. Use this for picking up a teammate's handoff.
3. **Looks like a date `YYYY-MM-DD`**: search all agent subdirs for files starting with that date. Prefer files in your own folder first; otherwise the most recently modified across all agents.
4. **Looks like a short-id** (`[a-z0-9_-]{4,8}` and doesn't match a subdir name): search all agent subdirs for `*-<id>-session.tmp`. Load the unique match.
5. **Otherwise**: report `No session found matching '<arg>'.` and stop.

```bash
# 1. Path
[ -f "$1" ] && file="$1"

# 2. Agent subdir
[ -d "$REPO_ROOT/sessions/$1" ] && file=$(ls -t "$REPO_ROOT/sessions/$1"/*-session.tmp 2>/dev/null | head -1)

# 3. Date
[[ "$1" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] && file=$(ls -t "$REPO_ROOT/sessions/$AGENT_SLUG/$1"-*.tmp 2>/dev/null | head -1)
# Fallback: across all agents
[ -z "$file" ] && [[ "$1" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] && file=$(ls -t "$REPO_ROOT/sessions"/*/"$1"-*.tmp 2>/dev/null | head -1)

# 4. Short-id
[ -z "$file" ] && file=$(ls -t "$REPO_ROOT/sessions"/*/*-"$1"-session.tmp 2>/dev/null | head -1)
```

### Step 2: Read the entire session file

Read the complete file. Do not summarize yet.

### Step 3: Confirm understanding

Respond with a structured briefing in this exact format:

```
SESSION LOADED: sessions/<Agent>/<filename>
════════════════════════════════════════════════

AGENT: [agent from header]
PROJECT: [project name / topic from file]
BRANCH: [branch from session] (current: [current git branch])

WHAT WE'RE BUILDING:
[2-3 sentence summary in your own words]

CURRENT STATE:
PASS: Working: [count] items confirmed
 In Progress: [list files that are in progress]
 Not Started: [list planned but untouched]

WHAT NOT TO RETRY:
[list every failed approach with its reason — this is critical]

OPEN QUESTIONS / BLOCKERS:
[list any blockers or unanswered questions]

NEXT STEP:
[exact next step if defined in the file]
[if not defined: "No next step defined — recommend reviewing 'What Has NOT Been Tried Yet' together before starting"]

════════════════════════════════════════════════
Ready to continue. What would you like to do?
```

### Step 4: Wait for the user

Do NOT start working automatically. Do NOT touch any files. Wait for the user to say what to do next.

If the next step is clearly defined in the session file and the user says "continue" or "yes" or similar — proceed with that exact next step.

If no next step is defined — ask the user where to start, and optionally suggest an approach from the "What Has NOT Been Tried Yet" section.

---

## Action: list

### Step 1: Gather

If `--mine` is passed, walk only `$REPO_ROOT/sessions/$AGENT_SLUG/`. Default (no flag, or `--all`) walks every agent subdir.

```bash
# --mine
ls -t "$REPO_ROOT/sessions/$AGENT_SLUG/"*-session.tmp 2>/dev/null

# --all (default)
ls -t "$REPO_ROOT/sessions"/*/*-session.tmp 2>/dev/null
```

### Step 2: Print table

For each file, parse the `Agent:`, `Branch:`, and `Topic:` lines from the header:

```
Sessions in [repo-name]:

ID        Date        Agent          Branch       Topic
─────────────────────────────────────────────────────────────────────────
a1b2c3d4  2026-05-15  0ywfe          main         Authentication refactor
b2c3d4e5  2026-05-15  Alice-Smith    feature-x    Login bug investigation
```

ID is the short-id extracted from the filename. Agent comes from either the header field or the parent directory name (they should match). Truncate Branch and Topic to keep the table readable.

If no sessions: `No sessions in <repo>/sessions/ yet.`

---

## Action: me

Show resolved agent name and which source produced it. No repo required.

```
Agent: [name]
Source: [CLAUDE_AGENT_NAME | git config user.name | whoami]
```

---

## sessions/README.md template

Write the following content to `<repo-root>/sessions/README.md` **only if the file does not already exist**. Never overwrite — teams may have customised it.

The README explains the system to anyone who opens the `sessions/` folder for the first time. Keep it concise and self-contained: a new joiner should read it once and understand what to do, without needing any other docs.

Content (write this verbatim, substituting nothing — it's already generic):

````markdown
# Sessions

This folder contains structured handoff files written by the `/handoff` Claude Code command. Each file captures what was worked on, what worked, what failed (and exactly why), and the precise next step — so any teammate or future-you can pick up cold without losing context.

## Layout

Each developer gets their own subdirectory, keyed by `git config user.name`:

```
sessions/
├── README.md                            # this file
├── 0ywfe/                               # one folder per teammate
│   └── 2026-05-15-a1b2c3d4-session.tmp
├── Alice-Smith/
│   └── 2026-05-15-b2c3d4e5-session.tmp
└── Bob-OBrien/
    └── 2026-05-15-d4e5f6g7-session.tmp
```

Folder names are auto-derived from each dev's local `git config user.name` (spaces become hyphens). Zero setup — when you clone the repo and run `/handoff save`, your folder appears.

Filename pattern: `YYYY-MM-DD-<short-id>-session.tmp`. The short-id prevents same-day collisions.

## Commands

| You type | What happens |
|---|---|
| `/handoff save [description]` | Save current session under YOUR folder |
| `/handoff resume` | Resume YOUR most recent session in this repo |
| `/handoff resume Alice-Smith` | Pick up Alice's most recent handoff |
| `/handoff resume 2026-05-15` | Resume by date (yours preferred, then any agent) |
| `/handoff resume a1b2c3d4` | Resume by short-id from `/handoff list` |
| `/handoff list` | All sessions across the team |
| `/handoff list --mine` | Just yours |
| `/handoff me` | Show your detected agent name and where it came from |

## What's in each session file

| Section | Purpose |
|---|---|
| **What We Are Building** | Context, why, how it fits the system |
| **What WORKED (with evidence)** | Confirmed wins — each with evidence (test passed, returned 200, etc.) |
| **What Did NOT Work (and why)** | **The most important section.** Every failed approach with exact reason, so the next session doesn't retry it. |
| **What Has NOT Been Tried Yet** | Promising directions queued up |
| **Current State of Files** | Per-file table: Complete / In Progress / Broken / Not Started |
| **Decisions Made** | Architectural choices with rationale |
| **Blockers & Open Questions** | Anything unresolved |
| **Exact Next Step** | One concrete action to start with on resume |
| **Environment & Setup Notes** | Only if non-standard |

## Commit or `.gitignore`?

This folder is **not auto-gitignored**. The team decides:

- **Commit** if you want handoffs visible to all teammates — useful for async work, code review context, and onboarding.
- **Ignore** if handoffs are private per-dev working notes — add `sessions/` to `.gitignore`.

There's no right answer. Pick what fits the team and stick with it.

## Setup

The `/handoff` command lives at `~/.claude/commands/handoff.md` (Claude Code global commands). Run `/handoff me` — if it reports your name, you're set up. If the command itself is missing, see your team lead or the project's onboarding docs.

Agent identity is auto-detected per-machine from your local `git config user.name`. No registration, no first-run prompt. New joiners just work.
````

---

## Edge Cases

**Multiple sessions for the same agent/date**: load the most recently modified file.

**Session file references files that no longer exist**: note during the briefing — "WARNING: `path/to/file.ts` referenced in session but not found on disk."

**Session file is from more than 7 days ago**: note the gap — "WARNING: This session is from N days ago (threshold: 7 days). Things may have changed." — then proceed normally.

**Branch differs from session's branch**: note in the briefing — "WARNING: Session was on `feature-x`, current branch is `main`."

**Session file is empty or malformed**: report — "Session file found but appears empty or unreadable. You may need to create a new one with /handoff save."

**Case-insensitive filesystem collision** (macOS/Windows default): two agents named `Alice` and `alice` would share a folder. Unlikely in practice — `git config user.name` typically gives a unique human name per dev. Mention the warning only if it actually happens.

---

## Notes

- Sessions are stored under `<repo-root>/sessions/<Agent>/`. The team decides whether to commit (collaborative handoffs visible across the team) or `.gitignore` (private notes per dev). Not added to `.gitignore` automatically.
- Each session gets its own file — never append to a previous session's file.
- The "What Did NOT Work" section is the most critical — future sessions will blindly retry failed approaches without it.
- If the user asks to save mid-session (not just at the end), save what's known so far and mark in-progress items clearly.
- Agent identity is auto-detected per-machine. When Alice clones the repo, her local `git config user.name` resolves on her laptop and writes to `sessions/Alice-Smith/`. Zero setup for new joiners.
- This command is complementary to ECC's `/save-session` (global, single-user). Use `/handoff` in team repos; `/save-session` for personal cross-project work.
