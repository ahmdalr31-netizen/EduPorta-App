import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/tts_provider.dart';
import '../services/tts_service.dart';

class ListenButton extends StatefulWidget {
  final String text;
  final String? contentId;

  const ListenButton({
    super.key,
    required this.text,
    this.contentId,
  });

  @override
  State<ListenButton> createState() => _ListenButtonState();
}

class _ListenButtonState extends State<ListenButton> {
  bool _showControls = false;
  bool _hasProgress = false;
  bool _checkedProgress = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<TtsProvider>().init();
      if (widget.contentId != null) {
        final savedProgress =
            await context.read<TtsProvider>().loadProgress(widget.contentId!);
        if (mounted) {
          setState(() {
            _hasProgress = savedProgress != null && savedProgress > 0;
            _checkedProgress = true;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _checkedProgress = true;
          });
        }
      }
    });
  }

  Future<void> _showResumeDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(
            'متابعة من التقدم السابق؟',
            style: GoogleFonts.cairo(),
          ),
          content: Text(
            'هل تريد الاستماع من حيث توقفت؟',
            style: GoogleFonts.cairo(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                'ابدأ من البداية',
                style: GoogleFonts.cairo(),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                'متابعة',
                style: GoogleFonts.cairo(),
              ),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      setState(() {
        _showControls = true;
      });
      if (!mounted) return;
      await context.read<TtsProvider>().speak(widget.text, contentId: widget.contentId ?? '');
    } else if (result == false) {
      // Clear saved progress
      final prefs = await SharedPreferences.getInstance();
      if (widget.contentId != null) {
        await prefs.remove('tts_progress_${widget.contentId}');
      }
      setState(() {
        _showControls = true;
        _hasProgress = false;
      });
      if (!mounted) return;
      await context.read<TtsProvider>().speak(widget.text, contentId: widget.contentId ?? '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ttsProvider = context.watch<TtsProvider>();
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ElevatedButton.icon(
          onPressed: _checkedProgress
              ? () async {
                  if (_hasProgress) {
                    await _showResumeDialog();
                  } else {
                    setState(() {
                      _showControls = !_showControls;
                    });
                    if (_showControls && ttsProvider.state != TtsState.playing) {
                      await ttsProvider.speak(widget.text,
                          contentId: widget.contentId ?? '');
                    }
                  }
                }
              : null,
          icon: Icon(
            ttsProvider.state == TtsState.playing
                ? LucideIcons.pause
                : LucideIcons.volume2,
          ),
          label: Text(
            ttsProvider.state == TtsState.playing ? 'إيقاف مؤقت' : 'استماع',
            style: GoogleFonts.cairo(),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: theme.colorScheme.onPrimary,
          ),
        ),
        if (_showControls)
          Padding(
            padding: const EdgeInsets.only(top: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        ttsProvider.state == TtsState.playing
                            ? LucideIcons.pause
                            : LucideIcons.play,
                      ),
                      onPressed: () async {
                        if (ttsProvider.state == TtsState.playing) {
                          await ttsProvider.pause();
                        } else if (ttsProvider.state == TtsState.paused) {
                          await ttsProvider.resume();
                        } else {
                          await ttsProvider.speak(widget.text,
                              contentId: widget.contentId ?? '');
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(LucideIcons.square),
                      onPressed: () async {
                        await ttsProvider.stop();
                        setState(() {
                          _hasProgress = false;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'سرعة الصوت: ${ttsProvider.speechRate.toStringAsFixed(1)}x',
                  style: GoogleFonts.cairo(),
                ),
                Slider(
                  value: ttsProvider.speechRate,
                  min: 0.5,
                  max: 2.0,
                  divisions: 15,
                  onChanged: (value) => ttsProvider.setSpeechRate(value),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
