import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'services/notification_service.dart';
import 'screens/login_screen.dart';
import 'screens/role_selection_screen.dart';
import 'screens/home_screen.dart';
import 'screens/email_verification_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('✅ Firebase initialized successfully!');
  } catch (e) {
    print('❌ Firebase initialization error: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Tazbeet F Lazez',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7C4DFF),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F5FB),
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
          scrolledUnderElevation: 2,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        textTheme: const TextTheme().apply(fontSizeFactor: 1.0),
      ),
      // بيخلي كل النصوص تتظبط من اليمين للشمال
      builder: (context, child) {
        return Directionality(textDirection: TextDirection.rtl, child: child!);
      },
      home: const AuthGate(),
      debugShowCheckedModeBanner: false,
    );
  }
}

/// البوابة الرئيسية: بتقرر تعرض إيه حسب حالة تسجيل الدخول والدور والربط
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final _auth = AuthService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _auth.authStateChanges,
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScreen();
        }

        final user = authSnapshot.data;
        if (user == null) {
          return const LoginScreen();
        }

        // لو دخل بإيميل وباسورد ولسه ماأكدش الإيميل، نوقفه هنا
        if (_auth.needsEmailVerification) {
          return EmailVerificationScreen(onVerified: () => setState(() {}));
        }

        // المستخدم مسجل دخول ومتحقق، نتابع بروفايله على Firestore
        final firestore = FirestoreService();
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: firestore.userStream(user.uid),
          builder: (context, userSnapshot) {
            if (!userSnapshot.hasData) {
              return const _LoadingScreen();
            }

            // لو البروفايل مش موجود (أول مرة يدخل بجوجل مثلاً)، نعمله تلقائيًا
            if (!userSnapshot.data!.exists) {
              firestore.createUserProfile(user.uid, user.email ?? '');
              return const _LoadingScreen();
            }

            final data = userSnapshot.data!.data()!;
            final role = data['role'] as String?;
            final coupleId = data['coupleId'] as String?;

            if (role == null) {
              return const RoleSelectionScreen();
            }
            if (coupleId == null) {
              // حالة نادرة لحسابات قديمة قبل التحديث: نعمله كوبل فردي تلقائيًا
              firestore.setRoleAndCreateSoloCouple(user.uid, role);
              return const _LoadingScreen();
            }
            // بنسجل توكن الإشعارات مرة واحدة لما يبقى عنده كوبل
            NotificationService().registerToken(user.uid);
            return HomeScreen(coupleId: coupleId, myRole: role);
          },
        );
      },
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2D1B4E), Color(0xFF6A3093), Color(0xFFC0447E)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFE29F), Color(0xFFFFA99F)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.favorite_rounded,
                    size: 46,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 24),
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [Color(0xFFFFE29F), Color(0xFFFFA99F)],
                  ).createShader(bounds),
                  child: const Text(
                    'Tagheez F Lazez',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
