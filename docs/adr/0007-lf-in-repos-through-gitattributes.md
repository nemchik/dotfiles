# LF in repos through .gitattributes, not through each person's autocrlf

Repos I own that others work in pin line endings in `.gitattributes` with `* text=auto eol=lf`, plus `*.bat` and `*.cmd` as CRLF, which `cmd.exe` needs. `* text=auto` alone still lets a contributor with `core.autocrlf=true` (the Git for Windows default) check out CRLF, and then Biome and `.editorconfig` fight it. The shared Git config keeps `core.autocrlf = input` and the global attributes file pins nothing, so repos that want CRLF, and forks whose maintainers decide for themselves, are left alone.

## Considered Options

- **`core.autocrlf=true`**: the Windows default, and the cause of the old fights with LF-only formatters.
- **`eol=lf` in the global attributes file**: would force LF on repos that need CRLF, including forks.
- **`core.autocrlf=false` with no attributes**: stray CRLF from Windows tools gets committed in repos without attributes.

## Consequences

- A repo that already has CRLF files committed is renormalized (`git add --renormalize .`) in a commit of its own, so its history shows the change once.
