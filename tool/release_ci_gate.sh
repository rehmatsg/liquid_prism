#!/usr/bin/env bash
set -euo pipefail
sha="${1:?usage: tool/release_ci_gate.sh <commit-sha>}"
repo="${GITHUB_REPOSITORY:-$(gh repo view --json nameWithOwner --jq .nameWithOwner)}"

pr="$(gh api "repos/$repo/commits/$sha/pulls" --jq '[.[] | select(.merged_at != null)][0].number // empty')"
if [[ -n "$pr" ]]; then
  head="$(gh pr view "$pr" --repo "$repo" --json headRefOid --jq .headRefOid)"
  git fetch -q origin "pull/$pr/head"
  if git diff --quiet "$head" "$sha"; then
    echo "The tagged tree matches PR #$pr's head $head; requiring its checks."
    gh pr checks "$pr" --repo "$repo"
    exit 0
  fi
  echo "The tagged tree differs from PR #$pr's head; waiting for CI on $sha."
fi

for _ in $(seq 1 30); do
  run="$(gh run list --repo "$repo" --workflow CI --commit "$sha" --event push --json databaseId --jq '.[0].databaseId // empty')"
  [[ -n "$run" ]] && break
  sleep 10
done
if [[ -z "${run:-}" ]]; then
  echo "No CI run found for $sha." >&2
  exit 1
fi
gh run watch "$run" --repo "$repo" --exit-status --interval 20
