#!/usr/bin/env bash
# Reports each repo I own under ~/git that drifts from the AI tooling standard (docs/repo-standard.md).
# Usage: scripts/scan-repos.sh [owner...]
# A repo counts as mine when its origin's owner is one of the given owners (default: nemchik) and it has no
# `upstream` remote, which marks a fork. Reads only the checkouts: no network, no Claude session.
# SCAN_ROOT overrides ~/git. Exits 1 when any repo drifts. Needs git and jq.
set -uo pipefail

root="${SCAN_ROOT:-$HOME/git}"
owners=("$@")
[ ${#owners[@]} -eq 0 ] && owners=(nemchik)

# Ignore lines that belong to an AI tool: agent folders, instruction files, skills files.
ai_ignore_pattern='(^|/)\.(claude|agents|cursor|windsurf|codex|gemini|aider|continue|kiro|roo|cline|clinerules|opencode|goose|junie|trae)([^a-z]|$)|(^|/)(CLAUDE|AGENTS)(\.local)?\.md$|(^|/)agent/skills|skills-lock\.json'

# Prints one finding per step of a GitHub workflow: "update-without-agent <line>" for a step that runs the skills
# update without AI_AGENT, "agent-outside <line>" for AI_AGENT set anywhere but a skills update step.
workflow_findings() {
    awk '
        BEGIN { run_ind = -1 }
        function indent(s) { match(s, /^ */); return RLENGTH }
        function close_step() {
            if (start && update && !agent) print "update-without-agent", start
            if (start && !update) for (i = 1; i <= n_agent; i++) print "agent-outside", agent_line[i]
            start = 0; update = 0; agent = 0; n_agent = 0; run_ind = -1
        }
        { sub(/\r$/, "") }
        /^[[:space:]]*(#|$)/ { next }
        {
            ind = indent($0)
            if (in_steps && (ind < dash || (ind == dash && $0 !~ /^ *- /))) { close_step(); in_steps = 0 }
            if (in_steps && ind == dash && $0 ~ /^ *- /) { close_step(); start = NR }
            if ($0 ~ /^ *steps:[[:space:]]*$/) { close_step(); in_steps = 1; dash = -1; steps_ind = ind; next }
            if (in_steps && dash < 0 && $0 ~ /^ *- /) { dash = ind; start = NR }
            code = $0; sub(/[[:space:]]#.*$/, "", code)
            sets = code ~ /AI_AGENT[[:space:]]*(:|=)/
            # Only the step'"'"'s run: script counts as running the update, not text such as a pull request body.
            if (run_ind >= 0 && ind <= run_ind && code !~ /^ *- *run:/) run_ind = -1
            if (code ~ /^ *(- *)?run:/) { match(code, /run:/); run_ind = RSTART - 1 }
            if (start) {
                if (run_ind >= 0 && code ~ /skills:update|skills update/) update = 1
                if (sets) { agent = 1; agent_line[++n_agent] = NR }
            } else if (sets) print "agent-outside", NR
        }
        END { close_step() }
    ' "$1"
}

# Prints "include <agent>" and "default <agent>" for each agent skills.config.yaml lists, in block or flow style.
skills_config_agents() {
    awk '
        { sub(/\r$/, ""); sub(/[[:space:]]+#.*$/, "") }
        /^[[:space:]]*(#|$)/ { next }
        /^agents:/ { in_agents = 1; key = ""; next }
        /^[^[:space:]]/ { in_agents = 0; key = ""; next }
        !in_agents { next }
        /^[[:space:]]+(include|default):/ {
            key = ($0 ~ /include:/) ? "include" : "default"
            if ($0 ~ /\[/) {
                s = $0; sub(/^[^[]*\[/, "", s); sub(/\].*$/, "", s)
                n = split(s, items, ",")
                for (i = 1; i <= n; i++) { v = items[i]; gsub(/["'\'' ]/, "", v); if (v != "") print key, v }
                key = ""
            }
            next
        }
        key != "" && /^[[:space:]]+-/ { v = $0; sub(/^[[:space:]]+-[[:space:]]*/, "", v); gsub(/["'\'' ]/, "", v); print key, v; next }
        { key = "" }
    ' "$1"
}

check_repo() {
    local repo=$1 f line list want have key name cmd n kind ext
    findings=()
    list=$(git -C "$repo" ls-files --cached --others --exclude-standard | sort -u)
    local carries_skills=false
    [[ $'\n'$list == *$'\n'.agents/skills/* ]] && carries_skills=true

    # skills.config.yaml names universal and claude-code, and nothing else, in include and default.
    if [ -f "$repo/skills.config.yaml" ]; then
        for key in include default; do
            have=$(skills_config_agents "$repo/skills.config.yaml" | awk -v k="$key" '$1 == k { print $2 }' | sort | tr '\n' ' ')
            [ "$have" = "claude-code universal " ] ||
                findings+=("skills.config.yaml: agents.$key is [${have% }], not universal and claude-code")
        done
    elif $carries_skills; then
        findings+=("carries .agents/skills/ but has no skills.config.yaml")
    fi

    # AI ignore lines in the root .gitignore: .claude/worktrees/ always, .claude/skills/ when the repo carries skills.
    want=(.claude/worktrees/)
    $carries_skills && want+=(.claude/skills/)
    have=$(sed -e 's/\r$//' -e 's/[[:space:]]*$//' -e 's#^/##' "$repo/.gitignore" 2>/dev/null | grep -Ev '^(#|$)' | grep -E "$ai_ignore_pattern")
    for line in "${want[@]}"; do
        grep -qxF "$line" <<<"$have" || findings+=(".gitignore: missing $line")
    done
    while IFS= read -r line; do
        [ -z "$line" ] && continue
        grep -qxF "$line" < <(printf '%s\n' "${want[@]}") || findings+=(".gitignore: extra AI line $line")
    done <<<"$have"

    # Deny lists of plugin skills.
    if [ -f "$repo/.claude/settings.json" ]; then
        local denied
        denied=$(jq -r '[.permissions.deny[]? | select(test("^Skill\\([^)]*:"))] | length' "$repo/.claude/settings.json" 2>/dev/null)
        [ "${denied:-0}" -gt 0 ] && findings+=(".claude/settings.json: denies $denied plugin skills")
    fi

    # CLAUDE.md in the repo or in a folder above it. These dotfiles' own config/.claude/CLAUDE.md is the user-level
    # file linked into ~/.claude, not a repo's instructions.
    while IFS= read -r f; do findings+=("$f: CLAUDE.md, use AGENTS.md"); done < <(grep -E '(^|/)CLAUDE\.md$' <<<"$list" | grep -vx 'config/\.claude/CLAUDE\.md')
    local dir=$repo
    while [[ $dir == */* ]]; do
        dir=${dir%/*}
        [ -f "${dir:-/}/CLAUDE.md" ] && findings+=("${dir:-/}/CLAUDE.md: CLAUDE.md above the repo")
    done

    # Link scripts and skills wrappers.
    while IFS= read -r f; do findings+=("$f: link script"); done < <(grep -Ev '^\.(agents|claude)/skills/' <<<"$list" | grep -iE '(^|/)[^/]*link[^/]*skills[^/]*$')
    while IFS= read -r f; do findings+=("$f: skills wrapper"); done < <(grep -Ev '^\.(agents|claude)/skills/' <<<"$list" | grep -E '(^|/)skills(\.(c?m?js|m?ts|sh|ps1))?$')
    if [ -f "$repo/package.json" ]; then
        while IFS=$'\t' read -r name cmd; do
            findings+=("package.json: npm script $name runs \`$cmd\`, not the skills CLI directly")
        done < <(jq -r '.scripts // {} | to_entries[] | select(.key | test("^skills(:|$)")) | select(.value | test("^skills( |$)") | not) | "\(.key)\t\(.value)"' "$repo/package.json" 2>/dev/null)
    fi

    # AI_AGENT only on a skills workflow's update step, and every such step sets it.
    while IFS= read -r f; do
        while read -r kind n; do
            case $kind in
                update-without-agent) findings+=("$f:$n: skills update step does not set the AI_AGENT variable to claude") ;;
                agent-outside) findings+=("$f:$n: AI_AGENT set outside a skills update step") ;;
            esac
        done < <(workflow_findings "$repo/$f")
    done < <(grep -E '(^|/)\.github/workflows/[^/]+\.ya?ml$' <<<"$list")
    while IFS= read -r f; do
        findings+=("$f: sets AI_AGENT")
    done < <(git -C "$repo" grep --untracked -I -n -E 'AI_AGENT[[:space:]]*(:|=)' -- . ':!*.md' ':(exclude,glob)**/.github/workflows/*' ':!.agents/' ':!.claude/skills/' 2>/dev/null |
        grep -Ev '^[^:]+:[0-9]+:[[:space:]]*(#|//|\*|<!--|rem |::)' | cut -d: -f1,2)

    # .gitattributes pins LF, with batch files as CRLF.
    local attrs
    attrs=$'\n'$(tr -d '\r' 2>/dev/null <"$repo/.gitattributes")$'\n'
    [[ $attrs =~ $'\n'\*[[:space:]]+text=auto[[:space:]]+eol=lf[[:space:]] ]] || findings+=(".gitattributes: no \`* text=auto eol=lf\`")
    for ext in bat cmd; do
        [[ $attrs =~ $'\n'\*\.${ext}[[:space:]][^$'\n']*eol=crlf ]] || findings+=(".gitattributes: no \`*.$ext text eol=crlf\`")
    done
}

drifting=0 scanned=0
skipped=()
while IFS= read -r gitpath; do
    repo=${gitpath%/.git}
    name=${repo#"$root"/}
    url=$(git -C "$repo" remote get-url origin 2>/dev/null) || { skipped+=("$name (no origin)"); continue; }
    owner=${url%/*}
    owner=${owner##*[:/]}
    mine=false
    for o in "${owners[@]}"; do [ "${owner,,}" = "${o,,}" ] && mine=true; done
    $mine || { skipped+=("$name (owner $owner)"); continue; }
    git -C "$repo" remote get-url upstream >/dev/null 2>&1 && { skipped+=("$name (fork)"); continue; }

    scanned=$((scanned + 1))
    check_repo "$repo"
    [ ${#findings[@]} -eq 0 ] && continue
    drifting=$((drifting + 1))
    worktree=""
    [ -f "$repo/.git" ] && worktree=" (worktree of $(basename "$(dirname "$(git -C "$repo" rev-parse --path-format=absolute --git-common-dir)")"))"
    echo "$name [$(git -C "$repo" branch --show-current)]$worktree"
    printf '  - %s\n' "${findings[@]}"
done < <(find "$root" -mindepth 2 -maxdepth 3 -name .git -not -path '*/node_modules/*' | sort)

echo
echo "$drifting of $scanned repos drift from the standard."
[ ${#skipped[@]} -gt 0 ] && printf 'Skipped: %s\n' "$(printf '%s, ' "${skipped[@]}" | sed 's/, $//')"
[ "$drifting" -eq 0 ]
