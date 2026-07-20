import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/item.dart';
import '../data/default_items.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;

  // ---------- المستخدم ----------
  Future<void> createUserProfile(String uid, String email) {
    return _db.collection('users').doc(uid).set({
      'email': email.trim().toLowerCase(),
      'role': null,
      'coupleId': null,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> userStream(String uid) {
    return _db.collection('users').doc(uid).snapshots();
  }

  /// بتتنادى أول ما المستخدم يختار عريس أو عروسة. بتعمله "كوبل" خاص بيه
  /// فورًا (لسه شريكه مربوطش) وتزرع كل القوايم الافتراضية جواه، عشان
  /// يقدر يستخدم قايمته على طول من غير ما يستنى حد.
  Future<void> setRoleAndCreateSoloCouple(String uid, String role) async {
    final userRef = _db.collection('users').doc(uid);
    final userDoc = await userRef.get();
    final existingCoupleId = userDoc.data()?['coupleId'] as String?;

    if (existingCoupleId != null) {
      // عنده كوبل بالفعل (نادرة، بس للأمان)، بس نحدّث الدور
      await userRef.update({'role': role});
      return;
    }

    final coupleRef = _db.collection('couples').doc();
    final batch = _db.batch();
    batch.set(coupleRef, {
      'groomUid': role == 'groom' ? uid : null,
      'brideUid': role == 'bride' ? uid : null,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(userRef, {'role': role, 'coupleId': coupleRef.id});
    await batch.commit();

    await _seedDefaultItems(coupleRef.id);
  }

  /// بيرجع true لو شريك الدور التاني (مش أنا) مربوط فعلاً بالكوبل ده
  Stream<bool> partnerLinkedStream(String coupleId, String myRole) {
    return _db.collection('couples').doc(coupleId).snapshots().map((doc) {
      if (!doc.exists) return false;
      final data = doc.data()!;
      final partnerUid =
          myRole == 'groom' ? data['brideUid'] : data['groomUid'];
      return partnerUid != null;
    });
  }

  /// بيرجع الـ OneSignal Player ID بتاع الشريك (مش أنا)، عشان نبعتله إشعار
  Future<String?> getPartnerPlayerId(String coupleId, String myRole) async {
    final coupleDoc = await _db.collection('couples').doc(coupleId).get();
    if (!coupleDoc.exists) return null;
    final data = coupleDoc.data()!;
    final partnerUid =
        myRole == 'groom' ? data['brideUid'] : data['groomUid'];
    if (partnerUid == null) return null;

    final userDoc = await _db.collection('users').doc(partnerUid).get();
    return userDoc.data()?['oneSignalId'] as String?;
  }

  // ---------- ربط الشريك ----------
  /// بيربط شريك جديد بالكوبل الحالي بتاعي (اللي اتعمل فورًا وقت اختيار
  /// الدور). بيرجع null لو نجح، أو رسالة خطأ بالعربي لو في مشكلة
  Future<String?> linkPartner({
    required String myUid,
    required String myCoupleId,
    required String myRole,
    required String partnerEmail,
  }) async {
    final email = partnerEmail.trim().toLowerCase();
    final query = await _db
        .collection('users')
        .where('email', isEqualTo: email)
        .limit(1)
        .get();

    if (query.docs.isEmpty) {
      return 'مفيش حساب بالإيميل ده. لازم شريكك يعمل حساب الأول';
    }

    final partnerDoc = query.docs.first;
    final partnerUid = partnerDoc.id;
    final partnerData = partnerDoc.data();
    final partnerRole = partnerData['role'];
    final partnerCoupleId = partnerData['coupleId'] as String?;

    if (partnerUid == myUid) {
      return 'متقدرش تربط نفسك بنفسك 🙂';
    }
    if (partnerRole == null) {
      return 'شريكك لسه ماختارش عريس ولا عروسة';
    }
    if (partnerRole == myRole) {
      return 'شريكك مسجل بنفس نوعك، لازم واحد عريس والتاني عروسة';
    }

    // لو شريكك عنده كوبل وفيه شريك تاني مربوط بيه بالفعل (يعني مرتبط فعليًا
    // بحد تاني مش بس عنده كوبل فردي لوحده)
    if (partnerCoupleId != null) {
      final partnerCoupleDoc =
          await _db.collection('couples').doc(partnerCoupleId).get();
      final pData = partnerCoupleDoc.data();
      dynamic otherSideUid;
      if (partnerRole == 'groom') {
        otherSideUid = pData?['brideUid'];
      } else {
        otherSideUid = pData?['groomUid'];
      }
      if (otherSideUid != null) {
        return 'الحساب ده مرتبط بشريك تاني بالفعل';
      }
    }

    final batch = _db.batch();
    final fieldToSet = myRole == 'groom' ? 'brideUid' : 'groomUid';
    batch.update(_db.collection('couples').doc(myCoupleId), {
      fieldToSet: partnerUid,
    });
    batch.update(_db.collection('users').doc(partnerUid), {
      'coupleId': myCoupleId,
    });
    await batch.commit();
    return null;
  }

  /// بيفك الارتباط بين العريس والعروسة. أنا بفضل بقايمتي وكوبلي زي ما هو،
  /// وشريكي بياخد كوبل فردي جديد يقدر يبدأ بيه من تاني (قايمته الأصلية
  /// عندي بتفضل موجودة، مجرد مش هو اللي مرتبط بيها تاني)
  Future<void> unlinkPartner({
    required String coupleId,
    required String myRole,
  }) async {
    final coupleDoc = await _db.collection('couples').doc(coupleId).get();
    if (!coupleDoc.exists) return;
    final data = coupleDoc.data()!;
    final partnerRole = myRole == 'groom' ? 'bride' : 'groom';
    final partnerUid =
        myRole == 'groom' ? data['brideUid'] : data['groomUid'];

    final fieldToClear = myRole == 'groom' ? 'brideUid' : 'groomUid';
    await _db.collection('couples').doc(coupleId).update({
      fieldToClear: null,
    });

    if (partnerUid != null) {
      // شريكي ياخد كوبل فردي جديد يبدأ بيه من الأول
      final newCoupleRef = _db.collection('couples').doc();
      final batch = _db.batch();
      batch.set(newCoupleRef, {
        'groomUid': partnerRole == 'groom' ? partnerUid : null,
        'brideUid': partnerRole == 'bride' ? partnerUid : null,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.update(_db.collection('users').doc(partnerUid), {
        'coupleId': newCoupleRef.id,
      });
      await batch.commit();
      await _seedDefaultItems(newCoupleRef.id);
    }
  }

  Future<void> _seedDefaultItems(String coupleId) async {
    final itemsRef =
        _db.collection('couples').doc(coupleId).collection('items');
    final existing = await itemsRef.limit(1).get();
    if (existing.docs.isNotEmpty) return;

    final batch = _db.batch();
    groomCategories.forEach((category, items) {
      for (final name in items) {
        batch.set(itemsRef.doc(), {
          'name': name,
          'category': category,
          'ownerRole': 'groom',
          'bought': false,
          'boughtByName': null,
          'boughtAt': null,
        });
      }
    });
    brideCategories.forEach((category, items) {
      for (final name in items) {
        batch.set(itemsRef.doc(), {
          'name': name,
          'category': category,
          'ownerRole': 'bride',
          'bought': false,
          'boughtByName': null,
          'boughtAt': null,
        });
      }
    });
    await batch.commit();
  }

  /// بتجيب أي حاجة جديدة في القايمة الافتراضية (default_items.dart) لسه مش
  /// موجودة عند الكوبل ده، من غير ما تكرر أو تلمس اللي اتعلّم عليه بالفعل.
  /// بترجع عدد الحاجات الجديدة اللي اتضافت.
  Future<int> syncMissingDefaultItems(String coupleId) async {
    final itemsRef =
        _db.collection('couples').doc(coupleId).collection('items');
    final existingSnap = await itemsRef.get();

    final existingKeys = existingSnap.docs.map((d) {
      final data = d.data();
      return '${data['ownerRole']}|${data['category']}|${data['name']}';
    }).toSet();

    final batch = _db.batch();
    int addedCount = 0;

    void addMissing(Map<String, List<String>> categories, String role) {
      categories.forEach((category, items) {
        for (final name in items) {
          final key = '$role|$category|$name';
          if (!existingKeys.contains(key)) {
            batch.set(itemsRef.doc(), {
              'name': name,
              'category': category,
              'ownerRole': role,
              'bought': false,
              'boughtByName': null,
              'boughtAt': null,
            });
            addedCount++;
          }
        }
      });
    }

    addMissing(groomCategories, 'groom');
    addMissing(brideCategories, 'bride');

    if (addedCount > 0) {
      await batch.commit();
    }
    return addedCount;
  }

  // ---------- الحاجات ----------
  Stream<List<WeddingItem>> itemsStream(String coupleId) {
    return _db
        .collection('couples')
        .doc(coupleId)
        .collection('items')
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => WeddingItem.fromMap(d.id, d.data())).toList());
  }

  Future<void> toggleBought(
    String coupleId,
    String itemId,
    bool bought,
    String byName,
  ) {
    return _db
        .collection('couples')
        .doc(coupleId)
        .collection('items')
        .doc(itemId)
        .update({
      'bought': bought,
      'boughtByName': bought ? byName : null,
      'boughtAt': bought ? FieldValue.serverTimestamp() : null,
    });
  }

  Future<void> addCustomItem(
    String coupleId,
    String name,
    String category,
    String ownerRole,
  ) {
    return _db.collection('couples').doc(coupleId).collection('items').add({
      'name': name,
      'category': category,
      'ownerRole': ownerRole,
      'bought': false,
      'boughtByName': null,
      'boughtAt': null,
    });
  }

  Future<void> deleteItem(String coupleId, String itemId) {
    return _db
        .collection('couples')
        .doc(coupleId)
        .collection('items')
        .doc(itemId)
        .delete();
  }
}
