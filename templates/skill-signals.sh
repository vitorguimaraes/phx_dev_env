#!/bin/bash
# Lists the optional Claude Code skills whose scenario has arrived in this project and that are
# not installed, one per line: <skill> | <evidence> | <when>. Prints nothing otherwise. It only
# measures: whether a suggestion makes sense is judged by the AI (see "Optional skills" in
# .claude/skills/next-step/SKILL.md), and nothing is ever installed by it.
#
# Usage: skill-signals.sh             all the suggestions, for /next-step
#        skill-signals.sh hook        the same at the start of a session, at most once a week
#        skill-signals.sh compacted   records that a conversation was compacted
set -uo pipefail
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0

# thresholds: starting points, change them when a suggestion comes too early or too late
graphify_bytes=600000 # Elixir and HEEx in lib/, about 150k tokens
compaction_limit=3    # compactions in 14 days
# columns that hold personal data (Brazilian law: LGPD)
personal_columns='email|cpf|rg|phone|phone_number|telefone|celular|birth_date|birthdate|address|zip_code|cep|first_name|last_name|full_name|ip_address'

decisions=.claude/skill-suggestions   # "<skill> never" or "<skill> <YYYY-MM-DD>" (quiet until then)
compactions=.claude/compactions.log   # local, not committed
shown=.claude/skill-suggestions.shown # local, not committed
config=${CLAUDE_CONFIG_DIR:-$HOME/.claude}

mode=${1:-}
today=$(date +%F)
mkdir -p .claude
if [[ $mode == compacted ]]; then
    echo "$today" >>"$compactions"
    exit 0
fi
# the session start hook speaks at most once a week
if [[ $mode == hook && -n $(find "$shown" -mtime -7 2>/dev/null) ]]; then
    exit 0
fi

installed() { # <skill folder> [plugin@marketplace]
    [[ -e .claude/skills/$1 || -e $config/skills/$1 ]] && return 0
    [[ -n ${2:-} ]] && grep -qs "\"$2\": *true" \
        .claude/settings.json .claude/settings.local.json "$config/settings.json"
}

declined() { # <skill>
    local quiet_until
    quiet_until=$(awk -v s="$1" '$1 == s { v = $2 } END { print v }' "$decisions" 2>/dev/null)
    [[ $quiet_until == never || $quiet_until > $today ]]
}

found=()
suggest() { # <skill> <skill folder> <plugin> <evidence> <when>
    installed "$2" "$3" && return
    declined "$1" && return
    found+=("$1 | $4 | $5")
}

# screen statuses, without the "## <...>" example entry of docs/ui/screens.md
screens=$(awk '/^## / { example = /^## </ } /^- Status:/ && !example { print $3 }' \
    docs/ui/screens.md 2>/dev/null)
total=$(grep -c . <<<"$screens")
implemented=$(grep -cx implemented <<<"$screens")
reviewed=$(grep -cx reviewed <<<"$screens")

((total > reviewed)) && suggest modern-web-guidance modern-web-guidance \
    modern-web-guidance@googlechrome "screens to build or review: $((total - reviewed))" \
    "before building the next screen"

((implemented > 0)) && suggest web-design-guidelines web-design-guidelines "" \
    "screens waiting for review: $implemented" "before marking them reviewed"

((total > 0 && reviewed == total)) && suggest security-audit security-audit "" \
    "every screen is reviewed ($total)" "before the first deploy or a release"

personal=$(grep -rhoE "\badd[ (]:($personal_columns)\b" priv/repo/migrations 2>/dev/null |
    sed 's/.*://' | sort -u | paste -sd,)
[[ -n $personal ]] && suggest lgpd-skills lgpd-audit lgpd-skills@lgpd-skills \
    "personal data columns: $personal" "for the design now, and before production"

bytes=$(find lib \( -name '*.ex' -o -name '*.heex' \) -exec cat {} + 2>/dev/null | wc -c)
((bytes > graphify_bytes)) && suggest graphify graphify "" \
    "lib/ has $((bytes / 1000)) KB" "only if finding code is already slow"

recent=$(awk -v since="$(date -d '14 days ago' +%F)" '$1 >= since' "$compactions" 2>/dev/null | wc -l)
((recent >= compaction_limit)) && suggest context-mode context-mode context-mode@context-mode \
    "compactions in 14 days: $recent" "only if large tool output is the cause"

((${#found[@]})) || exit 0
if [[ $mode == hook ]]; then
    touch "$shown"
    cat <<EOF
Optional skills whose scenario has arrived in this project. Read "Optional skills" in
.claude/skills/next-step/SKILL.md, then, at the end of your first reply, suggest at most one, in
Brazilian Portuguese, with its evidence. Never install it yourself. When the developer refuses,
add "<skill> never" or "<skill> <YYYY-MM-DD>" (quiet until then) to $decisions.
EOF
fi
printf '%s\n' "${found[@]}"
