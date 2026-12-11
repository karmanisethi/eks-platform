#!/usr/bin/env bash
# Rewrite every `uses: owner/repo@tag` in .github/workflows to an immutable
# commit SHA, keeping the original tag as a trailing comment.
#
# Why: tags are mutable. In March 2026 an attacker force-pushed 75 of the 76
# version tags in aquasecurity/trivy-action so that trusted references served
# a credential stealer to CI runners. A SHA cannot be repointed. Dependabot
# understands SHA pins and will keep them current. See ADR 0011.
#
# How: `git ls-remote` against each action's public repo over HTTPS. No gh CLI,
# no token, no REST API rate limit. Annotated tags are peeled (^{}) so the pin
# is the commit SHA, not the tag object's SHA.
#
# Requires: git.
# Usage: ./scripts/pin-actions.sh [--dry-run]

set -euo pipefail

DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1

command -v git >/dev/null || { echo "git not found"; exit 1; }

# Never stop to ask for a password (GitHub answers 401 for a repo that doesn't exist).
export GIT_TERMINAL_PROMPT=0

# $1 = owner/repo, $2 = tag or branch. Prints a commit SHA, or nothing.
resolve_sha() {
  local url="https://github.com/$1.git" ref="$2" out sha
  out="$(git ls-remote "$url" "refs/tags/${ref}" "refs/tags/${ref}^{}" "refs/heads/${ref}" 2>/dev/null)" || return 0
  sha="$(awk -v r="refs/tags/${ref}^{}" '$2 == r {print $1}' <<<"$out")"
  if [ -z "$sha" ]; then
    sha="$(awk -v r="refs/tags/${ref}" '$2 == r {print $1}' <<<"$out")"
  fi
  if [ -z "$sha" ]; then
    sha="$(awk -v r="refs/heads/${ref}" '$2 == r {print $1}' <<<"$out")"
  fi
  printf '%s' "$sha"
}

shopt -s nullglob
files=(.github/workflows/*.yml .github/workflows/*.yaml)
[ ${#files[@]} -eq 0 ] && { echo "No workflows found."; exit 0; }

for f in "${files[@]}"; do
  echo "==> $f"
  while IFS= read -r ref; do
    action="${ref%@*}"
    tag="${ref#*@}"

    # Already a 40-char SHA. Leave it alone.
    if [[ "$tag" =~ ^[0-9a-f]{40}$ ]]; then
      continue
    fi

    # Sub-path actions (owner/repo/path) live in owner/repo.
    repo="$(cut -d/ -f1-2 <<<"$action")"

    sha="$(resolve_sha "$repo" "$tag")"
    if [ -z "$sha" ]; then
      echo "    WARN could not resolve ${action}@${tag}"
      continue
    fi

    echo "    ${action}@${tag} -> ${sha:0:12}..."
    if [ "$DRY_RUN" -eq 0 ]; then
      # Exact tag only (so @v4 never rewrites @v4.1), then refresh the version comment.
      sed -i -E "s|uses: ${action}@${tag}([[:space:]].*)?$|uses: ${action}@${sha} # ${tag}|" "$f"
    fi
  done < <(grep -oE 'uses: [A-Za-z0-9._/-]+@[A-Za-z0-9._-]+' "$f" | sed 's/^uses: //' | sort -u)
done

if [ "$DRY_RUN" -eq 1 ]; then
  echo ""
  echo "Dry run. Re-run without --dry-run to write changes."
fi
