import 'package:shared_preferences/shared_preferences.dart';

/// Lightweight wrapper around SharedPreferences for user profile and
/// settings — all data stays on-device, nothing is sent anywhere.
class PrefsService {
  PrefsService._();
  static final PrefsService instance = PrefsService._();

  static const _keyName = 'zehnai_user_name';
  static const _keyStudyReminders = 'zehnai_notif_study';
  static const _keyPlannerReminders = 'zehnai_notif_planner';
  static const _keyProductUpdates = 'zehnai_notif_updates';
  static const _keyModulePrefix = 'zehnai_module_enabled_';

  Future<String> getName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyName) ?? 'Student';
  }

  Future<void> setName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyName, name.trim().isEmpty ? 'Student' : name.trim());
  }

  Future<bool> getStudyReminders() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyStudyReminders) ?? true;
  }

  Future<void> setStudyReminders(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyStudyReminders, v);
  }

  Future<bool> getPlannerReminders() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyPlannerReminders) ?? true;
  }

  Future<void> setPlannerReminders(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyPlannerReminders, v);
  }

  Future<bool> getProductUpdates() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyProductUpdates) ?? false;
  }

  Future<void> setProductUpdates(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyProductUpdates, v);
  }

  /// Per-module visibility toggle (Study, Career, Coding, Planner, General).
  Future<bool> isModuleEnabled(String moduleKey) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_keyModulePrefix$moduleKey') ?? true;
  }

  Future<void> setModuleEnabled(String moduleKey, bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_keyModulePrefix$moduleKey', v);
  }
}
