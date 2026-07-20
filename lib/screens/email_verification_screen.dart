import 'dart:async';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class EmailVerificationScreen extends StatefulWidget {
  final VoidCallback onVerified;
  const EmailVerificationScreen({super.key, required this.onVerified});

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  final _auth = AuthService();
  bool _checking = false;
  bool _sending = false;
  String? _message;
  Timer? _autoCheckTimer;

  @override
  void initState() {
    super.initState();
    // بيتأكد أوتوماتيك كل 5 ثواني هل المستخدم دوس على رابط التأكيد ولا لسه
    _autoCheckTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      final verified = await _auth.checkEmailVerified();
      if (verified && mounted) {
        _autoCheckTimer?.cancel();
        widget.onVerified();
      }
    });
  }

  @override
  void dispose() {
    _autoCheckTimer?.cancel();
    super.dispose();
  }

  Future<void> _resend() async {
    setState(() {
      _sending = true;
      _message = null;
    });
    try {
      await _auth.resendVerificationEmail();
      setState(() => _message = 'تم إرسال رابط التأكيد تاني على إيميلك');
    } catch (e) {
      setState(() => _message = 'حصل خطأ، حاول تاني بعد شوية');
    }
    setState(() => _sending = false);
  }

  Future<void> _checkNow() async {
    setState(() => _checking = true);
    final verified = await _auth.checkEmailVerified();
    if (!mounted) return;
    setState(() => _checking = false);
    if (verified) {
      widget.onVerified();
    } else {
      setState(() {
        _message = 'لسه ماأكدتش الإيميل، دوس على الرابط اللي بعتناهولك';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = _auth.currentUser?.email ?? '';
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2D1B4E), Color(0xFF6A3093), Color(0xFFC0447E)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.mark_email_unread_rounded,
                    size: 70,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'أكّد إيميلك الأول',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'بعتنا رابط تأكيد على:\n$email',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 30),
                  if (_message != null) ...[
                    Text(
                      _message!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _checking ? null : _checkNow,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: _checking
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text(
                              'أكدت الإيميل، كمّل',
                              style: TextStyle(
                                color: Color(0xFF2D1B4E),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _sending ? null : _resend,
                    child: Text(
                      _sending ? 'جاري الإرسال...' : 'ابعت الرابط تاني',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  TextButton(
                    onPressed: () => AuthService().signOut(),
                    child: const Text(
                      'خروج',
                      style: TextStyle(color: Colors.white70),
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
