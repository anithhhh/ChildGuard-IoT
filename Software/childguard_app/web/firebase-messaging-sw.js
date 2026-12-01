
importScripts(
  'https://www.gstatic.com/firebasejs/10.13.2/firebase-app-compat.js'
);

importScripts(
  'https://www.gstatic.com/firebasejs/10.13.2/firebase-messaging-compat.js'
);

// ChildGuard Firebase configuration
firebase.initializeApp({
  apiKey: "AIzaSyDoO2rT-4vDgBLqY169Z58nCt5buFY3G8U",
  authDomain: "childguard-1094e.firebaseapp.com",
  databaseURL:
    "https://childguard-1094e-default-rtdb.asia-southeast1.firebasedatabase.app",
  projectId: "childguard-1094e",
  storageBucket: "childguard-1094e.firebasestorage.app",
  messagingSenderId: "932816660269",
  appId: "1:932816660269:web:01c88302d1aece386b55a4"
});

const messaging = firebase.messaging();

// Handle background data-only messages.
// Notification payloads are displayed automatically by FCM.
messaging.onBackgroundMessage((payload) => {
  console.log("ChildGuard background message:", payload);

  if (!payload.notification) {
    const title = payload.data?.title || "ChildGuard Alert";

    const options = {
      body: payload.data?.body || "Please check your vehicle.",
      icon: "/icons/Icon-192.png",
      data: {
        url: "/"
      }
    };

    return self.registration.showNotification(title, options);
  }
});

// Open ChildGuard when a notification is tapped.
self.addEventListener("notificationclick", (event) => {
  event.notification.close();

  event.waitUntil(
    clients.openWindow("/")
  );
});
