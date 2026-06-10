import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

class ImageDescriptionInput extends StatefulWidget {
  final String? initialDescription;
  final Function(String) onDescriptionChanged;

  const ImageDescriptionInput({
    super.key,
    this.initialDescription,
    required this.onDescriptionChanged,
  });

  @override
  State<ImageDescriptionInput> createState() => _ImageDescriptionInputState();
}

class _ImageDescriptionInputState extends State<ImageDescriptionInput> {
  final TextEditingController _controller = TextEditingController();
  bool _aiGenerating = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialDescription != null) {
      _controller.text = widget.initialDescription!;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _generateDescription() async {
    setState(() {
      _aiGenerating = true;
    });

    // TODO: Implement AI description generation
    await Future.delayed(const Duration(seconds: 2));

    setState(() {
      _aiGenerating = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'وصف الصورة (للطلاب ضعاف البصر)',
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _controller,
          onChanged: widget.onDescriptionChanged,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'أدخل وصفاً واضحاً للصورة...',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: _aiGenerating ? null : _generateDescription,
          icon: _aiGenerating
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(LucideIcons.sparkles),
          label: Text(
            _aiGenerating ? 'جارٍ التوليد...' : 'توليد وصف باستخدام الذكاء الاصطناعي',
            style: GoogleFonts.cairo(),
          ),
        ),
      ],
    );
  }
}
