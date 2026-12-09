#!/bin/bash
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
SDK=$(xcrun --sdk macosx --show-sdk-path 2>/dev/null || echo "/Library/Developer/CommandLineTools/SDKs/MacOSX13.sdk")
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
BIN="$TMP/tests"

# shortcut: IslandPanel.swift is not compiled here, so resolveQuestion's call into islandQuestionHead,
# the hidden release in pruneQuestionState, the panel's retractAlert session-id match and AppDelegate's
# reminder wiring are untested. The drop's motion is pinned in islandDropOffset, but the panel is not:
# which opens pass drop: true, the Reduce Motion bypass, the 60Hz sampler, the retarget of a content
# resize during the drop, the 12pt entry clamp, the hop loop's pause and every one of its stop paths
# (including the pointer's 0.3s dwell: the cancellations it makes and the card's return to rest), and
# every cancellation (a fold, a hide) are untested here. StatusBubble.swift
# is not compiled either: `bubbleLayout` and
# `bubbleCardWidth` are pinned, but the card they size (one row with the body dropped, its constraints,
# the panel height, and the title measurement that feeds the width) and the topCenter drop from the
# island-on placement are not.
# The focused fold's wiring is untested for the same reason: SessionMonitor.terminalHost with its
# processTable, tmuxPaneState and paneShows (the pane-vs-binding lookup, the socket plumbing, the
# tmux-only gate, the one-spawn reveal query), the panel's shortenAlert and armAlert deadline
# re-arm, StatusBubble.shorten, and AppDelegate's trackAlertHost, terminalActivated,
# cutAlertHolds, the reveal watcher and dismissReminders' per-session reset (the arm-then-resolve
# order, the stale token, the per-announcement scoping, frontmost-gated polling and its stop
# conditions) are not compiled here. Only terminalHostAppPID, tmuxPaneShows, terminalHostAppForFold and shortenedHold are pinned.
# Extend this list when a seam reaches into another file.
swiftc \
  -sdk "$SDK" \
  -target arm64-apple-macos13.0 \
  "$DIR/ocbar/ocbar/Models.swift" \
  "$DIR/tests/main.swift" \
  -framework AppKit \
  -o "$BIN"

"$BIN"
