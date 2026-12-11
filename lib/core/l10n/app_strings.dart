import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import 'app_strings_it.dart';

/// Lightweight localization system supporting EN, AR, ES and IT.
///
/// Uses a simple map-based approach instead of the
/// heavyweight `easy_localization` package.
class AppStrings {
  AppStrings._();

  static Locale _currentLocale = const Locale('en');

  static Locale get currentLocale => _currentLocale;

  static bool get isRtl => _currentLocale.languageCode == 'ar';

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('ar'),
    Locale('es'),
    Locale('it'),
  ];

  static const Map<String, String> localeNames = {
    'en': 'English',
    'ar': 'العربية',
    'es': 'Español',
    'it': 'Italiano',
  };

  static late SharedPreferences _prefs;

  /// Loads saved locale from preferences.
  ///
  /// Accepts an optional [prefs] instance to avoid
  /// opening SharedPreferences a second time when one
  /// is already available in [main].
  static Future<void> init([SharedPreferences? prefs]) async {
    _prefs = prefs ?? await SharedPreferences.getInstance();
    final code = _prefs.getString(AppConstants.localeKey) ?? 'en';
    _currentLocale = Locale(code);
  }

  /// Changes and persists the locale.
  static Future<void> setLocale(Locale locale) async {
    _currentLocale = locale;
    await _prefs.setString(AppConstants.localeKey, locale.languageCode);
  }

  /// Gets a translated string by key.
  static String tr(String key) {
    final lang = _currentLocale.languageCode;
    return _translations[lang]?[key] ?? _translations['en']?[key] ?? key;
  }

  /// Gets a translated string with parameter
  /// substitution. Replaces `{param}` with value.
  static String trWithParam(String key, String param, String value) {
    return tr(key).replaceAll('{$param}', value);
  }

  static const Map<String, Map<String, String>> _translations = {
    'en': _en,
    'ar': _ar,
    'es': _es,
    'it': italianAppStrings,
  };

  static const Map<String, String> _en = {
    'lenovo_battery_first_use': 'Battery first use (Lenovo)',
    'lenovo_battery_first_use_note':
        'Lenovo reports this date for the installed battery, not the computer’s first power-on.',
    'lenovo_battery_manufacture_source':
        'The manufacture date was read from Lenovo Energy Management.',
    'lenovo_battery_dates_missing':
        'Lenovo did not provide all battery dates to this app. If Vantage shows more details, check Device → Power.',
    'pc_history': 'PC history',
    'pc_first_power_on': 'First physical power-on',
    'pc_not_verifiable': 'Not verifiable in Windows',
    'pc_first_recorded_boot': 'Earliest Windows startup in the log',
    'pc_windows_install': 'Current Windows installation',
    'pc_battery_period': 'Start of the oldest battery report period',
    'pc_dates_checking': 'Checking…',
    'pc_history_note':
        'Logs may have been cleared or reset. These dates do not establish the computer’s first physical power-on.',
    'sleep_admin_button': 'Copy command and open PowerShell as administrator',
    'sleep_paste':
        'In PowerShell, paste the command and press Enter. Then return here to open the saved report.',
    'sleep_open_manually':
        'Open PowerShell as administrator manually if needed, then copy and paste the command shown here.',
    'sleep_open_report': 'Open saved SleepStudy report',
    'sleep_waiting':
        'The report is not ready. Finish the command in PowerShell first.',
    'sleep_opened': 'SleepStudy report opened.',
    'sleep_open_failed': 'Could not open the saved report.',
    'sleep_prepare_failed': 'Could not prepare the command for PowerShell.',
    'power_current': 'Battery power mode: {mode}',
    'power_mode_efficiency': 'Best power efficiency',
    'power_mode_balanced': 'Balanced',
    'power_mode_performance': 'Best performance',
    'power_scope':
        'Changes the Windows preference on battery only. It may reduce performance under load. It does not close apps.',
    'power_optimize': 'Optimize on battery',
    'power_restore': 'Restore previous mode',
    'power_applied': 'Power efficiency selected for battery use.',
    'power_restored': 'Previous battery power mode restored.',
    'power_already': 'The most efficient mode is already selected.',
    'power_changed':
        'The mode was changed outside Battery Checker. Nothing was overwritten.',
    'power_unsupported':
        'This PC does not expose battery power mode to the app. You can try Windows power settings above.',
    'power_storage_failed':
        'Nothing changed: the previous mode could not be saved.',
    'power_no_previous': 'There is no saved mode to restore.',
    'power_denied':
        'Windows did not apply the requested battery power mode. Check its power settings.',
    'power_unverified':
        'Windows accepted the request, but the app could not verify the selected mode. Check its power settings.',
    'insight_tab': 'Insights',
    'insight_local':
        'History stays on this PC and starts when you run this version.',
    'insight_charge_power': 'Battery charging power',
    'insight_discharge_power': 'Battery discharge power',
    'insight_charge': 'Charge history',
    'insight_day': '24 hours',
    'insight_week': '7 days',
    'insight_collecting':
        'Collecting readings. Keep Battery Checker running to build this chart.',
    'insight_charge_percent': 'Charge level',
    'insight_ac': 'Plugged into AC',
    'insight_gaps': 'Gaps are periods without readings.',
    'insight_capacity': 'Full-charge capacity',
    'insight_capacity_missing':
        'Not enough dated capacity readings in the Windows report.',
    'insight_background': 'Background monitoring',
    'insight_smart': 'Smart battery alerts',
    'insight_smart_help':
        'Alert for sustained unusual drain or repeated long periods plugged in at 90% or more.',
    'insight_tray_help':
        'To keep monitoring with the window closed, turn on Minimize to Tray in Alerts. Enable Start with Windows to resume at sign-in.',
    'insight_save_failed': 'Could not save your alert preference.',
    'insight_diagnostics': 'Windows diagnostics',
    'insight_diagnostics_help':
        'Generate reports on demand. Files are stored locally and may contain device details. SleepStudy requires a compatible PC.',
    'insight_battery_report': 'Battery report',
    'insight_sleep_report': 'SleepStudy (last 3 days)',
    'insight_report_ready': 'Report saved and opened.',
    'insight_open_failed':
        'Report saved. Open it manually using the path below.',
    'insight_sleep_unavailable':
        'Windows could not generate SleepStudy. This PC may not support it, or Windows may require administrator access.',
    'insight_unavailable': 'Windows diagnostics are not available here.',
    'insight_report_failed': 'Windows could not generate the report.',
    'insight_timeout': 'Windows did not finish generating the report in time.',
    'insight_drain': 'Battery draining faster than usual',
    'insight_drain_body':
        'Your battery has drained faster than your recent baseline for at least 15 minutes. Check battery usage by app or turn on Energy Saver.',
    'insight_high': 'Frequently plugged in with a high charge',
    'insight_high_body':
        'The battery stayed at 90% or above on AC for hours on several days. If you mostly work plugged in, check your manufacturer’s app (such as Lenovo Vantage) for a charge limit.',
    'care_usage_path':
        'In Windows: System → Power & battery → Battery usage → Usage by app.',
    'fullscreen_enter': 'Full screen (F11)',
    'fullscreen_exit': 'Exit full screen (Esc)',
    'fullscreen_failed':
        'Full screen did not open. You can still use the maximize button.',
    'care_plugged_high':
        'Above 80% on AC. If you mostly work plugged in, enable your PC’s charge limit or Smart Charging when supported.',
    'care_saver_on': 'Windows Energy Saver is on.',
    'care_saver_off': 'Windows Energy Saver is off.',
    'care_open_power': 'Windows power settings',
    'care_open_usage': 'Battery use by app',
    'care_reminder_explanation':
        'Reminders do not stop charging. An actual charge limit is set in your PC maker’s app or firmware.',
    'care_apply_alerts': 'Set 20% / 80% reminders',
    'care_alerts_active': '20% / 80% reminders enabled',
    'care_customize_alerts': 'Edit reminders',
    'care_alerts_saved':
        '20% / 80% reminders enabled. No charging limit was changed.',
    'care_save_failed':
        'Could not save all reminder settings. Check the Alerts tab.',
    'care_open_failed':
        'Could not open this page. In Windows, go to Settings → System → Power & battery.',
    'care_vendor_help':
        'On a Lenovo, open Lenovo Vantage → Power / Battery. Look for Conservation Mode or Battery Charge Threshold; availability depends on your model.',
    'care_lenovo_guide': 'Open Lenovo’s charge-limit guide',
    'care_plugged_not_charging': 'Plugged in · not charging',
    'care_on_battery': 'On battery power',
    'care_first_record': 'Oldest Windows capacity record',
    'care_history': 'Recent full-charge capacity readings',
    'care_history_explanation':
        'Windows history is for this PC. It may include earlier batteries and does not establish first use or manufacture.',
    'care_date_unavailable':
        'The battery driver did not provide a manufacture date. No capacity history was found in the Windows report.',
    'charge_target_reached': 'Charge target reached',
    'age_years_months': '{years} yr {months} mo.',
    'tip_wear':
        'If battery life no longer meets your needs, run your PC maker’s battery diagnostics before deciding on replacement.',
    'not_reported': 'Not reported',
    'capacity_wear': 'Capacity loss',
    'estimated_runtime': 'Time remaining (estimate)',
    'runtime_unplugged': 'Available on battery power',
    'runtime_value': '{h} h {m} min',
    'battery_age_section': 'Battery age',
    'manufactured': 'Manufactured',
    'manufacture_age': 'Time since manufacture',
    'age_months': '{months} mo.',
    'manufacture_explanation':
        'The date comes from the battery driver. It does not show when the battery was first used.',
    'battery_usage_tips': 'Battery care',
    'tip_low_current':
        'Below 20%? Plug in when convenient and use Energy Saver if you need more time.',
    'tip_desk':
        'Often plugged in? Use your PC’s Smart Charging or a manufacturer charge limit, if available.',
    'tip_discharging':
        'For everyday use, aim for roughly 20–80% when practical. The runtime estimate changes with workload.',
    'tip_heat': 'Avoid charging in high heat or with the vents covered.',
    'technical_details': 'Technical details',
    'app_name': 'Battery Checker',
    'battery': 'Battery',
    'alerts': 'Alerts',
    'settings': 'Settings',

    // Battery screen
    'battery_power': 'Battery Power',
    'charging': 'Charging',
    'discharging': 'Not Charging',
    'full': 'Fully Charged',
    'not_charging': 'Not Charging',
    'unknown': 'Unknown',

    // Health section
    'battery_health': 'Battery Health',
    'battery_details': 'Battery Details',
    'current_status': 'Current Status',
    'design_capacity': 'Design Capacity',
    'full_charge_capacity': 'Full Charge Capacity',
    'battery_name': 'Name',
    'manufacturer': 'Manufacturer',
    'serial_number': 'Serial Number',
    'chemistry': 'Chemistry',
    'cycle_count': 'Cycle Count',
    'charge_level': 'Charge Level',
    'charging_status': 'Charging Status',
    'health': 'Health',
    'refresh': 'Refresh',
    'desktop_title': 'PC power',
    'desktop_mains_note': 'Windows reports no system battery. These are read-only power diagnostics.',
    'desktop_ups_note': 'Windows detected a UPS. Its readings are separate from laptop battery health.',
    'desktop_plan': 'Active power plan',
    'desktop_sleep': 'Sleep states (Windows report)',
    'desktop_wake': 'Last wake source',
    'desktop_ups_charge': 'UPS charge',
    'desktop_ups_runtime': 'Estimated UPS runtime',
    'battery_stale': 'Showing the last successful reading.',
    'battery_last_read': 'Last reading: {when}',
    'battery_report_info': 'Health data from Windows battery report',

    // Alert screen
    'smart_alerts': 'Smart Alerts',
    'low_battery_alert': 'Low Battery Alert',
    'low_battery_desc': 'Notify when charge drops to {value}%',
    'full_charge_alert': 'Charge Target Reminder',
    'full_charge_desc': 'Notify when charge reaches {value}%',
    'alert_info':
        'Keeping your battery between 20% and 80% '
        'helps extend battery lifespan.',
    'low_threshold': 'Low',
    'high_threshold': 'Full',
    'system_tray': 'System Tray',
    'minimize_to_tray': 'Minimize to Tray',
    'minimize_to_tray_desc': 'Hide to system tray when closing',
    'start_with_windows': 'Start with Windows',
    'start_with_windows_desc': 'Launch automatically on startup',

    // Settings screen
    'general': 'General',
    'change_language': 'Language',
    'appearance': 'Appearance',
    'theme_light': 'Light',
    'theme_dark': 'Dark',
    'theme_system': 'System',
    'support': 'Support & Help',
    'visit_website': 'Visit Website',
    'donate': 'Support us',
    'legal': 'Legal',
    'privacy_policy': 'Privacy Policy',
    'about': 'About',
    'version': 'Version {version}',
    'developed_by': 'Developed by',
    'developer_name': '<e/dev> | @lotfi_bkmr',

    // Errors
    'error_title': 'Something went wrong',
    'error_battery': 'Could not retrieve battery information',
    'error_no_battery': 'No battery detected',
    'error_no_battery_desc':
        'This device does not appear to have a battery.\n'
        'Battery Checker requires a laptop battery to '
        'function.',
    'error_virtual_battery': 'Virtual Environment Detected',
    'error_virtual_battery_desc':
        'This device is running inside a virtual machine '
        '(e.g. Hyper-V, VMware).\n'
        'Accurate battery information is not available '
        'in virtual environments.',
    'error_report_failed': 'Failed to generate battery report',
    'retry': 'Retry',
    'check_again': 'Check Again',
    'exit_app': 'Exit App',

    // Notifications
    'low_battery_notification_title': 'Low Battery Warning',
    'low_battery_notification_body':
        'Battery is at {level}%. Please connect your '
        'charger.',
    'full_charge_notification_title': 'Battery Fully Charged',
    'full_charge_notification_body':
        'Battery is at {level}%. You can disconnect your '
        'charger.',

    // Tray
    'tray_show': 'Show',
    'tray_check': 'Check Battery',
    'tray_exit': 'Exit',

    // Health status
    'health_excellent': 'Battery is in excellent condition',
    'health_good': 'Battery is performing well',
    'health_moderate': 'Battery health is moderate',
    'health_warning': 'Battery replacement may be needed soon',
    'health_critical': 'Battery replacement recommended',

    // Updates
    'check_for_updates': 'Check for Updates',
    'update_available': 'Update Available',
    'update_new_version': 'Version {version} is ready to download',
    'update_download': 'Download',
    'update_up_to_date': 'You\'re up to date!',
    'update_up_to_date_desc': 'You are running the latest version.',
    'update_error': 'Could not check for updates',
    'update_error_desc':
        'Please check your internet connection '
        'and try again.',
    'update_checking': 'Checking for updates...',
  };

  static const Map<String, String> _ar = {
    'care_usage_path':
        'في ويندوز: النظام ← الطاقة والبطارية ← استخدام البطارية ← الاستخدام حسب التطبيق.',
    'fullscreen_enter': 'ملء الشاشة (F11)',
    'fullscreen_exit': 'الخروج من ملء الشاشة (Esc)',
    'fullscreen_failed': 'تعذّر فتح ملء الشاشة. يمكنك تكبير النافذة.',
    'care_plugged_high':
        'الشحن فوق 80٪ والجهاز متصل بالكهرباء. إذا كنت تستخدمه متصلاً غالباً، فعّل حد الشحن أو الشحن الذكي إن كان متاحاً.',
    'care_saver_on': 'وضع توفير الطاقة في ويندوز مفعّل.',
    'care_saver_off': 'وضع توفير الطاقة في ويندوز غير مفعّل.',
    'care_open_power': 'إعدادات الطاقة في ويندوز',
    'care_open_usage': 'استخدام البطارية حسب التطبيق',
    'care_reminder_explanation':
        'التنبيهات لا توقف الشحن. يُضبط حد الشحن الفعلي في تطبيق الشركة المصنّعة أو البرنامج الثابت.',
    'care_apply_alerts': 'تعيين تنبيهات 20٪ / 80٪',
    'care_alerts_active': 'تنبيهات 20٪ / 80٪ مفعّلة',
    'care_customize_alerts': 'تعديل التنبيهات',
    'care_alerts_saved': 'تم تفعيل تنبيهات 20٪ / 80٪ دون تغيير حد الشحن.',
    'care_save_failed': 'تعذّر حفظ كل إعدادات التنبيه. راجع تبويب التنبيهات.',
    'care_open_failed':
        'تعذّر فتح الصفحة. انتقل إلى الإعدادات ← النظام ← الطاقة والبطارية.',
    'care_vendor_help':
        'على أجهزة لينوفو، افتح Lenovo Vantage ثم الطاقة / البطارية. ابحث عن وضع المحافظة أو حد الشحن إن كان طرازك يدعمه.',
    'care_lenovo_guide': 'فتح دليل حد الشحن من لينوفو',
    'care_plugged_not_charging': 'متصل بالكهرباء · لا يشحن',
    'care_on_battery': 'يعمل على البطارية',
    'care_first_record': 'أقدم سجل للسعة في ويندوز',
    'care_history': 'القراءات الأخيرة لسعة الشحن الكامل',
    'care_history_explanation':
        'يخص السجل هذا الجهاز وقد يشمل بطاريات سابقة. ولا يحدد تاريخ التصنيع أو أول استخدام.',
    'care_date_unavailable':
        'لم يوفّر برنامج تشغيل البطارية تاريخ التصنيع ولم يُعثر على سجل للسعة في تقرير ويندوز.',
    'charge_target_reached': 'تم بلوغ هدف الشحن',
    'age_years_months': '{years} سنة و{months} شهر',
    'tip_wear':
        'إذا لم تعد مدة التشغيل كافية، شغّل تشخيص البطارية من الشركة المصنعة قبل التفكير في استبدالها.',
    'not_reported': 'غير متاح',
    'capacity_wear': 'فقدان السعة',
    'estimated_runtime': 'الوقت المتبقي (تقديري)',
    'runtime_unplugged': 'يتاح عند التشغيل بالبطارية',
    'runtime_value': '{h} س {m} د',
    'battery_age_section': 'عمر البطارية',
    'manufactured': 'تاريخ التصنيع',
    'manufacture_age': 'المدة منذ التصنيع',
    'age_months': '{months} شهر',
    'manufacture_explanation':
        'يبلغ برنامج تشغيل البطارية عن هذا التاريخ، وهو ليس تاريخ أول استخدام.',
    'battery_usage_tips': 'العناية بالبطارية',
    'tip_low_current':
        'إذا انخفض الشحن عن ٢٠٪، وصّل الشاحن عند الإمكان وفعّل توفير الطاقة عند الحاجة.',
    'tip_desk':
        'إذا كان الحاسوب موصولًا غالبًا، فعّل الشحن الذكي أو حد الشحن من الشركة المصنعة إن توفر.',
    'tip_discharging':
        'حافظ على شحن بين ٢٠٪ و٨٠٪ ما أمكن في الاستخدام اليومي. يتغير الوقت التقديري حسب الاستخدام.',
    'tip_heat': 'تجنب الشحن في الحرارة العالية أو عند تغطية فتحات التهوية.',
    'technical_details': 'التفاصيل التقنية',
    'app_name': 'فاحص البطارية',
    'battery': 'البطارية',
    'alerts': 'التنبيهات',
    'settings': 'الإعدادات',

    'battery_power': 'طاقة البطارية',
    'charging': 'يتم الشحن',
    'discharging': 'لا يتم الشحن',
    'full': 'مشحونة بالكامل',
    'not_charging': 'لا يتم الشحن',
    'unknown': 'غير معروف',

    'battery_health': 'صحة البطارية',
    'battery_details': 'تفاصيل البطارية',
    'current_status': 'الحالة الحالية',
    'design_capacity': 'السعة التصميمية',
    'full_charge_capacity': 'سعة الشحن الكامل',
    'battery_name': 'الاسم',
    'manufacturer': 'الشركة المصنعة',
    'serial_number': 'الرقم التسلسلي',
    'chemistry': 'نوع الكيمياء',
    'cycle_count': 'عدد الدورات',
    'charge_level': 'مستوى الشحن',
    'charging_status': 'حالة الشحن',
    'health': 'الصحة',
    'refresh': 'تحديث',
    'desktop_title': 'طاقة الكمبيوتر',
    'desktop_mains_note': 'لم يعثر ويندوز على بطارية للنظام. هذه البيانات للقراءة فقط.',
    'desktop_ups_note': 'اكتشف ويندوز وحدة طاقة احتياطية. تُعرض بياناتها بشكل منفصل.',
    'desktop_plan': 'خطة الطاقة النشطة',
    'desktop_sleep': 'حالات السكون (تقرير ويندوز)',
    'desktop_wake': 'مصدر الاستيقاظ الأخير',
    'desktop_ups_charge': 'شحن وحدة الطاقة الاحتياطية',
    'desktop_ups_runtime': 'الوقت المتبقي للطاقة الاحتياطية',
    'battery_stale': 'يتم عرض آخر قراءة ناجحة.',
    'battery_last_read': 'آخر قراءة: {when}',
    'battery_report_info': 'بيانات الصحة من تقرير بطارية ويندوز',

    'smart_alerts': 'التنبيهات الذكية',
    'low_battery_alert': 'تنبيه البطارية المنخفضة',
    'low_battery_desc': 'إشعار عندما ينخفض الشحن إلى {value}%',
    'full_charge_alert': 'تنبيه هدف الشحن',
    'full_charge_desc': 'إشعار عندما يصل الشحن إلى {value}%',
    'alert_info':
        'الحفاظ على البطارية بين 20% و80% يساعد على '
        'إطالة عمر البطارية.',
    'low_threshold': 'منخفض',
    'high_threshold': 'كامل',
    'system_tray': 'علبة النظام',
    'minimize_to_tray': 'تصغير إلى العلبة',
    'minimize_to_tray_desc': 'إخفاء إلى علبة النظام عند الإغلاق',
    'start_with_windows': 'البدء مع ويندوز',
    'start_with_windows_desc': 'تشغيل تلقائي عند بدء التشغيل',

    'general': 'عام',
    'change_language': 'اللغة',
    'appearance': 'المظهر',
    'theme_light': 'فاتح',
    'theme_dark': 'داكن',
    'theme_system': 'النظام',
    'support': 'المساعدة والدعم',
    'visit_website': 'زيارة الموقع',
    'donate': 'ادعمنا',
    'legal': 'قانوني',
    'privacy_policy': 'سياسة الخصوصية',
    'about': 'حول',
    'version': 'الإصدار {version}',
    'developed_by': 'تطوير بواسطة',
    'developer_name': '<e/dev> | @lotfi_bkmr',

    'error_title': 'حدث خطأ ما',
    'error_battery': 'تعذر الحصول على معلومات البطارية',
    'error_no_battery': 'لم يتم اكتشاف بطارية',
    'error_no_battery_desc':
        'يبدو أن هذا الجهاز لا يحتوي على بطارية.\n'
        'يتطلب فاحص البطارية بطارية لابتوب للعمل.',
    'error_virtual_battery': 'تم اكتشاف بيئة افتراضية',
    'error_virtual_battery_desc':
        'هذا الجهاز يعمل داخل بيئة افتراضية '
        '(مثل Hyper-V أو VMware).\n'
        'لا يمكن الوصول إلى معلومات البطارية الصحيحة '
        'في البيئات الافتراضية.',
    'error_report_failed': 'فشل في إنشاء تقرير البطارية',
    'retry': 'إعادة المحاولة',
    'check_again': 'تحقق مجدداً',
    'exit_app': 'إغلاق التطبيق',

    'low_battery_notification_title': 'تحذير بطارية منخفضة',
    'low_battery_notification_body':
        'البطارية عند {level}%. يرجى توصيل الشاحن.',
    'full_charge_notification_title': 'البطارية مشحونة بالكامل',
    'full_charge_notification_body': 'البطارية عند {level}%. يمكنك فصل الشاحن.',

    'tray_show': 'إظهار',
    'tray_check': 'فحص البطارية',
    'tray_exit': 'خروج',

    // Health status
    'health_excellent': 'البطارية في حالة ممتازة',
    'health_good': 'البطارية تعمل بشكل جيد',
    'health_moderate': 'صحة البطارية متوسطة',
    'health_warning': 'قد تحتاج البطارية للاستبدال قريباً',
    'health_critical': 'يُنصح باستبدال البطارية',

    // Updates
    'check_for_updates': 'التحقق من التحديثات',
    'update_available': 'يوجد تحديث جديد',
    'update_new_version': 'الإصدار {version} جاهز للتحميل',
    'update_download': 'تحميل',
    'update_up_to_date': 'التطبيق محدّث!',
    'update_up_to_date_desc': 'أنت تستخدم أحدث إصدار من التطبيق.',
    'update_error': 'تعذر التحقق من التحديثات',
    'update_error_desc': 'يرجى التحقق من اتصالك بالإنترنت والمحاولة مرة أخرى.',
    'update_checking': 'جارٍ التحقق من التحديثات...',
  };

  static const Map<String, String> _es = {
    'care_usage_path':
        'En Windows: Sistema → Energía y batería → Uso de batería → Uso por aplicación.',
    'fullscreen_enter': 'Pantalla completa (F11)',
    'fullscreen_exit': 'Salir de pantalla completa (Esc)',
    'fullscreen_failed':
        'No se pudo abrir la pantalla completa. Puedes maximizar la ventana.',
    'care_plugged_high':
        'Más del 80 % con el cargador conectado. Si normalmente usas el equipo enchufado, activa el límite de carga o la carga inteligente si está disponible.',
    'care_saver_on': 'El ahorro de energía de Windows está activado.',
    'care_saver_off': 'El ahorro de energía de Windows está desactivado.',
    'care_open_power': 'Configuración de energía',
    'care_open_usage': 'Uso de batería por aplicación',
    'care_reminder_explanation':
        'Los avisos no detienen la carga. El límite real se configura en la app o el firmware del fabricante.',
    'care_apply_alerts': 'Configurar avisos al 20 % / 80 %',
    'care_alerts_active': 'Avisos del 20 % / 80 % activados',
    'care_customize_alerts': 'Editar avisos',
    'care_alerts_saved':
        'Avisos del 20 % / 80 % activados. No se cambió ningún límite de carga.',
    'care_save_failed':
        'No se pudieron guardar todos los avisos. Revisa la pestaña Alertas.',
    'care_open_failed':
        'No se pudo abrir la página. Ve a Configuración → Sistema → Energía y batería.',
    'care_vendor_help':
        'En un Lenovo, abre Lenovo Vantage → Energía/Batería. Busca el modo de conservación o el umbral de carga si tu modelo lo admite.',
    'care_lenovo_guide': 'Abrir la guía de carga de Lenovo',
    'care_plugged_not_charging': 'Enchufado · sin cargar',
    'care_on_battery': 'En batería',
    'care_first_record': 'Registro de capacidad más antiguo',
    'care_history': 'Mediciones recientes de capacidad de carga completa',
    'care_history_explanation':
        'El historial corresponde a este PC. Puede incluir baterías anteriores y no indica la fecha de fabricación ni de primer uso.',
    'care_date_unavailable':
        'El controlador no facilitó una fecha de fabricación y el informe de Windows no contiene un historial de capacidad.',
    'charge_target_reached': 'Objetivo de carga alcanzado',
    'age_years_months': '{years} a {months} meses',
    'tip_wear':
        'Si la autonomía ya no te alcanza, usa el diagnóstico del fabricante antes de decidir si cambias la batería.',
    'not_reported': 'No disponible',
    'capacity_wear': 'Pérdida de capacidad',
    'estimated_runtime': 'Tiempo restante (estimado)',
    'runtime_unplugged': 'Disponible cuando funciona con batería',
    'runtime_value': '{h} h {m} min',
    'battery_age_section': 'Antigüedad de la batería',
    'manufactured': 'Fabricación',
    'manufacture_age': 'Tiempo desde la fabricación',
    'age_months': '{months} meses',
    'manufacture_explanation':
        'La fecha procede del controlador. No indica cuándo se usó la batería por primera vez.',
    'battery_usage_tips': 'Cuidado de la batería',
    'tip_low_current':
        '¿Menos del 20 %? Conecta el cargador cuando puedas y activa el ahorro de energía si lo necesitas.',
    'tip_desk':
        'Si sueles dejarlo enchufado, activa la carga inteligente o el límite del fabricante, si está disponible.',
    'tip_discharging':
        'En el uso diario procura mantener la carga entre el 20 % y el 80 % cuando sea posible. La estimación depende del uso.',
    'tip_heat': 'Evita cargar con calor excesivo o con las rejillas tapadas.',
    'technical_details': 'Detalles técnicos',
    'app_name': 'Battery Checker',
    'battery': 'Batería',
    'alerts': 'Alertas',
    'settings': 'Configuración',

    'battery_power': 'Energía de la Batería',
    'charging': 'Cargando',
    'discharging': 'Sin Cargar',
    'full': 'Completamente Cargada',
    'not_charging': 'Sin Cargar',
    'unknown': 'Desconocido',

    'battery_health': 'Salud de la Batería',
    'battery_details': 'Detalles de la Batería',
    'current_status': 'Estado Actual',
    'design_capacity': 'Capacidad de Diseño',
    'full_charge_capacity': 'Capacidad de Carga Completa',
    'battery_name': 'Nombre',
    'manufacturer': 'Fabricante',
    'serial_number': 'Número de Serie',
    'chemistry': 'Química',
    'cycle_count': 'Ciclos de Carga',
    'charge_level': 'Nivel de Carga',
    'charging_status': 'Estado de Carga',
    'health': 'Salud',
    'refresh': 'Actualizar',
    'desktop_title': 'Alimentación del PC',
    'desktop_mains_note': 'Windows no detecta una batería del sistema. El diagnóstico es de solo lectura.',
    'desktop_ups_note': 'Windows detectó un SAI. Sus lecturas se muestran por separado.',
    'desktop_plan': 'Plan de energía activo',
    'desktop_sleep': 'Estados de suspensión (informe de Windows)',
    'desktop_wake': 'Origen de la última reactivación',
    'desktop_ups_charge': 'Carga del SAI',
    'desktop_ups_runtime': 'Autonomía estimada del SAI',
    'battery_stale': 'Se muestra la última lectura correcta.',
    'battery_last_read': 'Última lectura: {when}',
    'battery_report_info':
        'Datos de salud del informe de batería '
        'de Windows',

    'smart_alerts': 'Alertas Inteligentes',
    'low_battery_alert': 'Alerta de Batería Baja',
    'low_battery_desc': 'Notificar cuando la carga baje a {value}%',
    'full_charge_alert': 'Aviso de objetivo de carga',
    'full_charge_desc': 'Notificar cuando la carga alcance {value}%',
    'alert_info':
        'Mantener la batería entre 20% y 80% ayuda a '
        'prolongar la vida útil.',
    'low_threshold': 'Bajo',
    'high_threshold': 'Lleno',
    'system_tray': 'Bandeja del Sistema',
    'minimize_to_tray': 'Minimizar a la Bandeja',
    'minimize_to_tray_desc': 'Ocultar a la bandeja al cerrar',
    'start_with_windows': 'Iniciar con Windows',
    'start_with_windows_desc': 'Iniciar automáticamente al encender',

    'general': 'General',
    'change_language': 'Idioma',
    'appearance': 'Apariencia',
    'theme_light': 'Claro',
    'theme_dark': 'Oscuro',
    'theme_system': 'Sistema',
    'support': 'Soporte y Ayuda',
    'visit_website': 'Visitar Sitio Web',
    'donate': 'Apóyanos',
    'legal': 'Legal',
    'privacy_policy': 'Política de Privacidad',
    'about': 'Acerca de',
    'version': 'Versión {version}',
    'developed_by': 'Desarrollado por',
    'developer_name': '<e/dev> | @lotfi_bkmr',

    'error_title': 'Algo salió mal',
    'error_battery': 'No se pudo obtener la información de la batería',
    'error_no_battery': 'No se detectó batería',
    'error_no_battery_desc':
        'Este dispositivo no parece tener batería.\n'
        'Battery Checker requiere una batería de '
        'portátil para funcionar.',
    'error_virtual_battery': 'Entorno Virtual Detectado',
    'error_virtual_battery_desc':
        'Este dispositivo se está ejecutando dentro de '
        'una máquina virtual (ej. Hyper-V, VMware).\n'
        'La información precisa de la batería no está '
        'disponible en entornos virtuales.',
    'error_report_failed': 'Error al generar el informe de batería',
    'retry': 'Reintentar',
    'check_again': 'Verificar de Nuevo',
    'exit_app': 'Cerrar Aplicación',

    'low_battery_notification_title': 'Advertencia de Batería Baja',
    'low_battery_notification_body':
        'La batería está al {level}%. Conecte su '
        'cargador.',
    'full_charge_notification_title': 'Batería Completamente Cargada',
    'full_charge_notification_body':
        'La batería está al {level}%. Puede desconectar '
        'su cargador.',

    'tray_show': 'Mostrar',
    'tray_check': 'Verificar Batería',
    'tray_exit': 'Salir',

    // Health status
    'health_excellent': 'La batería está en excelente estado',
    'health_good': 'La batería funciona bien',
    'health_moderate': 'La salud de la batería es moderada',
    'health_warning':
        'Es posible que sea necesario reemplazar '
        'la batería pronto',
    'health_critical': 'Se recomienda reemplazar la batería',

    // Updates
    'check_for_updates': 'Buscar Actualizaciones',
    'update_available': 'Actualización Disponible',
    'update_new_version': 'La versión {version} está lista para descargar',
    'update_download': 'Descargar',
    'update_up_to_date': '¡Estás actualizado!',
    'update_up_to_date_desc': 'Estás usando la última versión.',
    'update_error': 'No se pudo buscar actualizaciones',
    'update_error_desc':
        'Verifique su conexión a Internet e inténtelo de nuevo.',
    'update_checking': 'Buscando actualizaciones...',
  };
}
