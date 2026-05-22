import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/score_screen.dart';
import 'screens/tracker_screen.dart';
import 'screens/meal_screen.dart';
import 'screens/settings_screen.dart';
import 'services/reminder_service.dart';

final _messengerKey = GlobalKey<ScaffoldMessengerState>();

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '住み替えダイエットナビ',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.cyan),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    ReminderService.start(_messengerKey);
  }

  @override
  void dispose() {
    ReminderService.stop();
    super.dispose();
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
          child: Stack(
            children: [
              const Positioned(
                top: 10,
                left: 20,
                child: Text('☀️', style: TextStyle(fontSize: 40)),
              ),
              const Positioned(
                top: 50,
                right: 30,
                child: Text('🌊', style: TextStyle(fontSize: 25)),
              ),
              const Positioned(
                top: 100,
                left: 80,
                child: Text('🐚', style: TextStyle(fontSize: 20)),
              ),
              const Positioned(
                top: 30,
                right: 100,
                child: Text('🌴', style: TextStyle(fontSize: 35)),
              ),
              const Positioned(
                top: 130,
                right: 20,
                child: Text('🦀', style: TextStyle(fontSize: 18)),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const SettingsScreen()),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.cyan.withValues(alpha: 0.2),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.settings_rounded,
                            size: 16, color: Color(0xFF01579B)),
                        const SizedBox(width: 4),
                        Text(
                          'マイ設定',
                          style: GoogleFonts.mPlusRounded1c(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF01579B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 60),
                      Text(
                        '🏡 住み替えダイエットナビ',
                        style: GoogleFonts.mPlusRounded1c(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF01579B),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '住む街で、理想の自分へ。',
                        style: GoogleFonts.mPlusRounded1c(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF0277BD),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 50),
                      _MenuCard(
                        emoji: '🏘️',
                        title: 'ダイエット適性スコア',
                        subtitle: '住む街のダイエット力を診断',
                        color: const Color(0xFFE1F5FE),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const ScoreScreen()),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _MenuCard(
                        emoji: '🏃',
                        title: '生活習慣トラッカー',
                        subtitle: '引越し前後の変化を記録',
                        color: const Color(0xFFE0F7FA),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const TrackerScreen()),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _MenuCard(
                        emoji: '🥗',
                        title: '周辺施設×食事管理',
                        subtitle: '近くのお店で賢く食事管理',
                        color: const Color(0xFFE3F2FD),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const MealScreen()),
                        ),
                      ),
                      const Spacer(),
                      const _CharacterWidget(),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CharacterWidget extends StatelessWidget {
  const _CharacterWidget();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.cyan.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Text(
              '今日も一緒にがんばろう！🌟',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF01579B),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          CustomPaint(
            painter: _BubbleTailPainter(),
            size: const Size(16, 8),
          ),
          const Text('🏃‍♀️', style: TextStyle(fontSize: 56)),
        ],
      ),
    );
  }
}

class _BubbleTailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_) => false;
}

class _MenuCard extends StatefulWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _MenuCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  State<_MenuCard> createState() => _MenuCardState();
}

class _MenuCardState extends State<_MenuCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(20),
          transform: _isHovered
              ? Matrix4.translationValues(0.0, -4.0, 0.0)
              : Matrix4.identity(),
          decoration: BoxDecoration(
            color: _isHovered
                ? widget.color.withValues(alpha: 0.85)
                : widget.color,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.cyan.withValues(alpha: _isHovered ? 0.45 : 0.2),
                blurRadius: _isHovered ? 20 : 10,
                offset: Offset(0, _isHovered ? 8 : 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Text(widget.emoji, style: const TextStyle(fontSize: 36)),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF01579B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF0277BD),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              const Icon(
                Icons.arrow_forward_ios,
                color: Color(0xFF0277BD),
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
