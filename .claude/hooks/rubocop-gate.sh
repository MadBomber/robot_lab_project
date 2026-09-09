#!/bin/bash
# Stop hook: run RuboCop on changed Ruby files, give agent one chance to fix.
# Handles multi-gem workspace by grouping files under their nearest Gemfile root.
set -uo pipefail

INPUT=$(cat)
PROJECT_DIR="${CLAUDE_PROJECT_DIR:-$(pwd)}"
cd "$PROJECT_DIR"

# Walk up from $dir to find the nearest directory containing a Gemfile,
# stopping at PROJECT_DIR. Falls back to PROJECT_DIR if none found.
find_gem_root() {
  local dir="$1"
  while true; do
    if [[ -f "$dir/Gemfile" ]]; then
      echo "$dir"
      return
    fi
    if [[ "$dir" == "$PROJECT_DIR" || "$dir" == "/" ]]; then
      echo "$PROJECT_DIR"
      return
    fi
    dir=$(dirname "$dir")
  done
}

# Changed or newly untracked Ruby files in the current git repo.
ruby_files() {
  {
    git diff --name-only --diff-filter=AM HEAD -- '*.rb' '*.rake' 'Gemfile' 'Rakefile' 2>/dev/null
    git ls-files --others --exclude-standard -- '*.rb' '*.rake' 2>/dev/null
  } | sort -u
}

RUBY_FILES=$(ruby_files)
[[ -z "$RUBY_FILES" ]] && exit 0

STOP_RETRY=$(echo "$INPUT" | jq -r '.stop_hook_active // false')

# Group absolute file paths by their gem root.
declare -A gem_groups
while IFS= read -r rel_file; do
  abs_file="$PROJECT_DIR/$rel_file"
  root=$(find_gem_root "$(dirname "$abs_file")")
  gem_groups["$root"]+=" $abs_file"
done <<< "$RUBY_FILES"

all_violations=""
exit_code=0
tmp=$(mktemp)

for root in "${!gem_groups[@]}"; do
  # word-split intentional: each entry is a space-separated list of paths
  # shellcheck disable=SC2086
  files="${gem_groups[$root]}"

  if [[ "$STOP_RETRY" == "true" ]]; then
    (cd "$root" && bundle exec rubocop --force-exclusion $files 2>&1) > "$tmp"
    rc=$?
    if [[ $rc -ne 0 ]]; then
      all_violations+="[${root##"$PROJECT_DIR"/}]"$'\n'"$(<"$tmp")"$'\n'
    fi
  else
    (cd "$root" && bundle exec rubocop --force-exclusion --autocorrect $files 2>&1) > "$tmp"
    rc=$?
    if [[ $rc -ne 0 ]]; then
      all_violations+="[${root##"$PROJECT_DIR"/}]"$'\n'"$(<"$tmp")"$'\n'
      exit_code=2
    fi
  fi
done

rm -f "$tmp"

if [[ "$STOP_RETRY" == "true" ]]; then
  if [[ -n "$all_violations" ]]; then
    {
      echo "RuboCop violations remain after one retry. Surfacing for review:"
      echo "$all_violations"
    } >&2
  fi
  exit 0
fi

if [[ $exit_code -ne 0 ]]; then
  {
    echo "RuboCop found violations that could not be auto-corrected."
    echo "Fix them before completing the task."
    echo "See .claude/rules/rubocop.md for guidance on violations that require judgment."
    echo ""
    echo "Violations:"
    echo "$all_violations"
  } >&2
  exit 2
fi

exit 0
