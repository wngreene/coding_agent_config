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
#
# A waiting watcher belongs to the Claude or Codex session above it in the
# process tree and exits (status 3) as soon as that session is gone, so a
# closed session leaves nothing running. Started with no such session above it
# (for example from a detached loop of your own), it refuses with status 3.
# Never wrap it in a loop that keeps running on its own; a loop must stop on
# status 3. COORDINATION_OWNER_PID names the owning process when the session
# runs under another name.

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

# Print the process number of the nearest Claude or Codex process above this
# script, or nothing when there is none.
find_owner() {
  local pid="${PPID}" name
  while [[ -n "${pid}" && "${pid}" -gt 1 ]]; do
    name="$(ps -o args= -p "${pid}" 2>/dev/null | awk '{print $1}')"
    name="${name##*/}"
    if [[ "${name}" == "claude" || "${name}" == "codex" ]]; then
      echo "${pid}"
      return
    fi
    pid="$(ps -o ppid= -p "${pid}" 2>/dev/null | tr -d ' ')"
  done
}

owner=""
if [[ "${check_only}" -eq 0 ]]; then
  owner="${COORDINATION_OWNER_PID:-$(find_owner)}"
  if [[ -z "${owner}" ]]; then
    echo "No Claude or Codex session above this watcher, so it would outlive any session." >&2
    echo "Start it from your session, or set COORDINATION_OWNER_PID to your session's process." >&2
    # Wait first so a loop that ignores this status cannot spin.
    sleep "${interval}"
    exit 3
  fi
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
    if ! kill -0 "${owner}" 2>/dev/null; then
      echo "The session that started this watcher (process ${owner}) has ended; stopping." >&2
      exit 3
    fi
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
