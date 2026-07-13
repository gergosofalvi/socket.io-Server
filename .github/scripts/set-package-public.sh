#!/usr/bin/env bash
# Try to make a GHCR container package public. Falls back to a warning if the API
# does not allow automated visibility changes (common for user-owned packages).
set -euo pipefail

PACKAGE="${1:?package name required}"
OWNER="${2:?owner required}"

echo "Checking GHCR package visibility for ${OWNER}/${PACKAGE}..."

patch_if_needed() {
  local api_path="$1"
  local visibility

  visibility="$(gh api "${api_path}" --jq '.visibility' 2>/dev/null || true)"
  if [ -z "${visibility}" ]; then
    return 1
  fi

  echo "Found package via ${api_path} (visibility: ${visibility})"

  if [ "${visibility}" = "public" ]; then
    echo "Package is already public."
    return 0
  fi

  gh api --method PATCH "${api_path}" --field visibility=public
  echo "Package visibility set to public."
  return 0
}

if patch_if_needed "user/packages/container/${PACKAGE}"; then
  exit 0
fi

if patch_if_needed "users/${OWNER}/packages/container/${PACKAGE}"; then
  exit 0
fi

echo "::warning::Could not change package visibility via GitHub API."
echo "::warning::Make the package public once in GitHub Packages settings:"
echo "::warning::https://github.com/users/${OWNER}/packages/container/package/${PACKAGE}"
exit 0
