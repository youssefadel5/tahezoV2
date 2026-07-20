const { onDocumentUpdated } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

initializeApp();
const db = getFirestore();
const messaging = getMessaging();

/**
 * بتشتغل تلقائيًا كل ما حد يعدّل عنصر (item) جوه أي كوبل.
 * لو الحاجة اتحولت من "لسه" لـ "اتجابت"، بتبعت إشعار للشريك التاني.
 */
exports.notifyPartnerOnBought = onDocumentUpdated(
  'couples/{coupleId}/items/{itemId}',
  async (event) => {
    const before = event.data.before.data();
    const after = event.data.after.data();

    // بنهتم بس بالحالة اللي الحاجة اتحولت فيها من "متبقي" لـ "اتجابت"
    if (before.bought === after.bought || after.bought !== true) {
      return null;
    }

    const { coupleId } = event.params;

    const coupleSnap = await db.collection('couples').doc(coupleId).get();
    if (!coupleSnap.exists) return null;
    const couple = coupleSnap.data();

    // نحدد مين اللي المفروض ياخد الإشعار (اللي مش هو اللي علّم)
    const boughtByRole = after.ownerRole; // 'groom' أو 'bride'
    const recipientUid =
      boughtByRole === 'groom' ? couple.brideUid : couple.groomUid;

    if (!recipientUid) return null;

    const userSnap = await db.collection('users').doc(recipientUid).get();
    const fcmToken = userSnap.data()?.fcmToken;
    if (!fcmToken) return null;

    const boughtByName = after.boughtByName || 'شريكك';

    await messaging.send({
      token: fcmToken,
      notification: {
        title: 'حاجة جديدة اتجابت 🎉',
        body: `${boughtByName} جاب "${after.name}" من قسم ${after.category}`,
      },
      data: {
        coupleId,
        category: after.category,
      },
    });

    return null;
  }
);
