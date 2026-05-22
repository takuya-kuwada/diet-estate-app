import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/user_settings.dart';
import '../models/reminder_settings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _nicknameController = TextEditingController();
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _targetCalController = TextEditingController();
  final _targetWeightController = TextEditingController();

  String _gender = '';
  bool _isLoading = true;
  bool _isSaving = false;

  ReminderSettings _reminders = const ReminderSettings();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _targetCalController.dispose();
    _targetWeightController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = await UserSettings.load();
    final r = await ReminderSettings.load();
    _nicknameController.text = s.nickname;
    _gender = s.gender;
    _ageController.text = s.age?.toString() ?? '';
    _heightController.text = s.height?.toString() ?? '';
    _weightController.text = s.weight?.toString() ?? '';
    _targetCalController.text = s.targetCalories.toString();
    _targetWeightController.text = s.targetWeight?.toString() ?? '';
    if (mounted) {
      setState(() {
        _reminders = r;
        _isLoading = false;
      });
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final settings = UserSettings(
      nickname: _nicknameController.text.trim(),
      gender: _gender,
      age: int.tryParse(_ageController.text),
      height: double.tryParse(_heightController.text),
      weight: double.tryParse(_weightController.text),
      targetCalories:
          int.tryParse(_targetCalController.text) ?? 2000,
      targetWeight: double.tryParse(_targetWeightController.text),
    );
    await settings.save();
    await _reminders.save();
    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '✅ 保存しました',
          style: GoogleFonts.mPlusRounded1c(fontWeight: FontWeight.w700),
        ),
        backgroundColor: const Color(0xFF01579B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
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
              // ヘッダー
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
                      '⚙️ マイ設定',
                      style: GoogleFonts.mPlusRounded1c(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF01579B),
                      ),
                    ),
                  ],
                ),
              ),

              // コンテンツ
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _SectionCard(
                              title: '👤 プロフィール',
                              children: [
                                _InputField(
                                  controller: _nicknameController,
                                  label: 'ニックネーム',
                                  hint: '例：たろう',
                                  keyboardType: TextInputType.text,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  '性別',
                                  style: GoogleFonts.mPlusRounded1c(
                                    fontSize: 13,
                                    color: const Color(0xFF4FC3F7),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: ['男性', '女性', 'その他']
                                      .map((g) => Padding(
                                            padding: const EdgeInsets.only(
                                                right: 10),
                                            child: _GenderChip(
                                              label: g,
                                              selected: _gender == g,
                                              onTap: () =>
                                                  setState(() => _gender = g),
                                            ),
                                          ))
                                      .toList(),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _InputField(
                                        controller: _ageController,
                                        label: '年齢',
                                        hint: '例：30',
                                        suffix: '歳',
                                        keyboardType: TextInputType.number,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _InputField(
                                        controller: _heightController,
                                        label: '身長',
                                        hint: '例：170',
                                        suffix: 'cm',
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                _InputField(
                                  controller: _weightController,
                                  label: '現在の体重',
                                  hint: '例：65.0',
                                  suffix: 'kg',
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            _SectionCard(
                              title: '🎯 目標設定',
                              children: [
                                _InputField(
                                  controller: _targetCalController,
                                  label: '1日の目標カロリー',
                                  hint: '例：2000',
                                  suffix: 'kcal',
                                  keyboardType: TextInputType.number,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '※ グラフの目標ラインに反映されます',
                                  style: GoogleFonts.mPlusRounded1c(
                                    fontSize: 11,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _InputField(
                                  controller: _targetWeightController,
                                  label: '目標体重',
                                  hint: '例：60.0',
                                  suffix: 'kg',
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            _SectionCard(
                              title: '🔔 食事リマインダー',
                              children: [
                                Text(
                                  'アプリを開いている間、設定した時間にお知らせします',
                                  style: GoogleFonts.mPlusRounded1c(
                                      fontSize: 12, color: Colors.grey),
                                ),
                                const SizedBox(height: 12),
                                _ReminderRow(
                                  label: '🍳 朝食',
                                  item: _reminders.breakfast,
                                  onChanged: (v) => setState(
                                      () => _reminders = ReminderSettings(
                                            breakfast: v,
                                            lunch: _reminders.lunch,
                                            dinner: _reminders.dinner,
                                            snack: _reminders.snack,
                                          )),
                                ),
                                _ReminderRow(
                                  label: '🍱 昼食',
                                  item: _reminders.lunch,
                                  onChanged: (v) => setState(
                                      () => _reminders = ReminderSettings(
                                            breakfast: _reminders.breakfast,
                                            lunch: v,
                                            dinner: _reminders.dinner,
                                            snack: _reminders.snack,
                                          )),
                                ),
                                _ReminderRow(
                                  label: '🍛 夕食',
                                  item: _reminders.dinner,
                                  onChanged: (v) => setState(
                                      () => _reminders = ReminderSettings(
                                            breakfast: _reminders.breakfast,
                                            lunch: _reminders.lunch,
                                            dinner: v,
                                            snack: _reminders.snack,
                                          )),
                                ),
                                _ReminderRow(
                                  label: '🍎 間食',
                                  item: _reminders.snack,
                                  onChanged: (v) => setState(
                                      () => _reminders = ReminderSettings(
                                            breakfast: _reminders.breakfast,
                                            lunch: _reminders.lunch,
                                            dinner: _reminders.dinner,
                                            snack: v,
                                          )),
                                ),
                              ],
                            ),
                            const SizedBox(height: 28),
                            ElevatedButton(
                              onPressed: _isSaving ? null : _save,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF01579B),
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16)),
                                elevation: 4,
                              ),
                              child: _isSaving
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                          color: Colors.white, strokeWidth: 2),
                                    )
                                  : Text(
                                      '保存する',
                                      style: GoogleFonts.mPlusRounded1c(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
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

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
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
            title,
            style: GoogleFonts.mPlusRounded1c(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF01579B),
            ),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final String? suffix;
  final TextInputType keyboardType;

  const _InputField({
    required this.controller,
    required this.label,
    required this.hint,
    this.suffix,
    required this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: GoogleFonts.mPlusRounded1c(
        fontSize: 15,
        color: const Color(0xFF01579B),
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: suffix,
        labelStyle:
            GoogleFonts.mPlusRounded1c(color: const Color(0xFF4FC3F7)),
        suffixStyle: GoogleFonts.mPlusRounded1c(
            color: Colors.grey, fontSize: 13),
        hintStyle: GoogleFonts.mPlusRounded1c(color: Colors.grey[400]),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF01579B)),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}

class _GenderChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _GenderChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color:
              selected ? const Color(0xFF01579B) : const Color(0xFFE0F7FA),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? const Color(0xFF01579B)
                : const Color(0xFF4FC3F7).withValues(alpha: 0.5),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.mPlusRounded1c(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : const Color(0xFF0277BD),
          ),
        ),
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  final String label;
  final ReminderItem item;
  final void Function(ReminderItem) onChanged;

  const _ReminderRow({
    required this.label,
    required this.item,
    required this.onChanged,
  });

  Future<void> _pickTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: item.hour, minute: item.minute),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) {
      onChanged(item.copyWith(hour: picked.hour, minute: picked.minute));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(
            label,
            style: GoogleFonts.mPlusRounded1c(
              fontSize: 14,
              color: const Color(0xFF01579B),
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          if (item.enabled)
            GestureDetector(
              onTap: () => _pickTime(context),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F7FA),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color:
                        const Color(0xFF4FC3F7).withValues(alpha: 0.6),
                  ),
                ),
                child: Text(
                  item.timeLabel,
                  style: GoogleFonts.mPlusRounded1c(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF01579B),
                  ),
                ),
              ),
            ),
          const SizedBox(width: 10),
          Switch(
            value: item.enabled,
            activeThumbColor: Colors.white,
            activeTrackColor: const Color(0xFF01579B),
            onChanged: (v) => onChanged(item.copyWith(enabled: v)),
          ),
        ],
      ),
    );
  }
}
