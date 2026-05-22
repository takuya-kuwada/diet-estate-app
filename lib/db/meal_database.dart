import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class MealDatabase {
  MealDatabase._();

  static Database? _db;

  static bool get isSupported => true;

  // ── sqflite（iOS / Android）────────────────────

  static Future<Database> get _database async {
    _db ??= await _open();
    return _db!;
  }

  static Future<Database> _open() async {
    final dbPath = await getDatabasesPath();
    return openDatabase(
      p.join(dbPath, 'meals.db'),
      version: 1,
      onCreate: (db, _) => db.execute('''
        CREATE TABLE meals (
          id       INTEGER PRIMARY KEY AUTOINCREMENT,
          date     TEXT    NOT NULL,
          timing   TEXT    NOT NULL,
          name     TEXT    NOT NULL,
          calories INTEGER NOT NULL
        )
      '''),
    );
  }

  // ── Web（shared_preferences）──────────────────

  static const _webIdKey = 'meals_next_id';

  static Future<int> _nextWebId() async {
    final prefs = await SharedPreferences.getInstance();
    final id = (prefs.getInt(_webIdKey) ?? 0) + 1;
    await prefs.setInt(_webIdKey, id);
    return id;
  }

  // ── 共通 API ──────────────────────────────────

  static Future<List<Map<String, dynamic>>> getByDate(String date) async {
    if (!kIsWeb) {
      final db = await _database;
      return db.query(
        'meals',
        where: 'date = ?',
        whereArgs: [date],
        orderBy: 'id ASC',
      );
    }
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('meals_$date');
    if (raw == null) return [];
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  static Future<int> insert(
    String date,
    String timing,
    String name,
    int calories,
  ) async {
    if (!kIsWeb) {
      final db = await _database;
      return db.insert('meals', {
        'date': date,
        'timing': timing,
        'name': name,
        'calories': calories,
      });
    }
    final prefs = await SharedPreferences.getInstance();
    final id = await _nextWebId();
    final existing = await getByDate(date);
    existing.add({
      'id': id,
      'date': date,
      'timing': timing,
      'name': name,
      'calories': calories,
    });
    await prefs.setString('meals_$date', jsonEncode(existing));
    await prefs.setString('meal_id_date_$id', date);
    return id;
  }

  static Future<void> delete(int id) async {
    if (!kIsWeb) {
      final db = await _database;
      await db.delete('meals', where: 'id = ?', whereArgs: [id]);
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final date = prefs.getString('meal_id_date_$id');
    if (date == null) return;
    final meals = await getByDate(date);
    meals.removeWhere((m) => m['id'] == id);
    await prefs.setString('meals_$date', jsonEncode(meals));
    await prefs.remove('meal_id_date_$id');
  }

  static Future<Map<String, int>> getCalorieHistory(int days) async {
    final today = DateTime.now();
    final result = <String, int>{};
    for (int i = days - 1; i >= 0; i--) {
      final d = today.subtract(Duration(days: i));
      final key =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      result[key] = 0;
    }
    if (!kIsWeb) {
      final db = await _database;
      final rows = await db.rawQuery(
        'SELECT date, SUM(calories) as total FROM meals WHERE date >= ? GROUP BY date',
        [result.keys.first],
      );
      for (final row in rows) {
        final date = row['date'] as String;
        if (result.containsKey(date)) {
          result[date] = (row['total'] as int?) ?? 0;
        }
      }
    } else {
      for (final date in result.keys.toList()) {
        final meals = await getByDate(date);
        result[date] =
            meals.fold(0, (sum, m) => sum + (m['calories'] as int));
      }
    }
    return result;
  }
}
