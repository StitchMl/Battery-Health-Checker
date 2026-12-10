# Battery Monitoring Implementation Plan

> Inline implementation; preserve the default branch and portable updater.

1. Test the history model: sampling, expiry, corrupt input, gaps and alerts.
2. Connect sampling and alert cooldowns to the existing provider and prefs;
   flush on quit and reuse the tray process. Read watts in the Win32 channel.
3. Test the diagnostic runner with scoped fake reports and failures. Generate
   real Powercfg reports only when requested in the Insights screen.
4. Test chart rendering, analyze Dart and run the entire Flutter test suite.
   Publish only after the Windows workflow has compiled the runner and passed.
