#!/usr/bin/env bash
# Watch the agent coordination pad and show only what changed.
#
#   watch.sh <session-id> ["Session name" ...]   Wait for a change, print it, exit.
#   watch.sh --check <session-id> ["Session name" ...]   Print changes now (or "no changes"), exit.
#   watch.sh --where   Print the pad's path (set in config), exit.
#
# <session-id> is a stable id you pick, using letters, digits, - and _ (for
# example replay-viewer). It keys a saved copy of the pad as you last saw it, so
# a change made while no watcher was running still shows up next time.
# Session names are your display names on the pad; a new "To <name>" or
# "To every session" line gets a loud header.
#
# Claude: run it in the background; you are told when it exits. Read the
# output, then start it again. Codex: use --check before touching anything shared.

set -uo pipefail

# The pad's location comes from config next to this script (or COORDINATION_FILE).
conf="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)/config"
conf_pad="$(sed -n 's/^COORDINATION_FILE=//p' "${conf}" 2>/dev/null | tail -n 1)"
conf_pad="${conf_pad/#\~/${HOME}}"
conf_pad="${conf_pad//\$\{HOME\}/${HOME}}"
conf_pad="${conf_pad//\$HOME/${HOME}}"
pad="${COORDINATION_FILE:-${conf_pad}}"
if [[ "${1:-}" == "--where" ]]; then
  echo "${pad}"
  exit 0
fi
snap_dir="${COORDINATION_SNAPSHOT_DIR:-${XDG_CACHE_HOME:-${HOME}/.cache}/agent_coordination}"
interval="${COORDINATION_WATCH_INTERVAL:-5}"

check_only=0
if [[ "${1:-}" == "--check" ]]; then
  check_only=1
  shift
fi

id="${1:-}"
if [[ -z "${id}" || "${id}" == *[!A-Za-z0-9_-]* ]]; then
  echo "Usage: watch.sh [--check] <session-id> [\"Session name\" ...]" >&2
  echo "The session id may use only letters, digits, - and _." >&2
  exit 2
fi
shift
names=("$@")

if [[ ! -f "${pad}" ]]; then
  echo "Pad not found: '${pad}'. Set COORDINATION_FILE in ${conf}." >&2
  exit 1
fi

mkdir -p "${snap_dir}"
snap="${snap_dir}/${id}.md"

if [[ ! -f "${snap}" ]]; then
  cp "${pad}" "${snap}"
  if [[ "${check_only}" -eq 1 ]]; then
    echo "First check for ${id}: saved the pad as your starting point. Read the full pad once: ${pad}"
    exit 0
  fi
fi

if [[ "${check_only}" -eq 0 ]]; then
  while cmp -s "${pad}" "${snap}"; do
    sleep "${interval}"
  done
elif cmp -s "${pad}" "${snap}"; then
  echo "No pad changes since your last look."
  exit 0
fi

# Copy first, so a change landing mid-way is not marked as seen without being shown.
current="$(mktemp "${snap_dir}/.${id}.XXXXXX")"
cp "${pad}" "${current}"
changes="$(diff -u "${snap}" "${current}" | tail -n +3)"
mv "${current}" "${snap}"

added="$(grep '^+' <<<"${changes}" || true)"
for name in ${names[@]+"${names[@]}"} "every session" "all sessions"; do
  if grep -qiF -- "To ${name}" <<<"${added}"; then
    echo "*** The pad changed and may be addressed to you. Read the new Messages lines. ***"
    break
  fi
done

echo "Pad changed since your last look (${pad})."
echo "Lines starting with + were added, - were removed:"
echo "${changes}"
if [[ "${check_only}" -eq 0 ]]; then
  echo
  echo "Start the watcher again when you've handled this."
fi
