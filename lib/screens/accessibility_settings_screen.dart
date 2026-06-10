import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../providers/accessibility_provider.dart';

class AccessibilitySettingsScreen extends StatelessWidget {
  const AccessibilitySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AccessibilityProvider>(
      builder: (context, accessibility, _) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              'إعدادات إمكانية الوصول',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SectionCard(
                title: 'نوع المستخدم',
                children: [
                  _UserTypeTile(
                    title: 'مستخدم عادي',
                    value: UserType.normal,
                    groupValue: accessibility.userType,
                    onChanged: accessibility.setUserType,
                  ),
                  _UserTypeTile(
                    title: 'ضعيف بصر',
                    value: UserType.lowVision,
                    groupValue: accessibility.userType,
                    onChanged: accessibility.setUserType,
                  ),
                  _UserTypeTile(
                    title: 'كفيف',
                    value: UserType.blind,
                    groupValue: accessibility.userType,
                    onChanged: accessibility.setUserType,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _SectionCard(
                title: 'الإعدادات',
                children: [
                  SwitchListTile(
                    value: accessibility.blindMode,
                    onChanged: (_) => accessibility.toggleBlindMode(),
                    title: Text('وضع كفيف', style: GoogleFonts.cairo()),
                  ),
                  SwitchListTile(
                    value: accessibility.voiceNavigation,
                    onChanged: (_) => accessibility.toggleVoiceNavigation(),
                    title: Text('التنقل الصوتي', style: GoogleFonts.cairo()),
                  ),
                  SwitchListTile(
                    value: accessibility.screenReader,
                    onChanged: (_) => accessibility.toggleScreenReader(),
                    title: Text('دعم قارئ الشاشة', style: GoogleFonts.cairo()),
                  ),
                  SwitchListTile(
                    value: accessibility.highContrast,
                    onChanged: (_) => accessibility.toggleHighContrast(),
                    title: Text('التباين العالي', style: GoogleFonts.cairo()),
                  ),
                  SwitchListTile(
                    value: accessibility.largeButtons,
                    onChanged: (_) => accessibility.toggleLargeButtons(),
                    title: Text('أزرار كبيرة', style: GoogleFonts.cairo()),
                  ),
                  SwitchListTile(
                    value: accessibility.largeIcons,
                    onChanged: (_) => accessibility.toggleLargeIcons(),
                    title: Text('آيقونات كبيرة', style: GoogleFonts.cairo()),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'حجم الخط: ${accessibility.fontScale.toStringAsFixed(1)}',
                          style: GoogleFonts.cairo(),
                        ),
                        const SizedBox(height: 8),
                        Slider(
                          value: accessibility.fontScale,
                          min: 1.0,
                          max: 2.5,
                          divisions: 15,
                          onChanged: (value) =>
                              accessibility.changeFontScale(value),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

class _UserTypeTile extends StatelessWidget {
  const _UserTypeTile({
    required this.title,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  final String title;
  final UserType value;
  final UserType groupValue;
  final Future<void> Function(UserType) onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = value == groupValue;
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => onChanged(value),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.primary.withValues(alpha: 0.08)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? theme.colorScheme.primary : theme.dividerColor,
          ),
        ),
        child: Row(
          children: [
            Radio<UserType>(
              value: value,
              groupValue: groupValue,
              onChanged: (selectedValue) {
                if (selectedValue != null) {
                  onChanged(selectedValue);
                }
              },
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
