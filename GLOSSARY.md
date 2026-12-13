# Dotfiles

Personal configuration shared across machines, plus the setup that puts it in place.

## Language

**Shared Git config**:
The tracked Git settings, the same on every machine.
_Avoid_: global config, gitconfig

**Local Git config**:
The untracked Git settings for one machine, including anything tools write. It overrides the **Shared Git config**.
_Avoid_: global config, private config, machine config

**App-owned file**:
A tracked config file that its app rewrites on its own, so the app, not this repo, decides its formatting.
_Avoid_: generated file, managed file

**Personal Instructions**:
A person's short standing guidance to Claude about who they are and how they want answers, kept in the Claude app's Instructions setting (and Cowork's Global instructions, where separate) and in the personal section of the user-level `CLAUDE.md`.
_Avoid_: preferences, profile, user memory, custom instructions
