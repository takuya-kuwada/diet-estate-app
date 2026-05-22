import 'dart:convert';
import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../db/meal_database.dart';
import '../models/user_settings.dart';

class MealScreen extends StatefulWidget {
  const MealScreen({super.key});

  @override
  State<MealScreen> createState() => _MealScreenState();
}

class _MealScreenState extends State<MealScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime _selectedDate = () {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }();

  Map<String, List<_MealEntry>> _meals = {
    '朝食': [],
    '昼食': [],
    '夕食': [],
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadMeals();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Future<void> _loadMeals() async {
    if (!MealDatabase.isSupported) return;
    final rows = await MealDatabase.getByDate(_dateKey(_selectedDate));
    final newMeals = {
      '朝食': <_MealEntry>[],
      '昼食': <_MealEntry>[],
      '夕食': <_MealEntry>[],
    };
    for (final row in rows) {
      final timing = row['timing'] as String;
      if (newMeals.containsKey(timing)) {
        newMeals[timing]!.add(_MealEntry.fromMap(row));
      }
    }
    if (mounted) setState(() => _meals = newMeals);
  }

  void _shiftDate(int days) {
    final next = _selectedDate.add(Duration(days: days));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final nextDay = DateTime(next.year, next.month, next.day);
    if (nextDay.isAfter(today)) return;
    setState(() {
      _selectedDate = nextDay;
      _meals = {'朝食': [], '昼食': [], '夕食': []};
    });
    _loadMeals();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        _meals = {'朝食': [], '昼食': [], '夕食': []};
      });
      _loadMeals();
    }
  }

  int get _totalCalories =>
      _meals.values.expand((list) => list).fold(0, (sum, e) => sum + e.calories);

  void _addMeal(String timing) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AddMealSheet(
        timing: timing,
        onAdd: (entries) async {
          if (MealDatabase.isSupported) {
            for (final entry in entries) {
              await MealDatabase.insert(
                _dateKey(_selectedDate),
                timing,
                entry.name,
                entry.calories,
              );
            }
            await _loadMeals();
          } else {
            setState(() {
              for (final entry in entries) {
                _meals[timing]!.add(entry);
              }
            });
          }
        },
      ),
    );
  }

  Future<void> _deleteMeal(_MealEntry entry) async {
    if (MealDatabase.isSupported && entry.id != null) {
      await MealDatabase.delete(entry.id!);
      await _loadMeals();
    } else {
      setState(() {
        for (final list in _meals.values) {
          list.remove(entry);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF87CEEB), Color(0xFF4FC3F7), Color(0xFFE0F7FA)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios,
                          color: Color(0xFF01579B)),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Text(
                      '🥗 周辺施設×食事管理',
                      style: GoogleFonts.mPlusRounded1c(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF01579B),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: const Color(0xFF01579B),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: const Color(0xFF01579B),
                  labelStyle: GoogleFonts.mPlusRounded1c(
                      fontWeight: FontWeight.w700, fontSize: 13),
                  unselectedLabelStyle:
                      GoogleFonts.mPlusRounded1c(fontSize: 13),
                  dividerColor: Colors.transparent,
                  tabs: const [
                    Tab(text: '食事記録'),
                    Tab(text: '周辺施設'),
                    Tab(text: 'グラフ'),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _MealTab(
                      meals: _meals,
                      totalCalories: _totalCalories,
                      selectedDate: _selectedDate,
                      isDbSupported: MealDatabase.isSupported,
                      onAdd: _addMeal,
                      onDelete: _deleteMeal,
                      onDateShift: _shiftDate,
                      onPickDate: _pickDate,
                    ),
                    const _ShopsTab(),
                    const _GraphTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── 食事エントリー ──────────────────────────────

class _MealEntry {
  final int? id;
  final String name;
  final int calories;

  _MealEntry({this.id, required this.name, required this.calories});

  factory _MealEntry.fromMap(Map<String, dynamic> map) => _MealEntry(
        id: map['id'] as int?,
        name: map['name'] as String,
        calories: map['calories'] as int,
      );
}

// ── 日付ナビゲーター ──────────────────────────

class _DateNavigator extends StatelessWidget {
  final DateTime selectedDate;
  final bool isDbSupported;
  final void Function(int) onShift;
  final VoidCallback onPick;

  const _DateNavigator({
    required this.selectedDate,
    required this.isDbSupported,
    required this.onShift,
    required this.onPick,
  });

  bool get _isToday {
    final now = DateTime.now();
    return selectedDate.year == now.year &&
        selectedDate.month == now.month &&
        selectedDate.day == now.day;
  }

  String get _label {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sel = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
    final diff = today.difference(sel).inDays;
    const weekdays = ['月', '火', '水', '木', '金', '土', '日'];
    final wd = weekdays[selectedDate.weekday - 1];
    if (diff == 0) return '今日（${selectedDate.month}/${selectedDate.day}）';
    if (diff == 1) return '昨日（${selectedDate.month}/${selectedDate.day}）';
    return '${selectedDate.month}/${selectedDate.day}（$wd）';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left, color: Color(0xFF01579B)),
            onPressed: () => onShift(-1),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            constraints: const BoxConstraints(),
          ),
          Expanded(
            child: GestureDetector(
              onTap: onPick,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.calendar_today,
                      size: 14, color: Color(0xFF4FC3F7)),
                  const SizedBox(width: 6),
                  Text(
                    _label,
                    style: GoogleFonts.mPlusRounded1c(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF01579B),
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.chevron_right,
              color: _isToday
                  ? Colors.grey.withValues(alpha: 0.3)
                  : const Color(0xFF01579B),
            ),
            onPressed: _isToday ? null : () => onShift(1),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}

// ── 食事記録タブ ────────────────────────────────

class _MealTab extends StatelessWidget {
  final Map<String, List<_MealEntry>> meals;
  final int totalCalories;
  final DateTime selectedDate;
  final bool isDbSupported;
  final void Function(String) onAdd;
  final void Function(_MealEntry) onDelete;
  final void Function(int) onDateShift;
  final VoidCallback onPickDate;

  const _MealTab({
    required this.meals,
    required this.totalCalories,
    required this.selectedDate,
    required this.isDbSupported,
    required this.onAdd,
    required this.onDelete,
    required this.onDateShift,
    required this.onPickDate,
  });

  Color get _calorieColor {
    if (totalCalories <= 1800) return const Color(0xFF4CAF50);
    if (totalCalories <= 2200) return const Color(0xFFFF9800);
    return const Color(0xFFF44336);
  }

  String get _calorieLabel {
    final now = DateTime.now();
    final isToday = selectedDate.year == now.year &&
        selectedDate.month == now.month &&
        selectedDate.day == now.day;
    return isToday ? '今日の合計カロリー' : '${selectedDate.month}/${selectedDate.day}の合計カロリー';
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DateNavigator(
            selectedDate: selectedDate,
            isDbSupported: isDbSupported,
            onShift: onDateShift,
            onPick: onPickDate,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.cyan.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('🔥', style: TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Column(
                  children: [
                    Text(
                      _calorieLabel,
                      style: GoogleFonts.mPlusRounded1c(
                        fontSize: 13,
                        color: const Color(0xFF0277BD),
                      ),
                    ),
                    Text(
                      '$totalCalories kcal',
                      style: GoogleFonts.mPlusRounded1c(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: _calorieColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          ...['朝食', '昼食', '夕食'].map((timing) {
            final emoji =
                timing == '朝食' ? '🌅' : timing == '昼食' ? '☀️' : '🌙';
            final entries = meals[timing]!;
            final subtotal = entries.fold(0, (s, e) => s + e.calories);
            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.cyan.withValues(alpha: 0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        Text(emoji, style: const TextStyle(fontSize: 22)),
                        const SizedBox(width: 8),
                        Text(
                          timing,
                          style: GoogleFonts.mPlusRounded1c(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF01579B),
                          ),
                        ),
                        const Spacer(),
                        if (subtotal > 0)
                          Text(
                            '$subtotal kcal',
                            style: GoogleFonts.mPlusRounded1c(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF4FC3F7),
                            ),
                          ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => onAdd(timing),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Color(0xFF01579B),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.add,
                                color: Colors.white, size: 18),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (entries.isNotEmpty)
                    ...entries.map((entry) => Padding(
                          padding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: Row(
                            children: [
                              const SizedBox(width: 30),
                              Expanded(
                                child: Text(
                                  entry.name,
                                  style: GoogleFonts.mPlusRounded1c(
                                    fontSize: 14,
                                    color: const Color(0xFF0277BD),
                                  ),
                                ),
                              ),
                              Text(
                                '${entry.calories} kcal',
                                style: GoogleFonts.mPlusRounded1c(
                                  fontSize: 13,
                                  color: Colors.grey,
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => onDelete(entry),
                                child: const Icon(Icons.close,
                                    size: 16, color: Colors.grey),
                              ),
                            ],
                          ),
                        ))
                  else
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Text(
                        'まだ記録がありません',
                        style: GoogleFonts.mPlusRounded1c(
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ── 食事追加ダイアログ ──────────────────────────

class _AddMealSheet extends StatefulWidget {
  final String timing;
  final void Function(List<_MealEntry>) onAdd;

  const _AddMealSheet({required this.timing, required this.onAdd});

  @override
  State<_AddMealSheet> createState() => _AddMealSheetState();
}

class _AddMealSheetState extends State<_AddMealSheet> {
  final _nameController = TextEditingController();
  final _calController = TextEditingController();
  List<MapEntry<String, int>> _suggestions = [];
  final List<_MealEntry> _pending = [];

  static const _foodDb = <String, int>{
    // 主食
    'ご飯（茶碗1杯）': 234,
    'ご飯（大盛り）': 330,
    'おにぎり（梅）': 170,
    'おにぎり（鮭）': 185,
    'おにぎり（ツナマヨ）': 210,
    'おにぎり（昆布）': 165,
    '食パン（1枚）': 158,
    '食パン（2枚）': 316,
    'クロワッサン': 210,
    'ロールパン': 95,
    'バゲット（1切れ）': 80,
    'うどん': 270,
    'かけうどん': 250,
    'ざるそば': 290,
    'ラーメン': 450,
    '塩ラーメン': 400,
    'みそラーメン': 480,
    '冷やし中華': 480,
    'パスタ（ミートソース）': 500,
    'パスタ（ナポリタン）': 460,
    'パスタ（カルボナーラ）': 600,
    'チャーハン': 550,
    'そうめん': 300,
    'お好み焼き': 450,
    'たこ焼き（6個）': 300,
    // 丼・定食
    'カレーライス': 700,
    '牛丼': 650,
    '牛丼（大盛り）': 820,
    '親子丼': 580,
    '天丼': 700,
    'かつ丼': 750,
    '海鮮丼': 500,
    'マグロ丼': 450,
    '焼肉定食': 750,
    '生姜焼き定食': 680,
    '唐揚げ定食': 750,
    'さばの味噌煮定食': 600,
    // おかず
    '卵（1個）': 76,
    '目玉焼き': 100,
    'スクランブルエッグ': 140,
    'ゆで卵': 80,
    '納豆': 100,
    '豆腐（1/2丁）': 80,
    '冷奴': 80,
    '味噌汁': 35,
    'けんちん汁': 80,
    '焼き魚（鮭）': 200,
    '焼き魚（さば）': 220,
    '刺身（まぐろ5切れ）': 100,
    '唐揚げ（3個）': 300,
    '唐揚げ（5個）': 500,
    '豚カツ': 400,
    'ハンバーグ': 300,
    '餃子（5個）': 280,
    '餃子（10個）': 560,
    '春巻き（2本）': 260,
    'シュウマイ（4個）': 200,
    '焼き鳥（1本）': 60,
    '焼き鳥（5本）': 300,
    'から揚げ棒': 150,
    'コロッケ': 180,
    'メンチカツ': 250,
    'アジフライ': 220,
    'エビフライ（2本）': 180,
    '肉じゃが': 200,
    'ひじきの煮物': 60,
    'ほうれん草のおひたし': 30,
    // 軽食・コンビニ
    'ハンバーガー': 420,
    'チーズバーガー': 460,
    'フィレオフィッシュ': 380,
    'ビッグマック': 540,
    'サンドイッチ': 300,
    'ホットドッグ': 310,
    'ピザ（1切れ）': 250,
    '寿司（1貫）': 50,
    '寿司（10貫）': 500,
    '惣菜パン（1個）': 280,
    'カップ麺': 350,
    'カップ焼きそば': 480,
    'コンビニ弁当': 700,
    'おでん（1品）': 50,
    'ゆで卵（コンビニ）': 80,
    // サラダ・野菜
    'サラダ（グリーン）': 20,
    'サラダ（シーザー）': 150,
    'コールスロー': 80,
    'ポテトサラダ': 120,
    'ブロッコリー（1房）': 15,
    'トマト（1個）': 35,
    'きゅうり（1本）': 14,
    'にんじん（1/2本）': 30,
    // フルーツ
    'バナナ': 86,
    'りんご': 54,
    'みかん': 35,
    'いちご（5粒）': 35,
    'ぶどう（1房）': 90,
    'キウイ': 53,
    'スイカ（1切れ）': 60,
    'メロン（1切れ）': 70,
    // 乳製品・飲料
    '牛乳（200ml）': 122,
    '豆乳（200ml）': 90,
    'ヨーグルト': 62,
    'ヨーグルト（加糖）': 90,
    'チーズ（1枚）': 65,
    'コーヒー（無糖）': 4,
    'カフェラテ': 120,
    'カフェオレ': 100,
    'オレンジジュース（200ml）': 84,
    'コーラ（350ml）': 140,
    'スポーツドリンク（500ml）': 125,
    '緑茶（無糖）': 0,
    'ほうじ茶': 0,
    'エナジードリンク（250ml）': 115,
    // スナック・スイーツ
    'ポテトチップス（1袋）': 350,
    'チョコレート（1枚）': 250,
    'チョコレート（板チョコ1枚）': 270,
    'アイスクリーム': 200,
    'ハーゲンダッツ': 270,
    'ケーキ（1切れ）': 350,
    'ショートケーキ': 320,
    'プリン': 130,
    'どら焼き': 200,
    '大福': 170,
    'せんべい（5枚）': 180,
    'おかき（1袋）': 200,
    'グミ（1袋）': 200,
    'ポッキー（1箱）': 230,
    // ファストフード・サイド
    'フライドポテト（M）': 410,
    'フライドポテト（L）': 510,
    'ナゲット（5個）': 270,
    'チキンバーガー': 480,
    // お酒
    'ビール（350ml）': 140,
    'ビール（500ml）': 200,
    '日本酒（1合）': 185,
    'ワイン（グラス1杯）': 80,
    'チューハイ（350ml）': 150,
    'ハイボール': 90,
    // その他
    '梅干し': 10,
    '漬物': 20,
    'のり佃煮': 40,
  };

  void _onNameChanged(String value) {
    if (value.isEmpty) {
      setState(() => _suggestions = []);
      return;
    }
    final filtered =
        _foodDb.entries.where((e) => e.key.contains(value)).take(5).toList();
    setState(() => _suggestions = filtered);
  }

  void _selectSuggestion(MapEntry<String, int> entry) {
    _nameController.text = entry.key;
    _calController.text = entry.value.toString();
    setState(() => _suggestions = []);
  }

  void _addToPending() {
    final name = _nameController.text.trim();
    final cal = int.tryParse(_calController.text) ?? 0;
    if (name.isEmpty || cal <= 0) return;
    setState(() {
      _pending.add(_MealEntry(name: name, calories: cal));
      _nameController.clear();
      _calController.clear();
      _suggestions = [];
    });
  }

  int get _pendingTotal => _pending.fold(0, (s, e) => s + e.calories);

  @override
  void dispose() {
    _nameController.dispose();
    _calController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${widget.timing}を追加',
            style: GoogleFonts.mPlusRounded1c(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF01579B),
            ),
          ),
          const SizedBox(height: 14),

          // 食事名入力
          TextField(
            controller: _nameController,
            onChanged: _onNameChanged,
            autofocus: true,
            decoration: InputDecoration(
              labelText: '食事名（例：ご飯、唐揚げ）',
              labelStyle:
                  GoogleFonts.mPlusRounded1c(color: const Color(0xFF4FC3F7)),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF01579B)),
              ),
            ),
            style: GoogleFonts.mPlusRounded1c(color: const Color(0xFF01579B)),
          ),

          // サジェスト
          if (_suggestions.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                border: Border.all(
                    color: const Color(0xFF4FC3F7).withValues(alpha: 0.4)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _suggestions
                    .map((e) => InkWell(
                          onTap: () => _selectSuggestion(e),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    e.key,
                                    style: GoogleFonts.mPlusRounded1c(
                                      fontSize: 14,
                                      color: const Color(0xFF01579B),
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE0F7FA),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${e.value} kcal',
                                    style: GoogleFonts.mPlusRounded1c(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF0277BD),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ),
          ],

          const SizedBox(height: 10),

          // カロリー入力 ＋ リストに追加ボタン
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _calController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'カロリー（kcal）',
                    labelStyle: GoogleFonts.mPlusRounded1c(
                        color: const Color(0xFF4FC3F7)),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF01579B)),
                    ),
                  ),
                  style:
                      GoogleFonts.mPlusRounded1c(color: const Color(0xFF01579B)),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: _addToPending,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4FC3F7),
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                icon: const Icon(Icons.add, size: 18),
                label: Text('追加',
                    style: GoogleFonts.mPlusRounded1c(
                        fontWeight: FontWeight.w700, fontSize: 13)),
              ),
            ],
          ),

          // 追加リスト
          if (_pending.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  'リスト（${_pending.length}件）',
                  style: GoogleFonts.mPlusRounded1c(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0277BD),
                  ),
                ),
                const Spacer(),
                Text(
                  '合計 $_pendingTotal kcal',
                  style: GoogleFonts.mPlusRounded1c(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF01579B),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF0F9FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: const Color(0xFF4FC3F7).withValues(alpha: 0.3)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _pending.asMap().entries.map((e) {
                  return Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            e.value.name,
                            style: GoogleFonts.mPlusRounded1c(
                              fontSize: 13,
                              color: const Color(0xFF01579B),
                            ),
                          ),
                        ),
                        Text(
                          '${e.value.calories} kcal',
                          style: GoogleFonts.mPlusRounded1c(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () =>
                              setState(() => _pending.removeAt(e.key)),
                          child: const Icon(Icons.close,
                              size: 16, color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],

          const SizedBox(height: 18),

          // キャンセル・保存ボタン
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Color(0xFF4FC3F7)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text('キャンセル',
                      style: GoogleFonts.mPlusRounded1c(
                          color: const Color(0xFF0277BD))),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _pending.isEmpty
                      ? null
                      : () {
                          widget.onAdd(List.unmodifiable(_pending));
                          Navigator.pop(context);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF01579B),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        const Color(0xFF01579B).withValues(alpha: 0.3),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    _pending.isEmpty
                        ? '保存'
                        : '${_pending.length}件を保存',
                    style: GoogleFonts.mPlusRounded1c(
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── 周辺施設タブ ────────────────────────────────

class _ShopItem {
  final String name;
  final String category;
  final String emoji;
  final int walkMinutes;

  const _ShopItem({
    required this.name,
    required this.category,
    required this.emoji,
    required this.walkMinutes,
  });
}

class _ShopsTab extends StatefulWidget {
  const _ShopsTab();

  @override
  State<_ShopsTab> createState() => _ShopsTabState();
}

class _ShopsTabState extends State<_ShopsTab> {
  final _controller = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;
  String _searchedArea = '';
  List<_ShopItem> _groceries = [];
  List<_ShopItem> _restaurants = [];

  static const _radius = 800;
  static const _overpassUrl = 'https://overpass-api.de/api/interpreter';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<List<double>?> _geocode(String address) async {
    final url = Uri.parse(
      'https://nominatim.openstreetmap.org/search'
      '?q=${Uri.encodeComponent(address)}'
      '&format=json&limit=1&accept-language=ja&countrycodes=jp',
    );
    final res =
        await http.get(url, headers: {'User-Agent': 'DietEstateApp/1.0'});
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as List;
      if (data.isNotEmpty) {
        return [
          double.parse(data[0]['lat'] as String),
          double.parse(data[0]['lon'] as String),
        ];
      }
    }
    return null;
  }

  int _walkMin(double baseLat, double baseLng, double lat, double lng) {
    final dlat = (lat - baseLat) * 111000;
    final dlng = (lng - baseLng) * 111000 * cos(baseLat * pi / 180);
    final dist = sqrt(dlat * dlat + dlng * dlng);
    return max(1, (dist / 80).ceil());
  }

  Future<List<_ShopItem>> _fetchShops(
    double baseLat,
    double baseLng,
    List<String> queries,
    String Function(Map<String, dynamic>) categorizer,
    String Function(Map<String, dynamic>) emojifier,
  ) async {
    final around = '(around:$_radius,$baseLat,$baseLng)';
    final lines = queries.map((q) => '  $q$around;').join('\n');
    final q = '[out:json][timeout:15];\n(\n$lines\n);\nout center tags;';

    final res =
        await http.post(Uri.parse(_overpassUrl), body: {'data': q});
    if (res.statusCode != 200) return [];

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final elements = data['elements'] as List;

    final items = <_ShopItem>[];
    final seen = <String>{};

    for (final el in elements) {
      final tags = (el['tags'] as Map?)?.cast<String, dynamic>() ?? {};
      final name = tags['name'] as String?;
      if (name == null || name.isEmpty || !seen.add(name)) continue;

      double? lat, lng;
      if (el['type'] == 'node') {
        lat = (el['lat'] as num?)?.toDouble();
        lng = (el['lon'] as num?)?.toDouble();
      } else {
        final center = (el['center'] as Map?)?.cast<String, dynamic>();
        lat = (center?['lat'] as num?)?.toDouble();
        lng = (center?['lon'] as num?)?.toDouble();
      }
      if (lat == null || lng == null) continue;

      items.add(_ShopItem(
        name: name,
        category: categorizer(tags),
        emoji: emojifier(tags),
        walkMinutes: _walkMin(baseLat, baseLng, lat, lng),
      ));
    }

    items.sort((a, b) => a.walkMinutes.compareTo(b.walkMinutes));
    return items;
  }

  Future<void> _search() async {
    final area = _controller.text.trim();
    if (area.isEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final latLng = await _geocode(area);
      if (latLng == null) {
        setState(() {
          _errorMessage =
              '「$area」の位置情報が見つかりませんでした。\n別のキーワードで試してみてください。';
          _isLoading = false;
        });
        return;
      }

      final lat = latLng[0];
      final lng = latLng[1];

      final results = await Future.wait([
        _fetchShops(
          lat,
          lng,
          [
            'node["shop"="supermarket"]',
            'way["shop"="supermarket"]',
            'node["shop"="convenience"]',
            'way["shop"="convenience"]',
            'node["shop"="grocery"]',
            'node["shop"="greengrocer"]',
          ],
          (tags) {
            final shop = tags['shop'] as String? ?? '';
            if (shop == 'supermarket') return 'スーパー';
            if (shop == 'convenience') return 'コンビニ';
            return '食料品店';
          },
          (tags) {
            final shop = tags['shop'] as String? ?? '';
            if (shop == 'convenience') return '🏪';
            return '🛒';
          },
        ),
        _fetchShops(
          lat,
          lng,
          [
            'node["amenity"="restaurant"]',
            'way["amenity"="restaurant"]',
            'node["amenity"="cafe"]',
            'node["amenity"="fast_food"]',
          ],
          (tags) {
            final amenity = tags['amenity'] as String? ?? '';
            final cuisine = tags['cuisine'] as String? ?? '';
            if (amenity == 'cafe') return 'カフェ';
            if (amenity == 'fast_food') return 'ファストフード';
            if (cuisine.isNotEmpty) return '$cuisine料理';
            return 'レストラン';
          },
          (tags) {
            final amenity = tags['amenity'] as String? ?? '';
            if (amenity == 'cafe') return '☕';
            if (amenity == 'fast_food') return '🍔';
            return '🍽️';
          },
        ),
      ]);

      setState(() {
        _groceries = results[0];
        _restaurants = results[1];
        _searchedArea = area;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'データの取得に失敗しました。\nインターネット接続を確認してください。';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasResult = _searchedArea.isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.cyan.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: TextField(
              controller: _controller,
              style: GoogleFonts.mPlusRounded1c(
                fontSize: 15,
                color: const Color(0xFF01579B),
              ),
              decoration: InputDecoration(
                hintText: '例：渋谷区、横浜市中区...',
                hintStyle: GoogleFonts.mPlusRounded1c(color: Colors.grey),
                prefixIcon:
                    const Icon(Icons.location_on, color: Color(0xFF4FC3F7)),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(16),
              ),
              onSubmitted: (_) => _search(),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _isLoading ? null : _search,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF01579B),
              foregroundColor: Colors.white,
              disabledBackgroundColor:
                  const Color(0xFF01579B).withValues(alpha: 0.5),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              elevation: 4,
            ),
            child: _isLoading
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : Text(
                    '近くのお店を検索 🔍',
                    style: GoogleFonts.mPlusRounded1c(
                        fontSize: 15, fontWeight: FontWeight.w700),
                  ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBEE),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _errorMessage!,
                style: GoogleFonts.mPlusRounded1c(
                    fontSize: 13, color: const Color(0xFFC62828)),
                textAlign: TextAlign.center,
              ),
            ),
          ],
          if (hasResult) ...[
            const SizedBox(height: 24),
            _ShopSection(
              title: '🛒 スーパー・コンビニ',
              items: _groceries,
              emptyText: 'この周辺にスーパー・コンビニが見つかりませんでした',
            ),
            const SizedBox(height: 20),
            _ShopSection(
              title: '🍽️ 飲食店・カフェ',
              items: _restaurants,
              emptyText: 'この周辺に飲食店が見つかりませんでした',
            ),
            const SizedBox(height: 8),
            Text(
              '※ 半径800m以内のOSMデータをもとに表示',
              style:
                  GoogleFonts.mPlusRounded1c(fontSize: 11, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

class _ShopSection extends StatelessWidget {
  final String title;
  final List<_ShopItem> items;
  final String emptyText;

  const _ShopSection({
    required this.title,
    required this.items,
    required this.emptyText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.mPlusRounded1c(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF01579B),
          ),
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              emptyText,
              style:
                  GoogleFonts.mPlusRounded1c(fontSize: 13, color: Colors.grey),
            ),
          )
        else
          ...items.take(8).map((shop) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.cyan.withValues(alpha: 0.15),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Text(shop.emoji, style: const TextStyle(fontSize: 26)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            shop.name,
                            style: GoogleFonts.mPlusRounded1c(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF01579B),
                            ),
                          ),
                          Text(
                            shop.category,
                            style: GoogleFonts.mPlusRounded1c(
                                fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F7FA),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '🚶 ${shop.walkMinutes}分',
                        style: GoogleFonts.mPlusRounded1c(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF0277BD),
                        ),
                      ),
                    ),
                  ],
                ),
              )),
      ],
    );
  }
}

// ── グラフタブ ────────────────────────────────────

class _GraphTab extends StatefulWidget {
  const _GraphTab();

  @override
  State<_GraphTab> createState() => _GraphTabState();
}

class _GraphTabState extends State<_GraphTab> {
  Map<String, int> _history = {};
  bool _isLoading = true;
  String _period = '週';
  int _targetCalories = 2000;

  int get _days => _period == '週' ? 7 : _period == '月' ? 30 : 365;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      MealDatabase.getCalorieHistory(_days),
      UserSettings.load(),
    ]);
    final data = results[0] as Map<String, int>;
    final settings = results[1] as UserSettings;
    if (mounted) {
      setState(() {
        _history = data;
        _targetCalories = settings.targetCalories;
        _isLoading = false;
      });
    }
  }

  Color _barColor(double cal) {
    if (cal == 0) return Colors.grey.withValues(alpha: 0.25);
    if (cal <= 1800) return const Color(0xFF4CAF50);
    if (cal <= 2200) return const Color(0xFFFF9800);
    return const Color(0xFFF44336);
  }

  // グラフ用データ: (ラベル, カロリー) のリスト
  List<(String, double)> get _chartData {
    if (_period != '年') {
      return _history.entries.map((e) {
        final p = e.key.split('-');
        return ('${p[1]}/${p[2]}', e.value.toDouble());
      }).toList();
    }
    // 年表示: 月ごとの平均日カロリー（12ヶ月分）
    final monthMap = <String, List<int>>{};
    for (final e in _history.entries) {
      if (e.value == 0) continue;
      final monthKey = e.key.substring(0, 7);
      monthMap.putIfAbsent(monthKey, () => []).add(e.value);
    }
    final today = DateTime.now();
    final result = <(String, double)>[];
    for (int i = 11; i >= 0; i--) {
      int year = today.year;
      int month = today.month - i;
      while (month <= 0) {
        month += 12;
        year--;
      }
      final key = '$year-${month.toString().padLeft(2, '0')}';
      final vals = monthMap[key] ?? [];
      final avg = vals.isEmpty
          ? 0.0
          : vals.fold(0, (a, b) => a + b) / vals.length;
      result.add(('$month月', avg));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final data = _chartData;
    final nonZero = data.map((e) => e.$2).where((v) => v > 0).toList();
    final avgCal = nonZero.isEmpty
        ? 0
        : (nonZero.reduce((a, b) => a + b) / nonZero.length).round();
    final maxCal = nonZero.isEmpty ? 0 : nonZero.reduce(max).round();
    final maxY =
        (max(maxCal.toDouble(), _targetCalories.toDouble() + 400) + 200)
            .toDouble();
    final unit = _period == '年' ? 'kcal/日' : 'kcal';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 期間切り替えボタン
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: ['週', '月', '年'].map((p) {
              final selected = _period == p;
              return GestureDetector(
                onTap: () {
                  _period = p;
                  _load();
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFF01579B)
                        : Colors.white.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    p,
                    style: GoogleFonts.mPlusRounded1c(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? Colors.white
                          : const Color(0xFF01579B),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // サマリーカード
          Container(
            padding:
                const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                    color: Colors.cyan.withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 3)),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _SummaryItem(
                    label: '平均',
                    value: '$avgCal',
                    unit: unit,
                    color: const Color(0xFF4FC3F7)),
                Container(
                    width: 1,
                    height: 40,
                    color: Colors.grey.withValues(alpha: 0.2)),
                _SummaryItem(
                    label: '最多',
                    value: '$maxCal',
                    unit: unit,
                    color: const Color(0xFFF44336)),
                Container(
                    width: 1,
                    height: 40,
                    color: Colors.grey.withValues(alpha: 0.2)),
                _SummaryItem(
                    label: '目標',
                    value: '$_targetCalories',
                    unit: 'kcal',
                    color: const Color(0xFF4CAF50)),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // グラフ
          Container(
            padding: const EdgeInsets.fromLTRB(8, 20, 16, 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                    color: Colors.cyan.withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 3)),
              ],
            ),
            child: _isLoading
                ? const SizedBox(
                    height: 200,
                    child: Center(child: CircularProgressIndicator()),
                  )
                : SizedBox(
                    height: 220,
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: maxY,
                        barTouchData: BarTouchData(
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipColor: (_) =>
                                const Color(0xFF01579B),
                            getTooltipItem: (group, gi, rod, ri) {
                              final idx = group.x;
                              if (idx >= data.length) return null;
                              final label = data[idx].$1;
                              final cal = rod.toY.round();
                              final suffix = _period == '年'
                                  ? 'kcal/日（平均）'
                                  : 'kcal';
                              return BarTooltipItem(
                                '$label\n$cal $suffix',
                                GoogleFonts.mPlusRounded1c(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              );
                            },
                          ),
                        ),
                        titlesData: FlTitlesData(
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 28,
                              getTitlesWidget: (value, meta) {
                                final idx = value.toInt();
                                if (idx < 0 || idx >= data.length) {
                                  return const SizedBox();
                                }
                                final show = _period == '週' ||
                                    _period == '年' ||
                                    idx % 5 == 0;
                                if (!show) return const SizedBox();
                                return Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    data[idx].$1,
                                    style: GoogleFonts.mPlusRounded1c(
                                      fontSize: 10,
                                      color: const Color(0xFF0277BD),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 44,
                              interval: 500,
                              getTitlesWidget: (value, meta) {
                                if (value == 0) return const SizedBox();
                                return Text(
                                  '${value.toInt()}',
                                  style: GoogleFonts.mPlusRounded1c(
                                    fontSize: 10,
                                    color: Colors.grey,
                                  ),
                                );
                              },
                            ),
                          ),
                          topTitles: const AxisTitles(
                              sideTitles:
                                  SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(
                              sideTitles:
                                  SideTitles(showTitles: false)),
                        ),
                        gridData: FlGridData(
                          show: true,
                          horizontalInterval: 500,
                          getDrawingHorizontalLine: (value) => FlLine(
                            color: Colors.grey.withValues(alpha: 0.15),
                            strokeWidth: 1,
                          ),
                          drawVerticalLine: false,
                        ),
                        extraLinesData: ExtraLinesData(
                          horizontalLines: [
                            HorizontalLine(
                              y: _targetCalories.toDouble(),
                              color: Colors.orange.withValues(alpha: 0.8),
                              strokeWidth: 1.5,
                              dashArray: [6, 4],
                              label: HorizontalLineLabel(
                                show: true,
                                labelResolver: (_) =>
                                    '目標 $_targetCalories',
                                style: GoogleFonts.mPlusRounded1c(
                                  fontSize: 10,
                                  color: Colors.orange,
                                  fontWeight: FontWeight.w700,
                                ),
                                alignment: Alignment.topRight,
                              ),
                            ),
                          ],
                        ),
                        barGroups: List.generate(data.length, (i) {
                          final cal = data[i].$2;
                          final barWidth = _period == '週'
                              ? 22.0
                              : _period == '月'
                                  ? 8.0
                                  : 18.0;
                          return BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: cal,
                                color: _barColor(cal),
                                width: barWidth,
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6)),
                              ),
                            ],
                          );
                        }),
                        borderData: FlBorderData(show: false),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          if (_period == '年')
            Center(
              child: Text(
                '※ 年表示は月ごとの平均日カロリー',
                style: GoogleFonts.mPlusRounded1c(
                    fontSize: 11, color: Colors.grey),
              ),
            ),
          const SizedBox(height: 8),

          // 凡例
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Legend(
                  color: const Color(0xFF4CAF50), label: '〜1800 kcal'),
              const SizedBox(width: 16),
              _Legend(
                  color: const Color(0xFFFF9800), label: '〜2200 kcal'),
              const SizedBox(width: 16),
              _Legend(
                  color: const Color(0xFFF44336), label: '2200+ kcal'),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final Color color;

  const _SummaryItem({
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.mPlusRounded1c(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.mPlusRounded1c(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        Text(
          unit,
          style: GoogleFonts.mPlusRounded1c(fontSize: 11, color: Colors.grey),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: GoogleFonts.mPlusRounded1c(fontSize: 11, color: Colors.grey),
        ),
      ],
    );
  }
}
