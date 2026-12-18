#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat >&2 <<'EOF'
Usage: upload-pr-assets.sh [--branch NAME] [--remote NAME] [--repo OWNER/REPO] [--dry-run] <pr-number> <file1> [file2 ...]

Uploads local screenshots or binary assets to an isolated orphan branch (default: pr-assets)
using a temporary git worktree and prints SHA-pinned GitHub ?raw=true URLs to stdout.
EOF
}

branch="pr-assets"
remote="origin"
repo=""
dry_run="false"

while (($# > 0)); do
  case "$1" in
    --branch)
      (($# >= 2)) || { echo "error: --branch requires a value" >&2; exit 2; }
      branch="$2"
      shift 2
      ;;
    --remote)
      (($# >= 2)) || { echo "error: --remote requires a value" >&2; exit 2; }
      remote="$2"
      shift 2
      ;;
    --repo)
      (($# >= 2)) || { echo "error: --repo requires a value" >&2; exit 2; }
      repo="$2"
      shift 2
      ;;
    --dry-run)
      dry_run="true"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --)
      shift
      break
      ;;
    -*)
      echo "error: unknown flag $1" >&2
      usage
      exit 2
      ;;
    *)
      break
      ;;
  esac
done

if (($# < 2)); then
  usage
  exit 2
fi

pr_num="$1"
shift
if [[ ! "$pr_num" =~ ^[1-9][0-9]*$ ]]; then
  echo "error: pr-number must be a positive integer (got '$pr_num')" >&2
  exit 2
fi

files=("$@")
seen_names="|"
for f in "${files[@]}"; do
  if [[ ! -f "$f" || ! -r "$f" ]]; then
    echo "error: unreadable file '$f'" >&2
    exit 2
  fi
  base="$(basename "$f")"
  if [[ "$seen_names" == *"|$base|"* ]]; then
    echo "error: duplicate basename '$base'" >&2
    exit 2
  fi
  seen_names+="$base|"
done

repo_root="$(git rev-parse --show-toplevel)"
if [[ -z "$repo" ]]; then
  remote_url="$(git -C "$repo_root" remote get-url "$remote")"
  repo="$(printf '%s' "$remote_url" | sed -E 's#\.git$##; s#^git@[^:]+:##; s#^ssh://[^/]+/##; s#^https?://[^/]+/##')"
fi
if [[ ! "$repo" =~ ^[^/]+/[^/]+$ ]]; then
  echo "error: could not parse owner/repo from remote '$remote' (got '$repo'); pass --repo owner/name" >&2
  exit 2
fi

tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/pr-assets-XXXXXX")"
tmp_branch="pr-assets-upload-$$-${RANDOM}"

cleanup() {
  git -C "$repo_root" worktree remove --force "$tmp_dir" >/dev/null 2>&1 || rm -rf "$tmp_dir"
  git -C "$repo_root" branch -D "$tmp_branch" >/dev/null 2>&1 || true
}
trap cleanup EXIT

if git -C "$repo_root" ls-remote --exit-code --heads "$remote" "$branch" >/dev/null 2>&1; then
  git -C "$repo_root" fetch "$remote" "$branch" --quiet
  git -C "$repo_root" worktree add --quiet -B "$tmp_branch" "$tmp_dir" FETCH_HEAD
else
  git -C "$repo_root" worktree add --quiet --orphan -b "$tmp_branch" "$tmp_dir"
fi

dest_dir="$tmp_dir/pr-$pr_num"
mkdir -p "$dest_dir"
for f in "${files[@]}"; do
  cp "$f" "$dest_dir/$(basename "$f")"
done

git -C "$tmp_dir" add "pr-$pr_num"
if git -C "$tmp_dir" diff --cached --quiet; then
  sha="$(git -C "$tmp_dir" rev-parse HEAD)"
else
  git -C "$tmp_dir" commit --quiet -m "chore(assets): add screenshots for PR #$pr_num"
  sha="$(git -C "$tmp_dir" rev-parse HEAD)"
  if [[ "$dry_run" != "true" ]]; then
    git -C "$tmp_dir" push --quiet "$remote" "$tmp_branch:refs/heads/$branch"
  fi
fi

for f in "${files[@]}"; do
  base="$(basename "$f")"
  printf 'https://github.com/%s/blob/%s/pr-%s/%s?raw=true\n' "$repo" "$sha" "$pr_num" "$base"
done
