# Example: auto-generated `sessions/README.md`

When `/handoff save` first runs in a repo, it generates `<repo>/sessions/README.md` for new joiners. The command never overwrites an existing one. Here's what gets written:

---

# Sessions

This folder contains structured handoff files written by the `/handoff` Claude Code command. Each file captures what was worked on, what worked, what failed (and exactly why), and the precise next step, so any teammate or future-you can pick up cold without losing context.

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

Folder names are auto-derived from each dev's local `git config user.name` (spaces become hyphens). Zero setup. When you clone the repo and run `/handoff save`, your folder appears.

Filename pattern: `YYYY-MM-DD-<short-id>-session.tmp`. Short-id prevents same-day collisions.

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
| **What WORKED (with evidence)** | Confirmed wins, each with evidence (test passed, returned 200, etc.) |
| **What Did NOT Work (and why)** | The most important section. Every failed approach with exact reason, so the next session doesn't retry it. |
| **What Has NOT Been Tried Yet** | Promising directions queued up |
| **Current State of Files** | Per-file table: Complete / In Progress / Broken / Not Started |
| **Decisions Made** | Architectural choices with rationale |
| **Blockers & Open Questions** | Anything unresolved |
| **Exact Next Step** | One concrete action to start with on resume |
| **Environment & Setup Notes** | Only if non-standard |

## Commit or `.gitignore`?

This folder isn't auto-gitignored. The team picks:

- Commit if handoffs should be visible to all teammates. Useful for async work, code review context, onboarding.
- Ignore if handoffs are private per-dev working notes. Add `sessions/` to `.gitignore`.

## Setup

The `/handoff` command lives at `~/.claude/commands/handoff.md` (Claude Code global commands). Run `/handoff me`. If it reports your name, you're set up.

Agent identity is auto-detected per-machine from your local `git config user.name`. No registration, no first-run prompt. New joiners just work.
