import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../constants/theme.dart';
import '../services/api_service.dart';
import '../services/attendance_accessibility_service.dart';
import '../providers/accessibility_provider.dart';
import '../providers/attendance_accessibility_provider.dart';

class StudentAttendanceScreen extends StatefulWidget {
  final String studentName;
  final String studentCode;
  final String department;
  final String level;
  final String studentStatus;

  const StudentAttendanceScreen({
    super.key,
    required this.studentName,
    required this.studentCode,
    required this.department,
    required this.level,
    required this.studentStatus,
  });

  @override
  State<StudentAttendanceScreen> createState() =>
      _StudentAttendanceScreenState();
}

class _StudentAttendanceScreenState extends State<StudentAttendanceScreen> {
  final MobileScannerController _cameraController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _isCameraPermissionGranted = false;
  final TextEditingController _codeController = TextEditingController();
  final AttendanceAccessibilityService _ttsService =
      AttendanceAccessibilityService();

  @override
  void initState() {
    super.initState();
    _codeController.addListener(() {
      Provider.of<AttendanceAccessibilityProvider>(context, listen: false)
          .setPin(_codeController.text);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Provider.of<AttendanceAccessibilityProvider>(context,
              listen: false)
          .loadSettings();
    });
  }

  @override
  void dispose() {
    _codeController.dispose();
    _cameraController.dispose();
    super.dispose();
  }

  void _handleAttendance(String payload) async {
    String lectureId = '';
    final raw = payload.trim();
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);

    if (raw.isEmpty) {
      final msg = 'الرجاء إدخال الرمز';
      messenger.showSnackBar(
        SnackBar(
          content: Text(msg, style: GoogleFonts.cairo()),
          backgroundColor: Colors.red,
        ),
      );
      await _ttsService.speakError(msg);
      return;
    }

    try {
      final uri = Uri.tryParse(raw);
      if (uri != null && uri.queryParameters.containsKey('lectureId')) {
        lectureId = uri.queryParameters['lectureId']!;
      }
      if (lectureId.isEmpty) {
        final isDigits = RegExp(r'^[0-9]+$').hasMatch(raw);
        if (isDigits) {
          try {
            final data = await ApiService.resolveSession(raw);
            lectureId = (data['lectureId'] ?? '').toString();
          } catch (_) {}
        }
      }
    } catch (_) {}

    if (lectureId.isEmpty) {
      final msg = 'رمز غير صالح';
      messenger.showSnackBar(
        SnackBar(
          content: Text(msg, style: GoogleFonts.cairo()),
          backgroundColor: Colors.red,
        ),
      );
      await _ttsService.speakError(msg);
      return;
    }

    // Geofencing Logic (Mock)
    // In a real app, use Geolocator.getCurrentPosition() and compare with teacher's location
    bool isInRange = true; // For demonstration, assume in range
    if (!isInRange) {
      final msg = 'عذراً، يجب أن تكون داخل القاعة لتسجيل الحضور';
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            msg,
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: Colors.red,
        ),
      );
      await _ttsService.speakError(msg);
      return;
    }

    try {
      final activeLevelId = '${widget.department}__${widget.level}';
      // In a real scenario, subjectId would come from the session data or QR payload
      // For mock, we'll assume a placeholder or match it from somewhere
      final subjectId = 'MOCK-SUBJECT';
      final teacherId = 'teacher-1'; // Mock teacher

      await ApiService.markAttendance(
        lectureId: lectureId,
        studentId: widget.studentCode,
        name: widget.studentName,
        department: widget.department,
        level: widget.level,
        status: widget.studentStatus,
        levelId: activeLevelId,
        subjectId: subjectId,
        teacherId: teacherId,
      );

      messenger.showSnackBar(
        SnackBar(
          content: Text('تم تسجيل الحضور بنجاح', style: GoogleFonts.cairo()),
          backgroundColor: AppColors.cardGreenIcon,
        ),
      );
      await _ttsService.speakSuccess();
      nav.pop();
    } catch (_) {
      final msg = 'خطأ في الاتصال بالخادم';
      messenger.showSnackBar(
        SnackBar(
          content: Text(msg, style: GoogleFonts.cairo()),
          backgroundColor: Colors.red,
        ),
      );
      await _ttsService.speakError(msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accessibilityProvider = context.watch<AccessibilityProvider>();
    final attendanceAccessibilityProvider =
        context.watch<AttendanceAccessibilityProvider>();

    final double fontScale = accessibilityProvider.fontScale;
    final controlScale = accessibilityProvider.controlScale;

    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        backgroundColor: context.appSurface,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'تسجيل الحضور',
          style: GoogleFonts.cairo(
            color: context.appText,
            fontWeight: FontWeight.bold,
            fontSize: 18 * fontScale,
          ),
        ),
        leading: IconButton(
          icon: Icon(LucideIcons.arrowRight, color: context.appText),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20 * controlScale),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Text
            Text(
              accessibilityProvider.userType == UserType.blind
                  ? 'اختر طريقة تسجيل الحضور: مسح رمز QR أو إدخال كود الجلسة'
                  : 'وجه الكاميرا نحو رمز QR المعروض في القاعة للتسجيل حضورك',
              style: GoogleFonts.cairo(
                fontSize: 14 * fontScale,
                color: context.appTextLight,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 24 * controlScale),

            // Camera Area / Permission Request
            Semantics(
              label: 'منطقة مسح رمز QR',
              child: Container(
                height: 300 * controlScale,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.appBorder),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: context.isDarkMode ? 0.18 : 0.03,
                      ),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    children: [
                      if (_isCameraPermissionGranted)
                        MobileScanner(
                          controller: _cameraController,
                          onDetect: (capture) {
                            final List<Barcode> barcodes = capture.barcodes;
                            for (final barcode in barcodes) {
                              if (barcode.rawValue != null) {
                                _handleAttendance(barcode.rawValue!);
                                _cameraController.stop();
                                break;
                              }
                            }
                          },
                        )
                      else
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                LucideIcons.scanLine,
                                size: 48 * controlScale,
                                color: Colors.grey[400],
                              ),
                              SizedBox(height: 16 * controlScale),
                              ElevatedButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _isCameraPermissionGranted = true;
                                  });
                                },
                                icon: Icon(LucideIcons.camera,
                                    size: 18 * controlScale),
                                label: Text(
                                  'السماح باستخدام الكاميرا',
                                  style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14 * fontScale,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 24 * controlScale,
                                    vertical: 12 * controlScale,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Overlay Guide
                      if (_isCameraPermissionGranted)
                        Center(
                          child: Container(
                            width: 200 * controlScale,
                            height: 200 * controlScale,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: AppColors.primary,
                                width: 2,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            SizedBox(height: 32 * controlScale),

            // Manual Entry Section
            Text(
              'أو أدخل رمز الجلسة يدوياً',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 16 * fontScale,
                color: context.appText,
              ),
              textAlign: TextAlign.center,
            ),
            Text(
              'في حالة تعذر مسح الرمز، اطلب رمز الجلسة من المحاضر',
              style: GoogleFonts.cairo(
                fontSize: 12 * fontScale,
                color: context.appTextLight,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 16 * controlScale),

            Row(
              children: [
                // Voice Button
                if (attendanceAccessibilityProvider.useVoiceCommands ||
                    accessibilityProvider.userType == UserType.blind)
                  Semantics(
                    label: 'إدخال كود الحضور بالصوت',
                    child: IconButton.filled(
                      onPressed: () async {
                        if (attendanceAccessibilityProvider.isListening) {
                          attendanceAccessibilityProvider.stopListening();
                        } else {
                          final started =
                              await attendanceAccessibilityProvider
                                  .startListening();
                          if (!started && mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'لم يتم منح إذن استخدام الميكروفون',
                                  style: GoogleFonts.cairo(),
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                      icon: Icon(
                        attendanceAccessibilityProvider.isListening
                            ? LucideIcons.micOff
                            : LucideIcons.mic,
                        size: 24 * controlScale,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor:
                            attendanceAccessibilityProvider.isListening
                                ? Colors.red
                                : AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.all(16 * controlScale),
                      ),
                    ),
                  ),
                if (attendanceAccessibilityProvider.useVoiceCommands ||
                    accessibilityProvider.userType == UserType.blind)
                  SizedBox(width: 12 * controlScale),
                // Register Button
                Semantics(
                  label: 'تسجيل الحضور',
                  child: ElevatedButton(
                    onPressed: () =>
                        _handleAttendance(_codeController.text.trim()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(
                        horizontal: 24 * controlScale,
                        vertical: 16 * controlScale,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'تسجيل',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 16 * fontScale,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 12 * controlScale),
                // Input Field
                Expanded(
                  child: Semantics(
                    label: 'حقل إدخال كود الحضور',
                    child: TextField(
                      controller: _codeController,
                      textAlign: TextAlign.right,
                      keyboardType: TextInputType.number,
                      style: GoogleFonts.cairo(fontSize: 18 * fontScale),
                      decoration: InputDecoration(
                        hintText: 'أدخل رمز الجلسة هنا...',
                        hintStyle: GoogleFonts.cairo(
                          color: Colors.grey[400],
                          fontSize: 16 * fontScale,
                        ),
                        filled: true,
                        fillColor: context.appSurface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey[200]!),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey[200]!),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.primary),
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16 * controlScale,
                          vertical: 16 * controlScale,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: 32 * controlScale),

            // Instructions Card
            Container(
              padding: EdgeInsets.all(16 * controlScale),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F9FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBAE6FD)),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.info,
                      color: const Color(0xFF0284C7),
                      size: 24 * controlScale),
                  SizedBox(width: 12 * controlScale),
                  Expanded(
                    child: Text(
                      'تأكد من تفعيل خدمة الموقع والكاميرا لضمان تسجيل الحضور بنجاح.',
                      style: GoogleFonts.cairo(
                        fontSize: 12 * fontScale,
                        color: const Color(0xFF0369A1),
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
