import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../constants/theme.dart';
import '../providers/accessibility_provider.dart';
import '../providers/exam_accessibility_provider.dart';
import '../services/api_service.dart';
import '../widgets/accessible_action.dart';
import 'student_dashboard_screen.dart';

class StudentTakeExamScreen extends StatefulWidget {
  final ExamItem exam;
  final String studentCode;
  const StudentTakeExamScreen({
    super.key,
    required this.exam,
    required this.studentCode,
  });

  @override
  State<StudentTakeExamScreen> createState() =>
      _StudentTakeExamScreenState();
}

class _StudentTakeExamScreenState extends State<StudentTakeExamScreen>
    with WidgetsBindingObserver {
  List<Map<String, dynamic>> _questions = [];
  final Map<int, dynamic> _answers = {};
  Timer? _timer;
  int _secondsRemaining = 0;
  int _cheatWarnings = 0;
  bool _isSubmitted = false;
  int _currentPageIndex = 0;
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final examProvider = context.read<ExamAccessibilityProvider>();
      examProvider.addCommandListener(_handleVoiceCommand);
      if (context.read<AccessibilityProvider>().userType == UserType.blind ||
          context.read<AccessibilityProvider>().voiceNavigation) {
        await examProvider.startListening();
      }
    });
    _secondsRemaining = _calculateInitialSeconds();
    _fetchQuestions();
    _startTimer();
  }

  @override
  void dispose() {
    final examProvider = context.read<ExamAccessibilityProvider>();
    examProvider.removeCommandListener(_handleVoiceCommand);
    examProvider.stopListening();
    examProvider.stopReading();
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _handleVoiceCommand(ExamVoiceCommand command) async {
    switch (command) {
      case SelectOptionCommand():
        final q = _questions[_currentPageIndex];
        final options = q['type'] == 'mcq'
            ? List<String>.from(q['options'] ?? [])
            : <String>['صح', 'خطأ'];

        if (command.optionNumber <= options.length) {
          setState(() {
            _answers[_currentPageIndex] = q['type'] == 'mcq'
                ? command.optionNumber - 1
                : command.optionNumber == 1;
          });
          await context.read<ExamAccessibilityProvider>().readSelectedAnswer(
                command.optionNumber,
                options[command.optionNumber - 1],
              );
        }
        break;
      case NextQuestionCommand():
        await context.read<ExamAccessibilityProvider>().stopReading();
        await context.read<ExamAccessibilityProvider>().confirmCommand('الانتقال إلى السؤال التالي');
        await Future.delayed(const Duration(milliseconds: 200));
        _goToNextQuestion();
        break;
      case PreviousQuestionCommand():
        await context.read<ExamAccessibilityProvider>().stopReading();
        await context.read<ExamAccessibilityProvider>().confirmCommand('الانتقال إلى السؤال السابق');
        await Future.delayed(const Duration(milliseconds: 200));
        _goToPreviousQuestion();
        break;
      case ReadAgainCommand():
        final q = _questions[_currentPageIndex];
        final options = q['type'] == 'mcq'
            ? List<String>.from(q['options'] ?? [])
            : <String>['صح', 'خطأ'];
        await context.read<ExamAccessibilityProvider>().readAgain(
              _currentPageIndex + 1,
              q['question'] ?? '',
              options,
            );
        break;
      case ReadOptionsCommand():
        final q = _questions[_currentPageIndex];
        final options = q['type'] == 'mcq'
            ? List<String>.from(q['options'] ?? [])
            : <String>['صح', 'خطأ'];
        await context.read<ExamAccessibilityProvider>().readOptionsOnly(options);
        break;
      case ReadTimeLeftCommand():
        await context.read<ExamAccessibilityProvider>().readTimeRemaining(_secondsRemaining);
        break;
      case ReadCurrentQuestionNumberCommand():
        await context.read<ExamAccessibilityProvider>().readQuestionNavigation(
              _currentPageIndex + 1,
              _questions.length,
            );
        break;
    }
  }

  int _calculateInitialSeconds() {
    final accessibility = context.read<AccessibilityProvider>();
    final examProvider = context.read<ExamAccessibilityProvider>();
    final originalSeconds = (widget.exam.durationMinutes ?? 30) * 60;
    final adjustedSeconds = examProvider.calculateExtraTimeSeconds(originalSeconds);
    final now = DateTime.now();
    final endTime = widget.exam.endTime == null
        ? null
        : DateTime.tryParse(widget.exam.endTime!);
    if (endTime == null) return adjustedSeconds;
    final endRemaining = endTime.difference(now).inSeconds;
    if (endRemaining <= 0) return 0;
    final finalAdjusted = examProvider.calculateExtraTimeSeconds(
      endRemaining < originalSeconds ? endRemaining : originalSeconds,
    );
    return finalAdjusted;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isSubmitted) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _handleCheatDetection();
    }
  }

  void _handleCheatDetection() {
    _cheatWarnings++;
    if (_cheatWarnings == 1) {
      _showCheatWarning();
    } else if (_cheatWarnings >= 2) {
      _autoSubmitForCheating();
    }
  }

  void _showCheatWarning() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(
            'تحذير غش!',
            style: GoogleFonts.cairo(
              color: Colors.red,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'لقد غادرت شاشة الامتحان. هذا هو الإنذار الأول. في المرة القادمة سيتم سحب الورقة وتصفير الدرجة تلقائياً.',
            style: GoogleFonts.cairo(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'فهمت، سأكمل الامتحان',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _autoSubmitForCheating() async {
    if (_isSubmitted) return;
    _isSubmitted = true;
    _timer?.cancel();

    try {
      await ApiService.addExamResult({
        'studentCode': widget.studentCode,
        'examId': widget.exam.id,
        'department': widget.exam.department,
        'level': widget.exam.level,
        'correct': 0,
        'wrong': _questions.length,
        'total': _questions.length,
        'score': 0.0,
        'submittedAt': DateTime.now().toIso8601String(),
      });
    } catch (_) {}

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(
            'تم سحب الورقة!',
            style: GoogleFonts.cairo(
              color: Colors.red,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'لقد تكررت محاولة مغادرة التطبيق، تم إلغاء امتحانك وتسجيل درجة (صفر).',
            style: GoogleFonts.cairo(),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (context) => StudentDashboardScreen(
                      studentCode: widget.studentCode,
                      department: widget.exam.department,
                      level: widget.exam.level,
                    ),
                  ),
                  (route) => false,
                );
              },
              child: Text(
                'العودة للرئيسية',
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _startTimer() {
    if (_secondsRemaining <= 0) {
      scheduleMicrotask(() => _submitExam(isAutoSubmit: true));
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        _timer?.cancel();
        _submitExam(isAutoSubmit: true);
      }
    });
  }

  String _formatTime(int seconds) {
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  Future<void> _fetchQuestions() async {
    try {
      final exam = await ApiService.getExamById(widget.exam.id);
      List<Map<String, dynamic>> qs = List<Map<String, dynamic>>.from(
        (exam['questions'] ?? []).map((e) => Map<String, dynamic>.from(e)),
      );
      if (qs.isEmpty) {
        qs = [
          ...List.generate(
            widget.exam.tfCount,
            (i) => {
              'type': 'tf',
              'question': 'سؤال صح/خطأ ${i + 1}',
              'correct': 'true',
            },
          ),
          ...List.generate(
            widget.exam.mcqCount,
            (i) => {
              'type': 'mcq',
              'question': 'سؤال اختيار من متعدد ${i + 1}',
              'options': ['اختيار 1', 'اختيار 2', 'اختيار 3', 'اختيار 4'],
              'correctIndex': 0,
            },
          ),
        ];
      }

      qs.shuffle();

      for (var q in qs) {
        if (q['type'] == 'mcq') {
          final options = List<String>.from(q['options'] ?? []);
          final correctIdx =
              int.tryParse((q['correctIndex'] ?? 0).toString()) ?? 0;
          final correctText = options[correctIdx];

          options.shuffle();
          q['options'] = options;
          q['correctIndex'] = options.indexOf(correctText);
        }
      }

      if (mounted) {
        setState(() {
          _questions = qs;
        });
      }
    } catch (_) {}
  }

  void _submitExam({bool isAutoSubmit = false}) async {
    if (_isSubmitted) return;

    if (!isAutoSubmit) {
      final unansweredCount = _questions.length - _answers.length;
      await context.read<ExamAccessibilityProvider>().readExamSubmissionPrompt(unansweredCount);
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: Text(
              'تأكيد تسليم الامتحان',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'أنت على وشك تسليم الامتحان.',
                  style: GoogleFonts.cairo(),
                ),
                if (unansweredCount > 0)
                  Text(
                    'ما زال لديك $unansweredCount سؤال غير مجاب عليه.',
                    style: GoogleFonts.cairo(color: Colors.red),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('إلغاء', style: GoogleFonts.cairo()),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                child: Text(
                  'تسليم الامتحان',
                  style: GoogleFonts.cairo(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );

      if (confirmed != true) {
        return;
      }
    }

    _isSubmitted = true;
    _timer?.cancel();

    int correct = 0;
    int wrong = 0;
    final total = _questions.length;
    for (int i = 0; i < _questions.length; i++) {
      final q = _questions[i];
      final type = (q['type'] ?? '').toString();
      if (type == 'tf') {
        final ans = (_answers[i] as bool?);
        if (ans == null) {
          wrong++;
          continue;
        }
        final correctStr = (q['correct'] ?? '').toString().toLowerCase();
        final corr = correctStr == 'true' || q['answer'] == true;
        if (ans == corr) {
          correct++;
        } else {
          wrong++;
        }
      } else {
        final ans = (_answers[i] as int?);
        if (ans == null) {
          wrong++;
          continue;
        }
        final corrIdx =
            int.tryParse((q['correctIndex'] ?? q['answer'] ?? -1).toString()) ??
                -1;
        if (ans == corrIdx) {
          correct++;
        } else {
          wrong++;
        }
      }
    }

    final score = total > 0 ? (correct * 100.0 / total) : 0.0;

    try {
      await ApiService.addExamResult({
        'studentCode': widget.studentCode,
        'examId': widget.exam.id,
        'department': widget.exam.department,
        'level': widget.exam.level,
        'correct': correct,
        'wrong': wrong,
        'total': total,
        'score': double.parse(score.toStringAsFixed(2)),
        'submittedAt': DateTime.now().toIso8601String(),
      });
    } catch (_) {}

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (context) => StudentDashboardScreen(
          studentCode: widget.studentCode,
          department: widget.exam.department,
          level: widget.exam.level,
        ),
      ),
      (route) => false,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم تسليم الامتحان بنجاح', style: GoogleFonts.cairo()),
        backgroundColor: AppColors.cardGreenIcon,
      ),
    );
  }

  void _goToPreviousQuestion() {
    if (_currentPageIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _goToNextQuestion() {
    if (_currentPageIndex < _questions.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _onPageChanged(int index) async {
    setState(() {
      _currentPageIndex = index;
    });
    context.read<ExamAccessibilityProvider>().updateCurrentQuestion(index);
    await context.read<ExamAccessibilityProvider>().stopReading();
    await Future.delayed(const Duration(milliseconds: 200));
    final q = _questions[index];
    final options = q['type'] == 'mcq'
        ? List<String>.from(q['options'] ?? [])
        : <String>['صح', 'خطأ'];
    await context.read<ExamAccessibilityProvider>().readQuestionNavigation(
          index + 1,
          _questions.length,
        );
    if (context.read<AccessibilityProvider>().userType == UserType.blind) {
      await Future.delayed(const Duration(milliseconds: 400));
      if (mounted) {
        await context.read<ExamAccessibilityProvider>().readCurrentQuestionStructured(
              index + 1,
              q['question'] ?? '',
              options,
            );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final accessibilityProvider = context.watch<AccessibilityProvider>();
    final examAccessibilityProvider = context.watch<ExamAccessibilityProvider>();

    final useLargeButtons = accessibilityProvider.largeButtons;
    final fontScale = accessibilityProvider.fontScale;
    final controlScale = accessibilityProvider.controlScale;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.appBackground,
        appBar: AppBar(
          backgroundColor: context.appSurface,
          elevation: 0,
          leading: AccessibleAction(
            label: 'الخروج من الاختبار وتسليم الإجابات الحالية',
            child: IconButton(
              icon: Icon(LucideIcons.arrowRight, color: context.appText),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => Directionality(
                    textDirection: TextDirection.rtl,
                    child: AlertDialog(
                      title: Text(
                        'تنبيه',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                      ),
                      content: Text(
                        'هل أنت متأكد من الخروج؟ سيتم تسليم إجاباتك الحالية.',
                        style: GoogleFonts.cairo(),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text('إلغاء', style: GoogleFonts.cairo()),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _submitExam();
                          },
                          child: Text(
                            'خروج وتسليم',
                            style: GoogleFonts.cairo(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.exam.subject,
                style: GoogleFonts.cairo(
                  color: context.appText,
                  fontWeight: FontWeight.bold,
                  fontSize: 16 * fontScale,
                ),
              ),
              Text(
                'المؤقت: ${_formatTime(_secondsRemaining)}',
                style: GoogleFonts.cairo(
                  color: _secondsRemaining < 60
                      ? Colors.red
                      : AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 12 * fontScale,
                ),
              ),
            ],
          ),
          actions: [
            if (accessibilityProvider.userType == UserType.blind ||
                accessibilityProvider.voiceNavigation)
              IconButton(
                icon: Icon(
                  examAccessibilityProvider.isListeningForCommands
                      ? LucideIcons.micOff
                      : LucideIcons.mic,
                  color: examAccessibilityProvider.isListeningForCommands
                      ? Colors.red
                      : AppColors.primary,
                ),
                onPressed: () {
                  if (examAccessibilityProvider.isListeningForCommands) {
                    examAccessibilityProvider.stopListening();
                  } else {
                    examAccessibilityProvider.startListening();
                  }
                },
              ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: Text(
                  '${_answers.length} / ${_questions.length}',
                  style: GoogleFonts.cairo(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 14 * fontScale,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            LinearProgressIndicator(
              value: _questions.isEmpty
                  ? 0
                  : _answers.length / _questions.length,
              backgroundColor: AppColors.primary.withValues(alpha: 0.1),
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primary,
              ),
            ),
            Expanded(
              child: _questions.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : PageView.builder(
                      controller: _pageController,
                      itemCount: _questions.length,
                      onPageChanged: _onPageChanged,
                      itemBuilder: (context, index) {
                        final q = _questions[index];
                        final type = (q['type'] ?? '').toString();
                        final title = (q['question'] ?? 'سؤال').toString();
                        final options = type == 'mcq'
                            ? List<String>.from(q['options'] ?? [])
                            : <String>['صح', 'خطأ'];
                        return SingleChildScrollView(
                          padding: EdgeInsets.all(16 * controlScale),
                          child: AccessibleAction(
                            label: 'السؤال رقم ${index + 1}. $title',
                            child: Card(
                              margin: EdgeInsets.zero,
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(16 * controlScale),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        CircleAvatar(
                                          radius: 12 * controlScale,
                                          backgroundColor: AppColors.primary,
                                          child: Text(
                                            '${index + 1}',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12 * fontScale,
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: 12 * controlScale),
                                        Expanded(
                                          child: Text(
                                            title,
                                            style: GoogleFonts.cairo(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15 * fontScale,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () {
                                            context.read<ExamAccessibilityProvider>().readCurrentQuestionStructured(
                                              index + 1,
                                              title,
                                              options,
                                            );
                                          },
                                          icon: const Icon(LucideIcons.volume2),
                                          iconSize: 18 * controlScale,
                                          tooltip: 'اقرأ السؤال',
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 16 * controlScale),
                                    if (type == 'tf')
                                      _buildTFOptions(
                                        index,
                                        useLargeButtons,
                                        fontScale,
                                        controlScale,
                                      )
                                    else
                                      _buildMCQOptions(
                                        index,
                                        options,
                                        useLargeButtons,
                                        fontScale,
                                        controlScale,
                                      ),
                                    SizedBox(height: 24 * controlScale),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ElevatedButton.icon(
                                            onPressed: _goToPreviousQuestion,
                                            icon: const Icon(LucideIcons.arrowRight),
                                            label: Text(
                                              'السابق',
                                              style: GoogleFonts.cairo(),
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              padding: EdgeInsets.symmetric(vertical: 12 * controlScale),
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: 16 * controlScale),
                                        Expanded(
                                          child: ElevatedButton.icon(
                                            onPressed: _goToNextQuestion,
                                            icon: const Icon(LucideIcons.arrowLeft),
                                            label: Text(
                                              'التالي',
                                              style: GoogleFonts.cairo(),
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              padding: EdgeInsets.symmetric(vertical: 12 * controlScale),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: EdgeInsets.all(16 * controlScale),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitExam,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: EdgeInsets.symmetric(vertical: 16 * controlScale),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 4,
                  ),
                  child: Text(
                    'إنهاء وتسليم الاختبار',
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16 * fontScale,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTFOptions(
    int index,
    bool useLargeButtons,
    double fontScale,
    double controlScale,
  ) {
    return Column(
      children: [
        _buildOptionTile(
          title: 'صح',
          value: true,
          groupValue: _answers[index],
          onChanged: (v) async {
            setState(() {
              _answers[index] = v;
            });
            await context.read<ExamAccessibilityProvider>().readSelectedAnswer(1, 'صح');
          },
          useLargeButtons: useLargeButtons,
          fontScale: fontScale,
          controlScale: controlScale,
        ),
        SizedBox(height: useLargeButtons ? 12 : 8),
        _buildOptionTile(
          title: 'خطأ',
          value: false,
          groupValue: _answers[index],
          onChanged: (v) async {
            setState(() {
              _answers[index] = v;
            });
            await context.read<ExamAccessibilityProvider>().readSelectedAnswer(2, 'خطأ');
          },
          useLargeButtons: useLargeButtons,
          fontScale: fontScale,
          controlScale: controlScale,
        ),
      ],
    );
  }

  Widget _buildMCQOptions(
    int index,
    List<String> options,
    bool useLargeButtons,
    double fontScale,
    double controlScale,
  ) {
    return Column(
      children: List.generate(options.length, (i) {
        return Padding(
          padding: EdgeInsets.only(bottom: useLargeButtons ? 12 : 8),
          child: _buildOptionTile(
            title: options[i],
            value: i,
            groupValue: _answers[index],
            onChanged: (v) async {
              setState(() {
                _answers[index] = v;
              });
              await context.read<ExamAccessibilityProvider>().readSelectedAnswer(i + 1, options[i]);
            },
            useLargeButtons: useLargeButtons,
            fontScale: fontScale,
            controlScale: controlScale,
          ),
        );
      }),
    );
  }

  Widget _buildOptionTile({
    required String title,
    required dynamic value,
    required dynamic groupValue,
    required Function(dynamic) onChanged,
    required bool useLargeButtons,
    required double fontScale,
    required double controlScale,
  }) {
    final isSelected = value == groupValue;
    return AccessibleAction(
      label: 'خيار إجابة $title${isSelected ? '. محدد حالياً' : ''}',
      child: InkWell(
        onTap: () => onChanged(value),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: useLargeButtons ? 20 * controlScale : 16 * controlScale,
            vertical: useLargeButtons ? 16 * controlScale : 12 * controlScale,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.05)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.inputBorder,
              width: useLargeButtons ? 2.5 : 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: useLargeButtons ? 28 * controlScale : 20 * controlScale,
                height: useLargeButtons ? 28 * controlScale : 20 * controlScale,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? AppColors.primary : context.appTextLight,
                    width: useLargeButtons ? 3 : 2,
                  ),
                ),
                child: isSelected
                    ? Center(
                        child: Container(
                          width: useLargeButtons ? 14 * controlScale : 10 * controlScale,
                          height: useLargeButtons ? 14 * controlScale : 10 * controlScale,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primary,
                          ),
                        ),
                      )
                    : null,
              ),
              SizedBox(width: useLargeButtons ? 16 * controlScale : 12 * controlScale),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.cairo(
                    color: isSelected ? AppColors.primary : context.appText,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 14 * fontScale,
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
