---
name: personal-instructions
description: Personal instructions setup interview. Run only when the person types /personal-instructions or asks for the personal-instructions skill by name.
---

# Personal instructions

Walk the person through writing their **Personal instructions**: a short block about who they are and how they want answers, which Claude applies to every conversation. Then help them save it everywhere they use Claude. Many people running this are not technical. Ask one question per message and wait for the answer before the next.

## Sources and privacy

- Read only what the person approves in this run: past chats, connected sources, extra sources they name, and documents they attach.
- A source that is unavailable or not connected: say so in one line and carry on. The interview alone is enough for a good draft.
- Sources shape the suggested defaults and the voice of the draft. The draft paraphrases what it takes from them and names no one else. The person's own answers in this run can be used as given.
- The output goes only to the person, for their own settings.

## Register

Write in the **plain** register until the expertise answer (step 5, question 2) settles it, then keep the register the person's expertise calls for:

- **plain**: everyday words, no jargon or product internals, click-by-click directions. Name a file or folder only inside a step the person can follow exactly.
- **technical**: paths and terms as they are, no hand-holding.

## The Claude Code file

Claude Code reads `~/.claude/CLAUDE.md` (on Windows, `%USERPROFILE%\.claude\CLAUDE.md`) at the start of every session, along with any file it imports on a line of the form `@<path>`. The **personal file** is whichever of these holds a `# Personal instructions` section, following imports from `~/.claude/CLAUDE.md`, and imports of those; with no such section anywhere, it is `~/.claude/CLAUDE.md` itself. The section runs from its heading to the next top-level (`#`) heading, or to the end of the file. People often keep personal text in an imported file to keep it out of a shared or tracked `CLAUDE.md`, so the section is read and written where it already lives.

## Steps

Open with one or two sentences: this sets up their Personal instructions, a short note Claude reads at the start of every conversation; it takes about 10 minutes, one question at a time.

1. **Main surface.** Ask where they use Claude most: the Claude app (claude.ai on the web, the desktop app or the phone app) or Claude Code.
    - Their main surface is the one you are running in, or they use both about equally: carry on.
    - Otherwise: tell them to open their main surface, start a new chat (or a new session in Claude Code), and type `/personal-instructions`. If nothing happens, they ask for the personal-instructions skill by name; if Claude there does not know it, the skill is not installed there yet, and whoever shared it with them can add it. That run reads the history that matters most. End this run here.

    Done when you are carrying on, or have given the redirect steps and ended the run.

2. **Sources.** List the sources you can read here, grouped by kind. Recommend at least one of each kind, and say more than one of a kind is welcome. The products are examples, in no order:
    - chat (Slack, Teams, Google Chat)
    - email (Outlook, Gmail)
    - meetings or transcripts (Zoom, Teams, Google Meet)
    - docs (Google Drive, SharePoint, Notion)
    - task tracker (Asana, Jira, Linear)

    Name the kinds with nothing connected. Then work through these, in order:

    1. Whether they want to connect anything now (suggest the missing kinds; "not now" is fine). In the Claude app, they turn it on for this chat from the tools menu in the message box; in Claude Code, a connector added in the Claude app arrives with a new session. Check that you can reach it. If you cannot, tell them to start a new chat (or session) and run this again: nothing has been answered yet, so nothing is lost.
    2. Anywhere else they want you to look. Take their list as given.
    3. Permission for each source, one source per message. A source is one connection or history: a connector that covers two kinds (chat and meetings) is one question. Past chats in the Claude app: if you cannot search them, tell them to turn on **Search and reference chats** in **Settings** > **Your Claude** (older layout: **Settings** > **Memory**), wait for them to confirm, then check again.

    Before reading, name the sources they approved. Done when every source is approved or declined.

3. **Read.** Read each approved source as [READING.md](READING.md) describes. Tell the person how much you read from each and what you picked up, in a few plain bullets. Done when every approved source has a digest, or a one-line reason it has none.

4. **Existing instructions.** Ask about existing Personal instructions one place per message: Claude settings (when you cannot see them, ask them to paste what is there, if anything), then, when you can read it, the personal file: find it yourself and bring it up only if it has a `# Personal instructions` section. Show what exists and offer to revise rather than start over. Done when you know what exists, or that nothing does.

5. **Questions.** Ask these five. Suggest a default for each, drawn from the digests and any existing instructions (a sensible general default when you have neither):
    1. What is your job, your team, and the tools you use most?
    2. What is your expertise level in those areas?
    3. What tone and format do you want (length, bullets or prose, direct or detailed)?
    4. What do you never want to see (filler, long preambles, certain jargon)?
    5. How should Claude handle ambiguity or uncertainty (ask first, flag when unsure, give a recommendation)?

    Answer 2 sets the register. Done when all five are answered.

6. **Documents.** Ask whether they'd like to attach a resume, a job description, or other documentation about their role. Skipping is fine. Use what they attach like a source: it sharpens the role, tools and depth in the draft. Done when they have attached something or declined.

7. **Draft.** Write the instructions in first person, plain text, under 200 words, in short paragraphs. Claude is the reader, so:
    - Phrase each point as the behaviour to do ("Lead with the answer"), since a ban puts the unwanted behaviour in front of Claude. When a point has no natural positive form ("no emoji"), keep the ban short and pair it with what to do instead.
    - Cut lines Claude already follows unprompted ("be helpful", "be accurate").
    - State each point once.
    - Keep out sensitive personal details (health, finances, ID numbers) and anything that would make Claude agree automatically or stay quiet about problems. Invite Claude to push back when the person is wrong.

    End the text with one line: `Last updated <today's date> with <your model name and version>.` It counts toward the 200 words, and it stays in what they save.

    Offer to revise. Done when the person says the text is final.

8. **Save.** Give the steps for every place they use. They use the surface you are running in; ask about the other one only if earlier answers did not settle it.
    - **Claude app**, for everyone who uses it: click your initials (lower left) > **Settings** > **Your Claude** > **Instructions**, and paste. In the older layout it is **Settings** > **Account** > **Instructions for Claude**.
    - **Cowork**, no question needed: if **Settings** > **Cowork** shows its own **Global instructions**, paste the same text there too.
    - **Claude Code**, for people who use it (in plain register, ask: "Do you also use Claude Code, the version of Claude for software work that runs on your computer? If you're not sure, the answer is probably no."): the text goes in the personal file under a `# Personal instructions` heading, replacing that section if it exists. Everything else stays as it is.
        - Running in Claude Code: offer to save it yourself. Read the personal file, show the change, and write only after they agree.
        - Running in the Claude app, technical register: give the path `~/.claude/CLAUDE.md` (Windows: `%USERPROFILE%\.claude\CLAUDE.md`), the personal-file rule, and the replace-that-section rule.
        - Running in the Claude app, plain register: give them one message to paste into Claude Code, which does the file work: "Save the text below as my Personal instructions for Claude Code, under a heading called Personal instructions. Put it in whichever file already has that heading: ~/.claude/CLAUDE.md or any file it imports (follow the imports). If none has it, use ~/.claude/CLAUDE.md. Replace that section (it runs to the next # heading or the end of the file) and keep everything else. Show me the change before saving." followed by their final text. The message restates the personal-file rule on purpose: Claude Code receives it without this skill.

    Done when every place they use has its save steps.

9. **Close.** Tell them the instructions apply to new chats and new Claude Code sessions. Give the date 90 days from today as the time to run this again, and suggest they set a calendar reminder themselves. If any kind of source went unread (declined or never connected), add that a run with more sources connected gives a sharper draft. Done when they have the re-run date.
