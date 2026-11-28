import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../state/scope.dart';
import 'setup_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  Future<void> _start(BuildContext context) async {
    final app = context.app;
    if (app.profileExists) {
      await app.enterApp();
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const SetupScreen()));
    }
  }

  Future<void> _login(BuildContext context) async {
    final app = context.app;
    if (app.profileExists) {
      await app.enterApp();
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('تسجيل الدخول', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
        content: const Text(
            'التطبيق بيشتغل بدون إنترنت وبدون حساب، وبياناتك محفوظة على جهازك فقط. '
            'لو عندك نسخة احتياطية، ابدأ الإعداد وبعدها استعدها من المزيد > النسخ الاحتياطي.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('إغلاق')),
          TextButton(
            onPressed: () {
              Navigator.pop(c);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const SetupScreen()));
            },
            child: const Text('ابدأ الإعداد', style: TextStyle(color: kGreen, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [kSplashTop, kSplashBottom],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              left: -60,
              top: 180,
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                    shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.05)),
              ),
            ),
            Positioned(
              right: -50,
              bottom: 120,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                    shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.05)),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    const Spacer(flex: 3),
                    const _WalletArt(),
                    const SizedBox(height: 36),
                    const Text('إدارة مصاريفك',
                        style: TextStyle(
                            color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, height: 1.3)),
                    const Text('بكل سهولة',
                        style: TextStyle(
                            color: Colors.white, fontSize: 24, fontWeight: FontWeight.w600, height: 1.4)),
                    const SizedBox(height: 18),
                    Text('تابع نفقاتك، خطط لمستقبلك،\nوحقق أهدافك المالية',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: 14.5,
                            height: 1.7)),
                    const Spacer(flex: 4),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: kSplashTop,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () => _start(context),
                        child: const Text('ابدأ الآن'),
                      ),
                    ),
                    const SizedBox(height: 18),
                    GestureDetector(
                      onTap: () => _login(context),
                      child: Text.rich(
                        TextSpan(
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13),
                          children: const [
                            TextSpan(text: 'لديك حساب بالفعل؟ '),
                            TextSpan(
                                text: 'تسجيل الدخول',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletArt extends StatelessWidget {
  const _WalletArt();
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      height: 130,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 8,
            top: 26,
            child: Container(
              width: 112,
              height: 92,
              decoration: BoxDecoration(
                color: const Color(0xFF0FA876),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF7FE0BE), width: 4),
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(left: 10),
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B7A56),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 6,
            child: Container(
              width: 74,
              height: 40,
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: const Color(0xFF7FE0BE), width: 4),
                  left: BorderSide(color: const Color(0xFF7FE0BE), width: 4),
                ),
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(24)),
              ),
            ),
          ),
          Positioned(
            right: 4,
            bottom: 2,
            child: Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF7FE0BE), width: 4),
              ),
              child: const Icon(Icons.attach_money, color: kGreen, size: 34),
            ),
          ),
          Positioned(
            right: 28,
            top: 0,
            child: Icon(Icons.wb_twilight, color: const Color(0xFFFFD84D), size: 30),
          ),
        ],
      ),
    );
  }
}
