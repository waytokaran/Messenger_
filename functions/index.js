const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

// 🔑 Consistent chatId generation
function generateChatId(uid1, uid2) {
  return uid1 < uid2 ? `${uid1}_${uid2}` : `${uid2}_${uid1}`;
}

exports.sendPrivateMessage = functions.https.onCall(async (data, context) => {
  const senderId = context.auth?.uid;
  const receiverId = data.receiverId;
  const text = data.text?.trim();

  if (!senderId || !receiverId || !text) {
    throw new functions.https.HttpsError('invalid-argument', 'Missing required fields');
  }

  const timestamp = admin.firestore.Timestamp.now();
  const chatId = generateChatId(senderId, receiverId);

  // 1. Save message in subcollection
  await db.collection('private_chats')
    .doc(chatId)
    .collection('messages')
    .add({
      text,
      senderId,
      receiverId,
      createdAt: timestamp,
      delivered: false,
      seen: false,
    });

  // 2. Update recent_chats for sender
  await db.collection('users')
    .doc(senderId)
    .collection('recent_chats')
    .doc(receiverId)
    .set({
      id: receiverId,
      type: 'private',
      lastChat: timestamp,
      lastMessage: text,
    });

  // 3. Update recent_chats for receiver
  await db.collection('users')
    .doc(receiverId)
    .collection('recent_chats')
    .doc(senderId)
    .set({
      id: senderId,
      type: 'private',
      lastChat: timestamp,
      lastMessage: text,
    });

  // 4. Send FCM notification if token is available
  const receiverDoc = await db.collection('users').doc(receiverId).get();
  const receiverToken = receiverDoc.data()?.fcmToken;

  const senderDoc = await db.collection('users').doc(senderId).get();
  const senderName = senderDoc.data()?.displayName || 'Someone';

  if (receiverToken) {
    const message = {
      token: receiverToken,
      notification: {
        title: senderName,
        body: text,
      },
      android: {
        priority: "high",
      },
      apns: {
        payload: {
          aps: {
            sound: "default",
          },
        },
      },
    };

    try {
      const fcmResponse = await admin.messaging().send(message);
      console.log("✅ Notification sent:", fcmResponse);
    } catch (error) {
      console.error("❌ Failed to send notification:", error);
    }
  }

  return { success: true };
});
