import 'package:shared_preferences/shared_preferences.dart';

class UserSettings {
  static const _keyNickname = 'nickname';
  static const _keyGender = 'gender';
  static const _keyAge = 'age';
  static const _keyHeight = 'height';
  static const _keyWeight = 'weight';
  static const _keyTargetCalories = 'targetCalories';
  static const _keyTargetWeight = 'targetWeight';

  final String nickname;
  final String gender;
  final int? age;
  final double? height;
  final double? weight;
  final int targetCalories;
  final double? targetWeight;

  const UserSettings({
    this.nickname = '',
    this.gender = '',
    this.age,
    this.height,
    this.weight,
    this.targetCalories = 2000,
    this.targetWeight,
  });

  static Future<UserSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    return UserSettings(
      nickname: prefs.getString(_keyNickname) ?? '',
      gender: prefs.getString(_keyGender) ?? '',
      age: prefs.getInt(_keyAge),
      height: prefs.getDouble(_keyHeight),
      weight: prefs.getDouble(_keyWeight),
      targetCalories: prefs.getInt(_keyTargetCalories) ?? 2000,
      targetWeight: prefs.getDouble(_keyTargetWeight),
    );
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    if (nickname.isNotEmpty) {
      await prefs.setString(_keyNickname, nickname);
    } else {
      await prefs.remove(_keyNickname);
    }
    if (gender.isNotEmpty) {
      await prefs.setString(_keyGender, gender);
    } else {
      await prefs.remove(_keyGender);
    }
    if (age != null) {
      await prefs.setInt(_keyAge, age!);
    } else {
      await prefs.remove(_keyAge);
    }
    if (height != null) {
      await prefs.setDouble(_keyHeight, height!);
    } else {
      await prefs.remove(_keyHeight);
    }
    if (weight != null) {
      await prefs.setDouble(_keyWeight, weight!);
    } else {
      await prefs.remove(_keyWeight);
    }
    await prefs.setInt(_keyTargetCalories, targetCalories);
    if (targetWeight != null) {
      await prefs.setDouble(_keyTargetWeight, targetWeight!);
    } else {
      await prefs.remove(_keyTargetWeight);
    }
  }
}
