import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/accessibility_provider.dart';
import 'accessibility_settings_screen.dart';
import 'student_dashboard_screen.dart';

class VisualAccessibilityOnboardingScreen extends StatefulWidget {
  final String studentCode;
  final String department;
  final String level;
  final String? studentName;
  final String? studentStatus;

  const VisualAccessibilityOnboardingScreen({
    super.key,
    required this.studentCode,
    required this.department,
    required this.level,
    this.studentName,
    this.studentStatus,
  });

  static String completedKey(String studentCode) {
    final code = studentCode.trim().isEmpty ? 'unknown' : studentCode.trim();
    return 'accessibility_vision_onboarding_done_$code';
  }

  static Future<bool> shouldShowFor(String studentCode) async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(completedKey(studentCode)) ?? false);
  }

  @override
  State<VisualAccessibilityOnboardingScreen> createState() =>
      _VisualAccessibilityOnboardingScreenState();
}

class _VisualAccessibilityOnboardingScreenState
    extends State<VisualAccessibilityOnboardingScreen> {
  UserType _selectedType = UserType.normal;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final type = context.read<AccessibilityProvider>().userType;
    _selectedType = type;
  }

  Future<void> _selectType(UserType type) async {
    setState(() => _selectedType = type);
    await context.read<AccessibilityProvider>().setUserType(type);
  }

  Future<void> _continue() async {
    if (_saving) return;
    setState(() => _saving = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(
      VisualAccessibilityOnboardingScreen.completedKey(widget.studentCode),
      true,
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => StudentDashboardScreen(
          studentCode: widget.studentCode,
          department: widget.department,
          level: widget.level,
          studentName: widget.studentName,
          studentStatus: widget.studentStatus,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accessibility = context.watch<AccessibilityProvider>();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(
            'احتياجات إمكانية الوصول',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Icon(
                    LucideIcons.accessibility,
                    size: 46,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'اختر طريقة العرض المناسبة لك',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'هذا الاختيار يظهر أول مرة فقط، ويمكنك تعديل كل إعداد لاحقًا من شاشة إعدادات إمكانية الوصول.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      color: theme.textTheme.bodySmall?.color,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _ProfileOption(
                    title: 'مستخدم عادي',
                    subtitle: 'بدون تغييرات تلقائية، مع بقاء التحكم اليدوي متاحًا.',
                    icon: LucideIcons.user,
                    selected: _selectedType == UserType.normal,
                    onTap: () => _selectType(UserType.normal),
                  ),
                  _ProfileOption(
                    title: 'ضعيف بصر',
                    subtitle:
                        'تكبير الخط والأزرار، تباين أعلى، وآيقونات كبيرة.',
                    icon: LucideIcons.zoomIn,
                    selected: _selectedType == UserType.lowVision,
                    onTap: () => _selectType(UserType.lowVision),
                  ),
                  _ProfileOption(
                    title: 'كفيف',
                    subtitle:
                        'قارئ شاشة، تنقل صوتي، أزرار كبيرة، ووضع كفيف.',
                    icon: LucideIcons.volume2,
                    selected: _selectedType == UserType.blind,
                    onTap: () => _selectType(UserType.blind),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AccessibilitySettingsScreen(),
                        ),
                      );
                      if (!mounted) return;
                      final type = context
                          .read<AccessibilityProvider>()
                          .userType;
                      setState(() => _selectedType = type);
                    },
                    icon: const Icon(LucideIcons.slidersHorizontal, size: 18),
                    label: Text(
                      'تخصيص الإعدادات بالتفصيل',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 22),
                  ElevatedButton(
                    onPressed: _saving ? null : _continue,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            'متابعة إلى التطبيق',
                            style: GoogleFonts.cairo(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ProfileOption({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: '$title. $subtitle',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primary.withValues(alpha: 0.08)
                : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? theme.colorScheme.primary : theme.dividerColor,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Radio<bool>(
                value: true,
                groupValue: selected,
                onChanged: (_) => onTap(),
              ),
              const SizedBox(width: 8),
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        height: 1.5,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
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
