# Ghostty: scroll-to-bottom on paste

## Problem

When scrolled up in a long log (for example `emerge -pv`, copying several
package names into a new command), pasting resets the viewport to the bottom
even if `scroll-to-bottom = no-keystroke,no-output` is set. (Default
`keystroke` scrolling on typing is still desirable, which makes a separate
paste control the cleaner option.)

## Upstream state (`ghostty-org/ghostty`)

Checked on both `v1.3.1` and `main` (2026-12-17):

- `src/Surface.zig` gates normal keyboard input on `scroll-to-bottom`:
  `if (self.config.scroll_to_bottom.keystroke) try self.scrollToBottom();`
  (`v1.3.1` line 2788, `main` line 3015).
- `completeClipboardPaste` calls `self.scrollToBottom()` unconditionally
  (`v1.3.1` lines 6230–6234, `main` lines 6368–6372), with an older comment
  (`We always scroll to the bottom for these inputs.`).
- The `csi`, `esc`, `text`, and `cursor_key` keybind actions also call
  `self.scrollToBottom()` unconditionally (`main` lines 5048–5105).
- History: `scroll-to-bottom` came from Discussion #5573 -> Issue #8408 ->
  PRs #8412 (`keystroke`) and #9938 (`output`). Paste was not discussed, and
  there is no open issue, PR, or discussion for it.

## Design question before filing upstream

- **Separate `paste` / `no-paste` flag in `scroll-to-bottom`** (defaulting to
  `paste` so existing behavior does not change): cleaner semantically, since
  middle-click paste is not a keystroke and users who want `keystroke` may
  still want `no-paste` (or vice versa).
- **Or fold paste under `keystroke`:** smaller change, but blurs mouse paste
  and keyboard input together.
- Also worth checking whether `text` / `csi` / `esc` / `cursor_key` keybind
  actions should follow `keystroke` or stay as-is.

## Workarounds meanwhile

- Keep the log in one split (`Ctrl+Shift+O` / `Ctrl+Shift+E`, or tmux) and
  paste into the adjacent pane.
- Local Gentoo patch under `/etc/portage/patches/x11-terms/ghostty/` gating
  the `scrollToBottom()` call in `completeClipboardPaste` on
  `self.config.scroll_to_bottom.keystroke`.
