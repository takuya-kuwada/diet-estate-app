import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ScoreScreen extends StatefulWidget {
  const ScoreScreen({super.key});

  @override
  State<ScoreScreen> createState() => _ScoreScreenState();
}

class _ScoreScreenState extends State<ScoreScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  static const _radius = 1500;
  static const _overpassUrl = 'https://overpass-api.de/api/interpreter';

  int _calcScore(int count, List<int> thresholds, List<int> scores) {
    for (int i = thresholds.length - 1; i >= 0; i--) {
      if (count >= thresholds[i]) return scores[i];
    }
    return scores[0];
  }

  Future<List<double>?> _geocode(String address) async {
    final url = Uri.parse(
      'https://nominatim.openstreetmap.org/search'
      '?q=${Uri.encodeComponent(address)}'
      '&format=json&limit=1&accept-language=ja&countrycodes=jp',
    );
    final response = await http.get(
      url,
      headers: {'User-Agent': 'DietEstateApp/1.0'},
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List;
      if (data.isNotEmpty) {
        return [
          double.parse(data[0]['lat'] as String),
          double.parse(data[0]['lon'] as String),
        ];
      }
    }
    return null;
  }

  Future<({int count, List<String> names})> _fetchNearby(
      double lat, double lng, List<String> queries) async {
    final around = '(around:$_radius,$lat,$lng)';
    final lines = queries.map((q) => '  $q$around;').join('\n');
    final q = '[out:json][timeout:15];\n(\n$lines\n);\nout tags;';

    final response = await http.post(
      Uri.parse(_overpassUrl),
      body: {'data': q},
    );

    if (response.statusCode != 200) return (count: 0, names: <String>[]);

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final elements = data['elements'] as List;

    final names = <String>[];
    final seen = <String>{};
    for (final el in elements) {
      final tags = (el['tags'] as Map?)?.cast<String, dynamic>() ?? {};
      final name = tags['name'] as String?;
      if (name != null && name.isNotEmpty && seen.add(name)) {
        names.add(name);
      }
    }

    return (count: elements.length, names: names);
  }

  Future<Map<String, dynamic>?> _diagnoseArea(String address) async {
    final latLng = await _geocode(address);
    if (latLng == null) return null;

    final lat = latLng[0];
    final lng = latLng[1];

    final results = await Future.wait([
      _fetchNearby(lat, lng, [
        'node["leisure"="park"]',
        'way["leisure"="park"]',
        'relation["leisure"="park"]',
      ]),
      _fetchNearby(lat, lng, [
        'node["leisure"="fitness_centre"]',
        'node["leisure"="sports_centre"]',
        'node["amenity"="gym"]',
      ]),
      _fetchNearby(lat, lng, [
        'node["highway"="steps"]',
        'way["highway"="steps"]',
      ]),
      _fetchNearby(lat, lng, [
        'way["highway"="footway"]',
        'way["highway"="pedestrian"]',
      ]),
    ]);

    final parkScore =
        _calcScore(results[0].count, [1, 4, 9, 16], [20, 50, 70, 85, 95]);
    final gymScore =
        _calcScore(results[1].count, [1, 2, 4, 7], [20, 55, 75, 88, 95]);
    final hillScore =
        _calcScore(results[2].count, [1, 6, 21, 51], [30, 50, 70, 85, 95]);
    final walkScore =
        _calcScore(results[3].count, [1, 11, 31, 61], [20, 50, 70, 85, 95]);
    final total = (parkScore + gymScore + hillScore + walkScore) ~/ 4;

    return {
      'area': address,
      'total': total,
      'park': parkScore,
      'gym': gymScore,
      'hill': hillScore,
      'walk': walkScore,
      'parkCount': results[0].count,
      'gymCount': results[1].count,
      'hillCount': results[2].count,
      'walkCount': results[3].count,
      'names': {
        'park': results[0].names,
        'gym': results[1].names,
        'hill': results[2].names,
        'walk': results[3].names,
      },
    };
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
                      '🏘️ ダイエット適性スコア',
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
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: const Color(0xFF01579B),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: Colors.white,
                  unselectedLabelColor: const Color(0xFF01579B),
                  labelStyle: GoogleFonts.mPlusRounded1c(
                      fontWeight: FontWeight.w700, fontSize: 14),
                  unselectedLabelStyle:
                      GoogleFonts.mPlusRounded1c(fontSize: 14),
                  dividerColor: Colors.transparent,
                  tabs: const [
                    Tab(text: '🔍 診断'),
                    Tab(text: '🏆 比較ランキング'),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _DiagnoseTab(diagnoseArea: _diagnoseArea),
                    _RankingTab(diagnoseArea: _diagnoseArea),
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

// ─────────────────── 診断タブ ───────────────────

class _DiagnoseTab extends StatefulWidget {
  final Future<Map<String, dynamic>?> Function(String) diagnoseArea;

  const _DiagnoseTab({required this.diagnoseArea});

  @override
  State<_DiagnoseTab> createState() => _DiagnoseTabState();
}

class _DiagnoseTabState extends State<_DiagnoseTab> {
  final _controller = TextEditingController();
  bool _isLoading = false;
  bool _showResult = false;
  String? _errorMessage;
  Map<String, dynamic>? _result;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _grade(int score) {
    if (score >= 85) return 'S';
    if (score >= 75) return 'A';
    if (score >= 60) return 'B';
    return 'C';
  }

  Color _gradeColor(int score) {
    if (score >= 85) return const Color(0xFF00BCD4);
    if (score >= 75) return const Color(0xFF4CAF50);
    if (score >= 60) return const Color(0xFFFF9800);
    return const Color(0xFFF44336);
  }

  Future<void> _diagnose() async {
    final address = _controller.text.trim();
    if (address.isEmpty) return;
    setState(() {
      _isLoading = true;
      _showResult = false;
      _errorMessage = null;
    });
    try {
      final r = await widget.diagnoseArea(address);
      if (r == null) {
        setState(() {
          _errorMessage =
              '「$address」の位置情報が見つかりませんでした。\n別のキーワードで試してみてください。';
          _isLoading = false;
        });
        return;
      }
      setState(() {
        _result = r;
        _showResult = true;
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
    final r = _result;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '住みたい街を入力してください',
            style: GoogleFonts.mPlusRounded1c(
              fontSize: 15,
              color: const Color(0xFF0277BD),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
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
                prefixIcon: const Icon(Icons.location_on,
                    color: Color(0xFF4FC3F7)),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(16),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _isLoading ? null : _diagnose,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF01579B),
              foregroundColor: Colors.white,
              disabledBackgroundColor:
                  const Color(0xFF01579B).withValues(alpha: 0.5),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              elevation: 4,
            ),
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : Text(
                    '診断する 🔍',
                    style: GoogleFonts.mPlusRounded1c(
                        fontSize: 16, fontWeight: FontWeight.w700),
                  ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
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
          if (_showResult && r != null) ...[
            const SizedBox(height: 16),
            Text(
              '「${r['area']}」の診断結果',
              style: GoogleFonts.mPlusRounded1c(
                  fontSize: 14, color: const Color(0xFF0277BD)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Center(
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.9),
                  boxShadow: [
                    BoxShadow(
                      color: _gradeColor(r['total'] as int)
                          .withValues(alpha: 0.4),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${r['total']}',
                      style: GoogleFonts.mPlusRounded1c(
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        color: _gradeColor(r['total'] as int),
                      ),
                    ),
                    Text(
                      '点',
                      style: GoogleFonts.mPlusRounded1c(
                          fontSize: 16, color: const Color(0xFF0277BD)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 6),
                decoration: BoxDecoration(
                  color: _gradeColor(r['total'] as int),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'ランク ${_grade(r['total'] as int)}',
                  style: GoogleFonts.mPlusRounded1c(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              '項目別スコア',
              style: GoogleFonts.mPlusRounded1c(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF01579B),
              ),
            ),
            const SizedBox(height: 12),
            ...[
              ('🌳', '公園・緑地', '散歩・運動しやすい環境', r['park'] as int,
                  r['parkCount'] as int,
                  (r['names'] as Map)['park'] as List),
              ('💪', 'ジム・スポーツ施設', '継続的な運動のしやすさ', r['gym'] as int,
                  r['gymCount'] as int,
                  (r['names'] as Map)['gym'] as List),
              ('🏔️', '坂道・アップダウン', '歩くだけでカロリー消費アップ',
                  r['hill'] as int, r['hillCount'] as int,
                  (r['names'] as Map)['hill'] as List),
              ('🚶', '歩きやすさ', '安全に歩ける歩道の充実度', r['walk'] as int,
                  r['walkCount'] as int,
                  (r['names'] as Map)['walk'] as List),
            ].map((t) => _CategoryRow(
                  icon: t.$1,
                  label: t.$2,
                  desc: t.$3,
                  score: t.$4,
                  count: t.$5,
                  names: t.$6.cast<String>(),
                )),
            const SizedBox(height: 8),
            Text(
              '※ 半径1.5km以内のOSMデータをもとに算出',
              style: GoogleFonts.mPlusRounded1c(
                  fontSize: 11, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────── 比較ランキングタブ ───────────────────

class _RankingTab extends StatefulWidget {
  final Future<Map<String, dynamic>?> Function(String) diagnoseArea;

  const _RankingTab({required this.diagnoseArea});

  @override
  State<_RankingTab> createState() => _RankingTabState();
}

class _RankingTabState extends State<_RankingTab> {
  static const _prefsKey = 'area_ranking';

  List<Map<String, dynamic>> _areas = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadAreas();
  }

  Future<void> _loadAreas() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw != null) {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      setState(() => _areas = list);
    }
  }

  Future<void> _saveAreas() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(_areas));
  }

  Future<void> _addArea(String address) async {
    if (_areas.any((a) => a['area'] == address)) {
      setState(
          () => _errorMessage = '「$address」はすでにリストにあります。');
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final r = await widget.diagnoseArea(address);
      if (r == null) {
        setState(() {
          _errorMessage = '「$address」の位置情報が見つかりませんでした。';
          _isLoading = false;
        });
        return;
      }
      final simplified = {
        'area': r['area'],
        'total': r['total'],
        'park': r['park'],
        'gym': r['gym'],
        'hill': r['hill'],
        'walk': r['walk'],
      };
      setState(() {
        _areas.add(simplified);
        _areas.sort((a, b) =>
            (b['total'] as int).compareTo(a['total'] as int));
        _isLoading = false;
      });
      await _saveAreas();
    } catch (e) {
      setState(() {
        _errorMessage = 'データの取得に失敗しました。';
        _isLoading = false;
      });
    }
  }

  Future<void> _removeArea(int index) async {
    setState(() => _areas.removeAt(index));
    await _saveAreas();
  }

  void _showAddDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text(
          '📍 エリアを追加',
          style: GoogleFonts.mPlusRounded1c(
              fontWeight: FontWeight.w800,
              color: const Color(0xFF01579B)),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: GoogleFonts.mPlusRounded1c(
              color: const Color(0xFF01579B)),
          decoration: InputDecoration(
            hintText: '例：新宿区、大阪市北区',
            hintStyle: GoogleFonts.mPlusRounded1c(color: Colors.grey),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: Color(0xFF01579B)),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('キャンセル',
                style:
                    GoogleFonts.mPlusRounded1c(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              final address = ctrl.text.trim();
              if (address.isNotEmpty) {
                Navigator.pop(context);
                _addArea(address);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF01579B),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('追加',
                style: GoogleFonts.mPlusRounded1c(
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Color _gradeColor(int score) {
    if (score >= 85) return const Color(0xFF00BCD4);
    if (score >= 75) return const Color(0xFF4CAF50);
    if (score >= 60) return const Color(0xFFFF9800);
    return const Color(0xFFF44336);
  }

  String _rankEmoji(int rank) {
    if (rank == 1) return '🥇';
    if (rank == 2) return '🥈';
    if (rank == 3) return '🥉';
    return '$rank位';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_isLoading)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            color: const Color(0xFF01579B).withValues(alpha: 0.1),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        color: Color(0xFF01579B), strokeWidth: 2)),
                const SizedBox(width: 10),
                Text('診断中...', style: GoogleFonts.mPlusRounded1c(
                    color: const Color(0xFF01579B),
                    fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        if (_errorMessage != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEBEE),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline,
                    color: Color(0xFFC62828), size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(_errorMessage!,
                      style: GoogleFonts.mPlusRounded1c(
                          fontSize: 13,
                          color: const Color(0xFFC62828))),
                ),
                GestureDetector(
                  onTap: () => setState(() => _errorMessage = null),
                  child: const Icon(Icons.close,
                      size: 18, color: Color(0xFFC62828)),
                ),
              ],
            ),
          ),
        Expanded(
          child: _areas.isEmpty && !_isLoading
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('🏆',
                          style: TextStyle(fontSize: 60)),
                      const SizedBox(height: 16),
                      Text(
                        'エリアを追加して\nダイエット力を比較しよう！',
                        style: GoogleFonts.mPlusRounded1c(
                          fontSize: 15,
                          color: const Color(0xFF0277BD),
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '最大10エリアまで登録できます',
                        style: GoogleFonts.mPlusRounded1c(
                            fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                  itemCount: _areas.length,
                  itemBuilder: (ctx, i) {
                    final a = _areas[i];
                    final total = a['total'] as int;
                    return _RankCard(
                      rank: i + 1,
                      rankEmoji: _rankEmoji(i + 1),
                      areaName: a['area'] as String,
                      total: total,
                      park: a['park'] as int,
                      gym: a['gym'] as int,
                      hill: a['hill'] as int,
                      walk: a['walk'] as int,
                      color: _gradeColor(total),
                      onDelete: () => _removeArea(i),
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: ElevatedButton.icon(
            onPressed: (_isLoading || _areas.length >= 10)
                ? null
                : _showAddDialog,
            icon: const Icon(Icons.add_location_alt),
            label: Text(
              _areas.length >= 10 ? '最大10エリアまで' : 'エリアを追加する',
              style: GoogleFonts.mPlusRounded1c(
                  fontWeight: FontWeight.w700, fontSize: 15),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF01579B),
              foregroundColor: Colors.white,
              disabledBackgroundColor:
                  const Color(0xFF01579B).withValues(alpha: 0.4),
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              elevation: 4,
            ),
          ),
        ),
      ],
    );
  }
}

class _RankCard extends StatelessWidget {
  final int rank;
  final String rankEmoji;
  final String areaName;
  final int total;
  final int park;
  final int gym;
  final int hill;
  final int walk;
  final Color color;
  final VoidCallback onDelete;

  const _RankCard({
    required this.rank,
    required this.rankEmoji,
    required this.areaName,
    required this.total,
    required this.park,
    required this.gym,
    required this.hill,
    required this.walk,
    required this.color,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        border: rank == 1
            ? Border.all(color: const Color(0xFFFFD700), width: 2)
            : null,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: rank <= 3 ? 0.25 : 0.1),
            blurRadius: rank <= 3 ? 12 : 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  rankEmoji,
                  style: TextStyle(
                      fontSize: rank <= 3 ? 28 : 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    areaName,
                    style: GoogleFonts.mPlusRounded1c(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF01579B),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$total点',
                    style: GoogleFonts.mPlusRounded1c(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onDelete,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.close,
                        size: 16, color: Colors.grey),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _MiniBar(emoji: '🌳', label: '公園', value: park),
                _MiniBar(emoji: '💪', label: 'ジム', value: gym),
                _MiniBar(emoji: '🏔️', label: '坂道', value: hill),
                _MiniBar(emoji: '🚶', label: '歩道', value: walk),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniBar extends StatelessWidget {
  final String emoji;
  final String label;
  final int value;

  const _MiniBar(
      {required this.emoji, required this.label, required this.value});

  Color get _color {
    if (value >= 80) return const Color(0xFF4CAF50);
    if (value >= 60) return const Color(0xFF00BCD4);
    return const Color(0xFFFF9800);
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.mPlusRounded1c(
                  fontSize: 10, color: Colors.grey[600]),
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: value / 100,
                backgroundColor: Colors.grey.withValues(alpha: 0.2),
                valueColor: AlwaysStoppedAnimation<Color>(_color),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$value',
              style: GoogleFonts.mPlusRounded1c(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: _color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────── 施設一覧カード（診断タブ用） ───────────────────

class _CategoryRow extends StatefulWidget {
  final String icon;
  final String label;
  final String desc;
  final int score;
  final int count;
  final List<String> names;

  const _CategoryRow({
    required this.icon,
    required this.label,
    required this.desc,
    required this.score,
    required this.count,
    required this.names,
  });

  @override
  State<_CategoryRow> createState() => _CategoryRowState();
}

class _CategoryRowState extends State<_CategoryRow> {
  bool _expanded = false;

  Color get _barColor {
    if (widget.score >= 80) return const Color(0xFF4CAF50);
    if (widget.score >= 60) return const Color(0xFF00BCD4);
    return const Color(0xFFFF9800);
  }

  @override
  Widget build(BuildContext context) {
    final hasNames = widget.names.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.cyan.withValues(alpha: 0.15),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(widget.icon,
                        style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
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
                          Text(
                            widget.desc,
                            style: GoogleFonts.mPlusRounded1c(
                              fontSize: 11,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${widget.count}件 · ${widget.score}点',
                      style: GoogleFonts.mPlusRounded1c(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _barColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: widget.score / 100,
                    backgroundColor:
                        Colors.grey.withValues(alpha: 0.2),
                    valueColor:
                        AlwaysStoppedAnimation<Color>(_barColor),
                    minHeight: 8,
                  ),
                ),
                if (hasNames) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () =>
                        setState(() => _expanded = !_expanded),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          _expanded ? '閉じる' : '施設名を見る',
                          style: GoogleFonts.mPlusRounded1c(
                            fontSize: 12,
                            color: const Color(0xFF4FC3F7),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Icon(
                          _expanded
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          size: 16,
                          color: const Color(0xFF4FC3F7),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_expanded && hasNames)
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFE0F7FA).withValues(alpha: 0.6),
                borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(16)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: widget.names
                    .take(10)
                    .map((name) => Padding(
                          padding:
                              const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              const Icon(Icons.place,
                                  size: 14,
                                  color: Color(0xFF4FC3F7)),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  name,
                                  style: GoogleFonts.mPlusRounded1c(
                                    fontSize: 13,
                                    color: const Color(0xFF0277BD),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ))
                    .toList()
                  ..addAll(widget.names.length > 10
                      ? [
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '他 ${widget.names.length - 10} 件...',
                              style: GoogleFonts.mPlusRounded1c(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                          )
                        ]
                      : []),
              ),
            ),
        ],
      ),
    );
  }
}
