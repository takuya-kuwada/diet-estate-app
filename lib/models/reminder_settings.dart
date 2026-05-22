import 'package:shared_preferences/shared_preferences.dart';

class ReminderItem {
  final bool enabled;
  final int hour;
  final int minute;

  const ReminderItem({
    required this.enabled,
    required this.hour,
    required this.minute,
  });

  ReminderItem copyWith({bool? enabled, int? hour, int? minute}) => ReminderItem(
        enabled: enabled ?? this.enabled,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
      );

  String get timeLabel =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

class ReminderSettings {
  final ReminderItem breakfast;
  final ReminderItem lunch;
  final ReminderItem dinner;
  final ReminderItem snack;

  const ReminderSettings({
    this.breakfast =
        const ReminderItem(enabled: false, hour: 7, minute: 30),
    this.lunch =
        const ReminderItem(enabled: false, hour: 12, minute: 0),
    this.dinner =
        const ReminderItem(enabled: false, hour: 19, minute: 0),
    this.snack =
        const ReminderItem(enabled: false, hour: 15, minute: 0),
  });

  static Future<ReminderSettings> load() async {
    final p = await SharedPreferences.getInstance();
    return ReminderSettings(
      breakfast: ReminderItem(
        enabled: p.getBool('rem_bf_enabled') ?? false,
        hour: p.getInt('rem_bf_hour') ?? 7,
        minute: p.getInt('rem_bf_min') ?? 30,
      ),
      lunch: ReminderItem(
        enabled: p.getBool('rem_ln_enabled') ?? false,
        hour: p.getInt('rem_ln_hour') ?? 12,
        minute: p.getInt('rem_ln_min') ?? 0,
      ),
      dinner: ReminderItem(
        enabled: p.getBool('rem_dn_enabled') ?? false,
        hour: p.getInt('rem_dn_hour') ?? 19,
        minute: p.getInt('rem_dn_min') ?? 0,
      ),
      snack: ReminderItem(
        enabled: p.getBool('rem_sn_enabled') ?? false,
        hour: p.getInt('rem_sn_hour') ?? 15,
        minute: p.getInt('rem_sn_min') ?? 0,
      ),
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('rem_bf_enabled', breakfast.enabled);
    await p.setInt('rem_bf_hour', breakfast.hour);
    await p.setInt('rem_bf_min', breakfast.minute);
    await p.setBool('rem_ln_enabled', lunch.enabled);
    await p.setInt('rem_ln_hour', lunch.hour);
    await p.setInt('rem_ln_min', lunch.minute);
    await p.setBool('rem_dn_enabled', dinner.enabled);
    await p.setInt('rem_dn_hour', dinner.hour);
    await p.setInt('rem_dn_min', dinner.minute);
    await p.setBool('rem_sn_enabled', snack.enabled);
    await p.setInt('rem_sn_hour', snack.hour);
    await p.setInt('rem_sn_min', snack.minute);
  }
}
