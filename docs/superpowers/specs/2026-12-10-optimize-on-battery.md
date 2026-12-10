# Optimize on battery

Keep normal optional start at sign-in. Only an explicit press of Optimize
on battery changes the Windows setting. Use the supported Windows DC power
mode API, not global power plans, startup privileges, service changes, or
process termination. Save the previous mode before setting Best Power
Efficiency. After a later press of Restore, change it back only if Windows
still shows the mode the app applied. Never overwrite changes made elsewhere.
If Windows does not expose the API or rejects the operation, show a clear
message and leave its existing power-settings link available.
