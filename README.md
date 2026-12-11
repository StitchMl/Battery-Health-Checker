<p align="center">
  <img src="assets/images/logo.png" alt="Battery Health Checker" width="128" />
</p>

<h1 align="center">Battery Health Checker</h1>

<p align="center">
  <strong>An open-source Windows app for battery health and PC power diagnostics.</strong>
</p>

<p align="center">
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.41-02569B?logo=flutter" alt="Flutter" /></a>
  <a href="https://dart.dev"><img src="https://img.shields.io/badge/Dart-3.11-0175C2?logo=dart" alt="Dart" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-GPL--3.0--only-3da639" alt="License" /></a>
  <a href="https://github.com/StitchMl/Battery-Health-Checker/releases"><img src="https://img.shields.io/github/v/release/StitchMl/Battery-Health-Checker?label=Download" alt="Release" /></a>
  <!-- <a href="https://github.com/LotfiBoukhemerra/Battery-Health-Checker/stargazers" title="Star"><img src="https://img.shields.io/github/stars/LotfiBoukhemerra/Battery-Health-Checker" alt="GitHub Stars" /></a>
  <a href="https://github.com/LotfiBoukhemerra/Battery-Health-Checker/network/members" title="Fork"><img src="https://img.shields.io/github/forks/LotfiBoukhemerra/Battery-Health-Checker" alt="GitHub Forks" /></a> -->
 
</p>
<div align="center">
  
[![PayPal](https://img.shields.io/badge/PayPal-Donate-blue.svg?logo=paypal&style=flat-square)](https://www.paypal.com/paypalme/LotfiBoukhemerra) [![Ko-fi](https://img.shields.io/badge/Ko--fi-Donate-yellow.svg?logo=ko-fi&style=flat-square)](https://ko-fi.com/lotfibkmr)
</div>
---

## ✨ Features

| Feature | Description |
|---------|-------------|
| 🎨 **New UI** | A beautiful, modern user interface with smooth animations and intuitive navigation. |
| 🔋 **Real-time Monitoring** | Live battery level, charging state, and health percentage |
| 📊 **Health Analysis** | Design vs. full-charge capacity comparison with color-coded status |
| 🔔 **Smart Alerts** | Configurable low/high battery notifications via Windows toast |
| 🖥️ **System Tray** | Minimize to tray to keep monitoring in the background |
| 🚀 **Start with Windows** | Auto-launch at login via the Windows Registry |
| 🌍 **Multi-language** | English, Arabic, Spanish, and Italian |
| 🎨 **Themes** | Light, dark, and system-follow modes |
| 🔄 **Auto-update Check** | Checks GitHub Releases for new versions on startup |

## Desktop PCs and UPS

On a desktop without a battery, Battery Health Checker shows a **PC Power** dashboard instead of battery health. It reports the active power plan, available sleep states, last wake source when available, and retained Windows startup history. It does not estimate wall power or change Windows settings.

If Windows identifies a UPS, the dashboard shows charge level and estimated runtime only when Windows reports them. Not all UPS devices expose those readings.

## Battery insights in this fork

- **Act on the readings:** open Windows power settings or per-app battery usage, and apply or edit 20% / 80% reminders. Reminders do not stop charging. For a real charge limit, use a supported OEM tool or firmware setting, such as Lenovo Vantage’s Conservation Mode.
- **See what Windows actually observed:** distinguish being plugged in from charging, see whether Energy Saver is on, and inspect dated full-charge capacity readings and the oldest Windows record if available. The PC-wide history can include previous batteries; its first date is not a manufacture or first-use date.


- **Battery age:** shows the firmware manufacture date and elapsed months since manufacture when Windows exposes a valid date for one unambiguous laptop battery. This is not the date of installation or first use.
- **Wear and estimated runtime:** wear compares current and design capacity. Runtime is the Windows estimate while unplugged, not a promise or a prediction of useful battery life. Values that Windows does not report are shown as unavailable.
- **Practical advice:** charge limits and Smart Charging if available, Energy Saver at low charge, and heat avoidance. Technical identifiers are in a collapsed section. Alerts, startup, tray behavior and settings are unchanged. Usage guidance follows [Microsoft’s battery care advice](https://support.microsoft.com/en-us/windows/experience/power-battery/caring-for-your-battery-in-windows).

- **Insights:** See charge and measured AC intervals for 24 hours or seven days, a separate Windows capacity trend, and live battery watts when the driver reports them. The recent history is local. Smart alerts use observed habits and do not interrupt charging or modify power settings.
- **Diagnostics:** Generate and open the Windows battery report or a three-day SleepStudy. SleepStudy depends on Windows hardware support and permissions. Enable Minimize to Tray and Start with Windows in Alerts to keep monitoring while the window is closed and resume at sign-in.

- **Optimize on battery:** On compatible Windows 11 devices, set the built-in Best Power Efficiency mode for battery use only. Restore returns to the previous mode if it has not been changed in Windows. This is manual, does not close apps, and does not change the mode while plugged in. Start with Windows remains an optional, non-elevated setting.

- **Earliest retained PC dates:** See the oldest Windows startup event still in the system log and the installation date separately. Neither proves the first physical power-on. Dates include the year. On a PC that requires administrator approval for SleepStudy, the app can copy the command and open the Windows console as administrator for that report only.

- **Lenovo battery date fallback:** On compatible Lenovo devices, query the existing Energy Management driver read-only for a single internal pack. Battery manufacture and first use are separate from computer startup dates. Battery Checker does not install a driver or request elevation for this.

### Update on Windows

The fork checks [its own releases](https://github.com/StitchMl/Battery-Health-Checker/releases/latest) and can notify you of a newer version; it does not install it. An original upstream build may still check upstream. In either case, download the Windows x64 portable ZIP from the fork’s releases page. Close the old version completely, including its notification-area icon. Extract the entire ZIP into a new folder and run `battery_checker.exe` from there; it needs the bundled DLLs and `data` folder. Update your desktop shortcut if you use one. If **Start with Windows** was enabled, turn it off and back on in the new version to register the new executable path. The portable ZIP does not replace an existing Setup installation or require uninstalling it first. If Windows reports missing Microsoft Visual C++ libraries, install the [official x64 runtime](https://aka.ms/vs/17/release/vc_redist.x64.exe).

## 📸 Screenshots


![Screenshot](./screenshots/Screenshot_1.png)


## 🏗️ Architecture

The project follows a **clean architecture** pattern with clear separation of concerns:

```
lib/
├── core/               # Shared utilities, themes, services, constants
│   ├── constants/      # App-wide colors (AppColors) and constants
│   ├── l10n/           # Localization strings (EN, AR, ES, IT)
│   ├── services/       # Tray, notification, startup, and update services
│   ├── theme/          # Light/dark theme definitions & ThemeProvider
│   ├── utils/          # Battery utility helpers
│   └── widgets/        # Reusable widgets (GlassCard, AppErrorWidget)
├── data/               # Data layer
│   ├── datasources/    # Windows battery data source (powercfg parser)
│   └── repositories/   # Repository implementations (Battery, Settings)
├── domain/             # Domain layer
│   ├── entities/       # BatteryInfo entity
│   └── repositories/   # Abstract repository interfaces
├── presentation/       # UI layer
│   ├── pages/          # Screens (Battery, Alerts, Settings)
│   ├── providers/      # ChangeNotifier state (Battery, Alerts, Update)
│   └── widgets/        # UI components (WaveBatteryIndicator, DonateMenu, etc.)
└── main.dart           # App entry point and window setup
```

### Key Design Decisions

- **State Management**: Built-in Flutter `ChangeNotifier` + `ListenableBuilder` — no third-party state packages.
- **Battery Data**: Uses `powercfg /batteryreport` to generate an HTML report, then parses it with the `html` package to extract health data.
- **Design System**: All colors are centralized in [`app_colors.dart`](lib/core/constants/app_colors.dart) for easy theming.
- **Typography**: Uses bundled [Noto Sans Arabic](https://fonts.google.com/noto/specimen/Noto+Sans+Arabic) fonts for multi-script support (Latin + Arabic) without runtime network requests.
- **Update Checking**: Queries the GitHub Releases API on startup and notifies the user if a newer version is available.
- **Window Management**: Dynamic window height (70% of screen height, clamped to 600 px) adapts to different displays and DPI scaling.
- **Background Optimization**: Animations are paused via `TickerMode` when the window is minimized or hidden to reduce CPU usage.

## 🚀 Getting Started

### Prerequisites

- **Flutter SDK** `3.41+` (stable channel)
- **Dart SDK** `3.11+`
- **Windows 10/11**; a battery is only needed for battery-specific readings
- **Git** for cloning the repository

### Option 1: Using Flutter directly

```bash
# 1. Clone the repository
git clone https://github.com/StitchMl/Battery-Health-Checker.git
cd Battery-Health-Checker

# 2. Install dependencies
flutter pub get

# 3. Run in debug mode
flutter run -d windows

# 4. Build a release executable
flutter build windows --release
```

The release build will be located at:
```
build/windows/x64/runner/Release/
```

### Option 2: Using FVM (Flutter Version Management)

If you manage multiple Flutter versions with [FVM](https://fvm.app):

```bash
# 1. Install FVM (if not already installed)
dart pub global activate fvm

# 2. Clone and enter the project
git clone https://github.com/StitchMl/Battery-Health-Checker.git
cd Battery-Health-Checker

# 3. Install the required Flutter version
fvm install 3.41.7
fvm use 3.41.7

# 4. Install dependencies and run
fvm flutter pub get
fvm flutter run -d windows
```

### Option 3: Using Puro

[Puro](https://puro.dev) is a blazing-fast Flutter version manager:

```bash
# 1. Install Puro
dart pub global activate puro

# 2. Create an environment with the required Flutter version
puro create battery_checker stable

# 3. Clone and enter the project
git clone https://github.com/StitchMl/Battery-Health-Checker.git
cd Battery-Health-Checker

# 4. Use the Puro environment
puro use battery_checker

# 5. Install dependencies and run
flutter pub get
flutter run -d windows
```

## 🧪 Running Tests

```bash
flutter test
```

## 📦 Dependencies

| Package | Purpose |
|---------|---------|
| [`battery_plus`](https://pub.dev/packages/battery_plus) | Real-time battery level and charging state |
| [`window_manager`](https://pub.dev/packages/window_manager) | Window size, minimize/close behavior |
| [`system_tray`](https://pub.dev/packages/system_tray) | System tray icon and context menu |
| [`local_notifier`](https://pub.dev/packages/local_notifier) | Windows toast notifications |
| [`shared_preferences`](https://pub.dev/packages/shared_preferences) | Persistent user settings |
| [`hugeicons`](https://pub.dev/packages/hugeicons) | Modern icon set |
| [`html`](https://pub.dev/packages/html) | Parsing powercfg battery report HTML |
| [`url_launcher`](https://pub.dev/packages/url_launcher) | Opening external links |
| [`http`](https://pub.dev/packages/http) | GitHub Releases API for update checking |
| [`intl`](https://pub.dev/packages/intl) | Internationalization utilities |

## 🤝 Contributing

Contributions are welcome! Here's how to get started:

1. **Fork** the repository
2. **Create** a feature branch: `git checkout -b feature/my-feature`
3. **Commit** your changes: `git commit -m "Add my feature"`
4. **Push** to your fork: `git push origin feature/my-feature`
5. **Open** a Pull Request

### Guidelines

- Follow the existing code style and architecture patterns
- All colors must be defined in [`app_colors.dart`](lib/core/constants/app_colors.dart)
- Add documentation comments to all public APIs
- Run `flutter analyze` before submitting

## 💖 Support the Project

If this app helps you, consider supporting its development:

| Platform | Link |
|----------|------|
| 💳 **PayPal** | [paypal.me/LotfiBoukhemerra](https://www.paypal.com/paypalme/LotfiBoukhemerra) |
| ☕ **Ko-fi** | [ko-fi.com/lotfibkmr](https://ko-fi.com/lotfibkmr) |

Every contribution — no matter how small — helps keep this project alive and growing. Thank you! 🙏

## 📄 License

Battery Health Checker - Check your battery health
Copyright (c) 2025 Lotfi Boukhemerra

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, version 3 of the License.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program. If not, see <https://www.gnu.org/licenses/>.

## Author

**Lotfi Boukhemerra**

- Website: [batterychecker.org](https://batterychecker.org)
- GitHub: [@LotfiBoukhemerra](https://github.com/LotfiBoukhemerra)

---

<p align="center">
  Made with ❤️ using Flutter
</p>
