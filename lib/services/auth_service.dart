import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  /// هل المستخدم داخل بإيميل وباسورد عادي (يحتاج تحقق) ولا بجوجل (متحقق أوتوماتيك)
  bool get needsEmailVerification {
    final user = _auth.currentUser;
    if (user == null) return false;
    final isPasswordUser =
        user.providerData.any((p) => p.providerId == 'password');
    return isPasswordUser && !user.emailVerified;
  }

  Future<String?> signUp(String email, String password) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      await credential.user?.sendEmailVerification();
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapError(e);
    }
  }

  Future<String?> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapError(e);
    }
  }

  /// تسجيل دخول بحساب جوجل - متحقق تلقائيًا، مش محتاج تأكيد إيميل
  Future<String?> signInWithGoogle() async {
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return 'تم إلغاء تسجيل الدخول بجوجل';
      }
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      await _auth.signInWithCredential(credential);
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapError(e);
    } catch (e) {
      return 'حصل خطأ في تسجيل الدخول بجوجل، حاول تاني';
    }
  }

  Future<void> resendVerificationEmail() async {
    await _auth.currentUser?.sendEmailVerification();
  }

  /// بيعمل reload لبيانات المستخدم ويرجع هل الإيميل اتأكد ولا لسه
  Future<bool> checkEmailVerified() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  String _mapError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'الإيميل ده مستخدم قبل كده';
      case 'invalid-email':
        return 'صيغة الإيميل غلط';
      case 'weak-password':
        return 'الباسورد لازم يكون 6 حروف على الأقل';
      case 'user-not-found':
        return 'مفيش حساب بالإيميل ده';
      case 'wrong-password':
      case 'invalid-credential':
        return 'الإيميل أو الباسورد غلط';
      case 'account-exists-with-different-credential':
        return 'الإيميل ده مسجل بطريقة تانية (إيميل وباسورد مثلاً)';
      default:
        return 'حصل خطأ، حاول تاني (${e.code})';
    }
  }
}
