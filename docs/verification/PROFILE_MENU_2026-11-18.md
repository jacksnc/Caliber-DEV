# Profile menu verification — 2026-11-18

Scope: grouped Profile landing menu, preserved Personal Details editor, widget
instructions, chart guide and weight history. No schema, provider or calculation
changes. The numerical-editor helper methods are byte-for-byte unchanged.

## Evidence

- PASS: menu and widget-guide navigation plus visible-text clipping audit in
  Graphite, Frost and OLED on isolated iPhone 17 QA simulator.
- PASS: OLED rounded daily-goal fields and Stack amount prompt regression.
- PASS: calculating and saving goals from Personal Details.
- PASS: goal wizard save/reopen/cancel on compact QA simulator, after adapting
  the test to open Personal Details for the saved summary and retry a tap while
  the list settles. The wizard gets a new presentation ID on each opening.
- PASS: compact AX5 menu and widget instructions audits/navigation in
  `profile-menu-ax5-reviewed.xcresult`; no audit immediately before tapping a
  lazy header, since the audit can change the scroll position.
- PASS: final AX5 stacked widget-header/decorative-icon polish rerun;
  exported widget-heading screenshot inspected.
- PASS: foundation lint, scoped strict swift-format lint and git diff checks.
- Inspected: exported Graphite/Frost Profile landing screenshots.

The first compact AX5 run exposed Today's enlarged seven-day strip expanding
past the window and placing the avatar off-screen. Week indicators now wrap
into four columns at accessibility sizes; normal sizes retain seven columns.
This fix is covered by the final compact test opening Profile from Today.

Bundles in `/tmp/caliber-iphone-signing.zz2jKs`:
`profile-menu-reviewed.xcresult`, `profile-menu-compact-final.xcresult`,
`profile-menu-ax5-reviewed.xcresult`, `profile-menu-ax5-polish.xcresult`.
Initial failed compile and compact attempts are retained for diagnosis.

Not verified: physical iPhone/VoiceOver, signed installation, complete release
regressions, or minimum-supported-iOS execution. Personal device, preview
checkout, account data and hosted configuration were not changed.
