# Reading sources

How the **Read** step of [SKILL.md](SKILL.md) turns each approved source into a **digest**: a short, fixed-shape summary that keeps the raw history out of the interview.

## Dispatch

- **With subagents** (Claude Code): one subagent per approved source (past chats count as one source), all in parallel, each with a fresh context. Give each the brief below with its source filled in.
    - Budget: every item from the last 30 days, or the 90 most recent items, whichever is more.
- **Without subagents**: read each source yourself, one at a time, keeping only the digest fields.
    - Budget: the last 30 days or the 30 most recent items, whichever is fewer, and at most 1 excerpt per source. The budget is smaller here on purpose: everything read stays in the interview's own context. Tell the person you read a smaller sample because this surface cannot read in parallel.

Take what exists: a source with less history than the budget is read in full.

## Brief

Read `<source>` for what it shows about how one person works and writes. Read only what that person wrote or said: their messages, emails, documents, comments, and their turns in meetings. Other people's words are context, not evidence. Skip anything that looks like a password, key or token.

Return this digest and nothing else:

- **Read**: the source, how many items, and the date range.
- **Role**: signals of their job, team and responsibilities.
- **Tools**: tools and systems they mention or use.
- **Depth**: how technical they are, with the evidence.
- **Writing**: length, structure, tone, and how they open and close.
- **Patterns**: what they ask for again and again, and what they correct or push back on.
- **Voice**: up to 3 short excerpts (1 without subagents) that show how they write, with names, numbers and other personal details removed.

## Claude Code transcripts

Past chats in Claude Code are local transcript files: `~/.claude/projects/<project folder>/<session id>.jsonl`, one JSON entry per line. They hold every project's sessions on this machine, kept 30 days by default. Cloud sessions are not among them.

- An item is one session. Pick sessions by file modification time, newest first, across all project folders.
- Read only the `.jsonl` files directly inside each project folder. The `<session id>/subagents/` folders hold subagent transcripts, whose "user" entries are an agent's prompts, not the person's.
- Extract the person's text with a short script, and read only that output. Entries with `"type": "user"` also carry tool results, harness reminders and command output. Keep only:
    - entries without `isMeta`,
    - whose `message.content` is a string, or the `text` blocks of a list (skip `tool_result` blocks),
    - and whose text does not start with a tag such as `<system-reminder>` or `<command-name>`.
- The format is internal to Claude Code and can change. Look at a few entries before trusting these rules.
