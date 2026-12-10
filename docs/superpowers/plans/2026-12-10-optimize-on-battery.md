# Optimize on Battery Implementation Plan

1. Test the mode controller with mocked preferences and power API: save
   before write, restart/restore, external edits, unsupported and denied.
2. Connect a Windows-only native method channel with dynamic API probing
   and a checked read / compare / write / verify operation. No fallback
   writes on older Windows.
3. Add a minimal panel to Battery care, in English and Italian, with a
   manually triggered Optimize and Restore and accurate status messages.
4. Verify controller and widget tests, analyze, Windows build and release.
