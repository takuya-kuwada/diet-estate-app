import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:health/health.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_settings.dart';

class TrackerScreen extends StatefulWidget {
  const TrackerScreen({super.key});

  @override
  State<TrackerScreen> createState() => _TrackerScreenState();
}

class _TrackerScreenState extends State<TrackerScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final _beforeValues = {'体重': '', '歩数': '', '睡眠': ''};
  final _afterValues = {'体重': '', '歩数': '', '睡眠': ''};

  bool _isLoadingHealth = false;
  String? _healthMessage;

  static const _items = [
    {'key': '体重', 'icon': '⚖️', 'unit': 'kg', 'good': 'down'},
    {'key': '歩数', 'icon': '👣', 'unit': '歩/日', 'good': 'up'},
    {'key': '睡眠', 'icon': '🌙', 'unit': '時間', 'good': 'up'},
  ];

  bool get _isHealthKitAvailable =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadTrackerData();
    if (_isHealthKitAvailable) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await Health().configure();
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadTrackerData() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _beforeValues['体重'] = prefs.getString('tracker_before_体重') ?? '';
        _beforeValues['歩数'] = prefs.getString('tracker_before_歩数') ?? '';
        _beforeValues['睡眠'] = prefs.getString('tracker_before_睡眠') ?? '';
        _afterValues['体重'] = prefs.getString('tracker_after_体重') ?? '';
        _afterValues['歩数'] = prefs.getString('tracker_after_歩数') ?? '';
        _afterValues['睡眠'] = prefs.getString('tracker_after_睡眠') ?? '';
      });
    }
  }

  Future<void> _saveTrackerValue(
      String phase, String key, String val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('tracker_${phase}_$key', val);
  }

  Future<void> _fetchFromHealthKit() async {
    if (!_isHealthKitAvailable) return;
    setState(() {
      _isLoadingHealth = true;
      _healthMessage = null;
    });
    try {
      final types = [HealthDataType.STEPS, HealthDataType.SLEEP_ASLEEP];
      final permissions = types.map((_) => HealthDataAccess.READ).toList();
      final authorized =
          await Health().requestAuthorization(types, permissions: permissions);
      if (!authorized) {
        setState(() => _healthMessage = '❌ アクセスが許可されませんでした');
        return;
      }
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final steps = await Health().getTotalStepsInInterval(startOfDay, now);
      final sleepStart =
          DateTime(now.year, now.month, now.day - 1, 18, 0);
      final sleepEnd = DateTime(now.year, now.month, now.day, 12, 0);
      final sleepData = await Health().getHealthDataFromTypes(
        startTime: sleepStart,
        endTime: sleepEnd,
        types: [HealthDataType.SLEEP_ASLEEP],
      );
      double totalSleepHours = sleepData.fold(0.0, (sum, point) {
        return sum +
            point.dateTo.difference(point.dateFrom).inMinutes / 60.0;
      });
      setState(() {
        if (steps != null && steps > 0) {
          _afterValues['歩数'] = steps.toString();
        }
        if (totalSleepHours > 0) {
          _afterValues['睡眠'] = totalSleepHours.toStringAsFixed(1);
        }
        _healthMessage = '✅ HealthKit からデータを取得しました！';
      });
    } catch (e) {
      setState(() => _healthMessage = '❌ データの取得に失敗しました');
    } finally {
      setState(() => _isLoadingHealth = false);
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios,
                          color: Color(0xFF01579B)),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Text(
                      '🏃 生活習慣トラッカー',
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
                margin:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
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
                      fontWeight: FontWeight.w700, fontSize: 12),
                  unselectedLabelStyle:
                      GoogleFonts.mPlusRounded1c(fontSize: 12),
                  dividerColor: Colors.transparent,
                  tabs: const [
                    Tab(text: '引越し前'),
                    Tab(text: '引越し後'),
                    Tab(text: '比較'),
                    Tab(text: '体重記録'),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _RecordTab(
                      label: '引越し前',
                      emoji: '🏠',
                      values: _beforeValues,
                      items: _items,
                      onChanged: (key, val) {
                        setState(() => _beforeValues[key] = val);
                        _saveTrackerValue('before', key, val);
                      },
                    ),
                    _RecordTab(
                      label: '引越し後',
                      emoji: '🏡',
                      values: _afterValues,
                      items: _items,
                      onChanged: (key, val) {
                        setState(() => _afterValues[key] = val);
                        _saveTrackerValue('after', key, val);
                      },
                      onFetchHealth:
                          _isHealthKitAvailable ? _fetchFromHealthKit : null,
                      isLoadingHealth: _isLoadingHealth,
                      healthMessage: _healthMessage,
                    ),
                    _CompareTab(
                      items: _items,
                      beforeValues: _beforeValues,
                      afterValues: _afterValues,
                    ),
                    const _WeightTab(),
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

// ── 体重記録タブ ──────────────────────────────────

class _WeightTab extends StatefulWidget {
  const _WeightTab();

  @override
  State<_WeightTab> createState() => _WeightTabState();
}

class _WeightTabState extends State<_WeightTab> {
  final _controller = TextEditingController();
  Map<String, double> _history = {};
  double? _targetWeight;
  bool _isLoading = true;

  static String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      SharedPreferences.getInstance(),
      UserSettings.load(),
    ]);
    final prefs = results[0] as SharedPreferences;
    final settings = results[1] as UserSettings;

    final today = DateTime.now();
    final history = <String, double>{};
    for (int i = 29; i >= 0; i--) {
      final d = today.subtract(Duration(days: i));
      final key = _dateKey(d);
      final val = prefs.getDouble('weight_$key');
      if (val != null) history[key] = val;
    }
    final todayKey = _dateKey(today);
    if (history.containsKey(todayKey)) {
      _controller.text = history[todayKey].toString();
    }
    if (mounted) {
      setState(() {
        _history = history;
        _targetWeight = settings.targetWeight;
        _isLoading = false;
      });
    }
  }

  Future<void> _save() async {
    final weight = double.tryParse(_controller.text);
    if (weight == null || weight <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    final key = _dateKey(DateTime.now());
    await prefs.setDouble('weight_$key', weight);
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ 体重を記録しました（$weight kg）',
            style: GoogleFonts.mPlusRounded1c(fontWeight: FontWeight.w700),
          ),
          backgroundColor: const Color(0xFF01579B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final today = DateTime.now();
    final allDates = List.generate(30, (i) {
      final d = today.subtract(Duration(days: 29 - i));
      return _dateKey(d);
    });

    final spots = <FlSpot>[];
    for (int i = 0; i < allDates.length; i++) {
      if (_history.containsKey(allDates[i])) {
        spots.add(FlSpot(i.toDouble(), _history[allDates[i]]!));
      }
    }

    final weights = _history.values.toList();
    final firstWeight = weights.isNotEmpty ? weights.first : null;
    final latestWeight = weights.isNotEmpty ? weights.last : null;
    final diff = (firstWeight != null && latestWeight != null)
        ? latestWeight - firstWeight
        : null;

    final minY = spots.isEmpty
        ? 50.0
        : (spots.map((s) => s.y).reduce(min) - 3).floorToDouble();
    final maxY = spots.isEmpty
        ? 100.0
        : (spots.map((s) => s.y).reduce(max) + 3).ceilToDouble();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 今日の体重入力
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.cyan.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '⚖️ 今日の体重',
                  style: GoogleFonts.mPlusRounded1c(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF01579B),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        style: GoogleFonts.mPlusRounded1c(
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF01579B),
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: '0.0',
                          hintStyle: GoogleFonts.mPlusRounded1c(
                              color: Colors.grey, fontSize: 40),
                          suffixText: 'kg',
                          suffixStyle: GoogleFonts.mPlusRounded1c(
                            fontSize: 18,
                            color: const Color(0xFF4FC3F7),
                          ),
                        ),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF01579B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(
                        '記録',
                        style: GoogleFonts.mPlusRounded1c(
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // サマリー
          if (latestWeight != null)
            Container(
              padding: const EdgeInsets.symmetric(
                  vertical: 16, horizontal: 20),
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
                  if (firstWeight != null &&
                      firstWeight != latestWeight) ...[
                    _WeightStat('記録開始', firstWeight, 'kg'),
                    Container(
                        width: 1,
                        height: 40,
                        color: Colors.grey.withValues(alpha: 0.2)),
                  ],
                  _WeightStat('現在', latestWeight, 'kg'),
                  if (_targetWeight != null) ...[
                    Container(
                        width: 1,
                        height: 40,
                        color: Colors.grey.withValues(alpha: 0.2)),
                    _WeightStat('目標', _targetWeight!, 'kg'),
                  ],
                  if (diff != null && diff != 0) ...[
                    Container(
                        width: 1,
                        height: 40,
                        color: Colors.grey.withValues(alpha: 0.2)),
                    _WeightStat(
                      '変化',
                      diff,
                      'kg',
                      showSign: true,
                      isGood: diff < 0,
                    ),
                  ],
                ],
              ),
            ),

          const SizedBox(height: 16),

          // 目標まであと
          if (_targetWeight != null && latestWeight != null)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: (latestWeight <= _targetWeight!)
                    ? const Color(0xFF4CAF50).withValues(alpha: 0.12)
                    : const Color(0xFF4FC3F7).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                latestWeight <= _targetWeight!
                    ? '🎉 目標体重を達成しています！'
                    : '🎯 目標まであと ${(latestWeight - _targetWeight!).toStringAsFixed(1)} kg',
                style: GoogleFonts.mPlusRounded1c(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: latestWeight <= _targetWeight!
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFF0277BD),
                ),
                textAlign: TextAlign.center,
              ),
            ),

          const SizedBox(height: 16),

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
            child: spots.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      '体重を記録するとグラフが表示されます',
                      style: GoogleFonts.mPlusRounded1c(
                          fontSize: 13, color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                  )
                : SizedBox(
                    height: 200,
                    child: LineChart(
                      LineChartData(
                        minY: minY,
                        maxY: maxY,
                        lineBarsData: [
                          LineChartBarData(
                            spots: spots,
                            isCurved: true,
                            color: const Color(0xFF01579B),
                            barWidth: 2.5,
                            dotData: FlDotData(
                              show: true,
                              getDotPainter: (p, q, r, s) =>
                                  FlDotCirclePainter(
                                radius: 4,
                                color: const Color(0xFF01579B),
                                strokeWidth: 2,
                                strokeColor: Colors.white,
                              ),
                            ),
                            belowBarData: BarAreaData(
                              show: true,
                              color: const Color(0xFF01579B)
                                  .withValues(alpha: 0.08),
                            ),
                          ),
                        ],
                        extraLinesData: _targetWeight != null
                            ? ExtraLinesData(
                                horizontalLines: [
                                  HorizontalLine(
                                    y: _targetWeight!,
                                    color:
                                        Colors.orange.withValues(alpha: 0.8),
                                    strokeWidth: 1.5,
                                    dashArray: [6, 4],
                                    label: HorizontalLineLabel(
                                      show: true,
                                      labelResolver: (_) =>
                                          '目標 ${_targetWeight}kg',
                                      style: GoogleFonts.mPlusRounded1c(
                                        fontSize: 10,
                                        color: Colors.orange,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      alignment: Alignment.topRight,
                                    ),
                                  ),
                                ],
                              )
                            : ExtraLinesData(),
                        titlesData: FlTitlesData(
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 24,
                              getTitlesWidget: (value, meta) {
                                final idx = value.toInt();
                                if (idx < 0 || idx >= allDates.length) {
                                  return const SizedBox();
                                }
                                if (!_history
                                    .containsKey(allDates[idx])) {
                                  return const SizedBox();
                                }
                                final parts = allDates[idx].split('-');
                                return Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    '${parts[1]}/${parts[2]}',
                                    style: GoogleFonts.mPlusRounded1c(
                                        fontSize: 9,
                                        color: const Color(0xFF0277BD)),
                                  ),
                                );
                              },
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 44,
                              getTitlesWidget: (value, meta) => Text(
                                value.toStringAsFixed(1),
                                style: GoogleFonts.mPlusRounded1c(
                                    fontSize: 10, color: Colors.grey),
                              ),
                            ),
                          ),
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                        ),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (value) => FlLine(
                            color: Colors.grey.withValues(alpha: 0.15),
                            strokeWidth: 1,
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 8),
          Text(
            '※ 過去30日間の体重推移',
            style:
                GoogleFonts.mPlusRounded1c(fontSize: 11, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _WeightStat extends StatelessWidget {
  final String label;
  final double value;
  final String unit;
  final bool showSign;
  final bool? isGood;

  const _WeightStat(this.label, this.value, this.unit,
      {this.showSign = false, this.isGood});

  @override
  Widget build(BuildContext context) {
    Color color = const Color(0xFF01579B);
    if (showSign && isGood != null) {
      color = isGood! ? const Color(0xFF4CAF50) : const Color(0xFFF44336);
    }
    final text = showSign
        ? '${value >= 0 ? '+' : ''}${value.toStringAsFixed(1)}'
        : value.toStringAsFixed(1);
    return Column(
      children: [
        Text(label,
            style: GoogleFonts.mPlusRounded1c(
                fontSize: 11, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(text,
            style: GoogleFonts.mPlusRounded1c(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: color)),
        Text(unit,
            style: GoogleFonts.mPlusRounded1c(
                fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}

// ── 引越し前後記録タブ ───────────────────────────

class _RecordTab extends StatelessWidget {
  final String label;
  final String emoji;
  final Map<String, String> values;
  final List<Map<String, String>> items;
  final void Function(String key, String val) onChanged;
  final VoidCallback? onFetchHealth;
  final bool isLoadingHealth;
  final String? healthMessage;

  const _RecordTab({
    required this.label,
    required this.emoji,
    required this.values,
    required this.items,
    required this.onChanged,
    this.onFetchHealth,
    this.isLoadingHealth = false,
    this.healthMessage,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$emoji $labelの記録',
            style: GoogleFonts.mPlusRounded1c(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF01579B),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          if (onFetchHealth != null) ...[
            _HealthKitCard(
              onFetch: onFetchHealth!,
              isLoading: isLoadingHealth,
              message: healthMessage,
            ),
            const SizedBox(height: 8),
          ],
          ...items.map((item) => _InputCard(
                icon: item['icon']!,
                label: item['key']!,
                unit: item['unit']!,
                value: values[item['key']] ?? '',
                onChanged: (val) => onChanged(item['key']!, val),
              )),
        ],
      ),
    );
  }
}

class _HealthKitCard extends StatelessWidget {
  final VoidCallback onFetch;
  final bool isLoading;
  final String? message;

  const _HealthKitCard({
    required this.onFetch,
    required this.isLoading,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFFF3B30).withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.pink.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF3B30).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(
                  child: Text('❤️', style: TextStyle(fontSize: 18)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Apple HealthKit 連携',
                      style: GoogleFonts.mPlusRounded1c(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF01579B),
                      ),
                    ),
                    Text(
                      '今日の歩数・昨晩の睡眠を自動取得',
                      style: GoogleFonts.mPlusRounded1c(
                        fontSize: 11,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 36,
                child: ElevatedButton(
                  onPressed: isLoading ? null : onFetch,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF3B30),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    elevation: 0,
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text('取得',
                          style: GoogleFonts.mPlusRounded1c(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(
              message!,
              style: GoogleFonts.mPlusRounded1c(
                fontSize: 12,
                color: message!.startsWith('✅')
                    ? const Color(0xFF2E7D32)
                    : const Color(0xFFC62828),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InputCard extends StatefulWidget {
  final String icon;
  final String label;
  final String unit;
  final String value;
  final ValueChanged<String> onChanged;

  const _InputCard({
    required this.icon,
    required this.label,
    required this.unit,
    required this.value,
    required this.onChanged,
  });

  @override
  State<_InputCard> createState() => _InputCardState();
}

class _InputCardState extends State<_InputCard> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(_InputCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value &&
        _controller.text != widget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.cyan.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(widget.icon, style: const TextStyle(fontSize: 32)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.label,
                  style: GoogleFonts.mPlusRounded1c(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF01579B),
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _controller,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: GoogleFonts.mPlusRounded1c(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0277BD),
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    hintText: '0',
                    hintStyle: GoogleFonts.mPlusRounded1c(
                        color: Colors.grey, fontSize: 22),
                    suffixText: widget.unit,
                    suffixStyle: GoogleFonts.mPlusRounded1c(
                      fontSize: 14,
                      color: const Color(0xFF4FC3F7),
                    ),
                  ),
                  onChanged: widget.onChanged,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── 比較タブ ─────────────────────────────────────

class _CompareTab extends StatelessWidget {
  final List<Map<String, String>> items;
  final Map<String, String> beforeValues;
  final Map<String, String> afterValues;

  const _CompareTab({
    required this.items,
    required this.beforeValues,
    required this.afterValues,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '引越し前後の変化',
            style: GoogleFonts.mPlusRounded1c(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF01579B),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ...items.map((item) {
            final key = item['key']!;
            final before =
                double.tryParse(beforeValues[key] ?? '') ?? 0;
            final after = double.tryParse(afterValues[key] ?? '') ?? 0;
            final diff = after - before;
            final goodDir = item['good']!;
            final isGood = (goodDir == 'down' && diff < 0) ||
                (goodDir == 'up' && diff > 0);
            final diffText = diff == 0
                ? '変化なし'
                : '${diff > 0 ? '+' : ''}${diff.toStringAsFixed(1)} ${item['unit']}';

            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.88),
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
                  Row(
                    children: [
                      Text(item['icon']!,
                          style: const TextStyle(fontSize: 28)),
                      const SizedBox(width: 12),
                      Text(
                        key,
                        style: GoogleFonts.mPlusRounded1c(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF01579B),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: diff == 0
                              ? Colors.grey.withValues(alpha: 0.2)
                              : isGood
                                  ? const Color(0xFF4CAF50)
                                      .withValues(alpha: 0.15)
                                  : const Color(0xFFF44336)
                                      .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          diff == 0
                              ? '－'
                              : isGood
                                  ? '✨ 改善'
                                  : '⚠️ 悪化',
                          style: GoogleFonts.mPlusRounded1c(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: diff == 0
                                ? Colors.grey
                                : isGood
                                    ? const Color(0xFF2E7D32)
                                    : const Color(0xFFC62828),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _ValueChip(
                          label: '引越し前',
                          value:
                              '${before.toStringAsFixed(1)} ${item['unit']}'),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Icon(Icons.arrow_forward,
                            color: Color(0xFF4FC3F7), size: 20),
                      ),
                      _ValueChip(
                          label: '引越し後',
                          value:
                              '${after.toStringAsFixed(1)} ${item['unit']}'),
                      const Spacer(),
                      Text(
                        diffText,
                        style: GoogleFonts.mPlusRounded1c(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: diff == 0
                              ? Colors.grey
                              : isGood
                                  ? const Color(0xFF2E7D32)
                                  : const Color(0xFFC62828),
                        ),
                      ),
                    ],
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

class _ValueChip extends StatelessWidget {
  final String label;
  final String value;

  const _ValueChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.mPlusRounded1c(
                fontSize: 11, color: Colors.grey)),
        Text(value,
            style: GoogleFonts.mPlusRounded1c(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0277BD))),
      ],
    );
  }
}
