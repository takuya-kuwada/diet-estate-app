import 'dart:async';
import 'package:flutter/material.dart';
import '../models/reminder_settings.dart';

class ReminderService {
  ReminderService._();

  static GlobalKey<ScaffoldMessengerState>? _messengerKey;
  static Timer? _timer;
  static final _notifiedKeys = <String>{};

  static void start(GlobalKey<ScaffoldMessengerState> key) {
    _messengerKey = key;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _check());
    _check();
  }

  static void stop() {
    _timer?.cancel();
    _timer = null;
  }

  static Future<void> _check() async {
    final messenger = _messengerKey?.currentState;
    if (messenger == null) return;

    final settings = await ReminderSettings.load();
    final now = DateTime.now();
    final todayKey = '${now.year}-${now.month}-${now.day}';

    final meals = [
      ('朝食', '🍳', settings.breakfast),
      ('昼食', '🍱', settings.lunch),
      ('夕食', '🍛', settings.dinner),
      ('間食', '🍎', settings.snack),
    ];

    for (final (label, emoji, item) in meals) {
      if (!item.enabled) continue;
      if (now.hour != item.hour || now.minute != item.minute) continue;

      final key = '$todayKey-$label';
      if (_notifiedKeys.contains(key)) continue;
      _notifiedKeys.add(key);

      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 6),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          backgroundColor: const Color(0xFF01579B),
          content: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$label の時間です！',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      '食事を記録して目標に近づこう 🎯',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  static void clearTodayKeys() {
    _notifiedKeys.clear();
  }
}
