
import firebase_admin
from firebase_admin import credentials, db, messaging

# ChildGuard Firebase configuration
KEY_PATH = (
    r"C:\UMP\FYP 2\childguard_private"
    r"\serviceAccountKey.json"
)

DATABASE_URL = (
    "https://childguard-1094e-default-rtdb."
    "asia-southeast1.firebasedatabase.app"
)

# Initialize Firebase Admin SDK
if not firebase_admin._apps:
    cred = credentials.Certificate(KEY_PATH)

    firebase_admin.initialize_app(
        cred,
        {"databaseURL": DATABASE_URL}
    )

print("Connecting to ChildGuard Firebase...")

# Find the registered user
users = db.reference("users").get()

if not isinstance(users, dict):
    raise SystemExit("No users found in Firebase.")

registered_users = []

for uid, profile in users.items():
    if not isinstance(profile, dict):
        continue

    token = profile.get("fcmToken")

    if (
        isinstance(token, str)
        and token.strip()
        and profile.get("pushRegistered") is True
        and profile.get("notificationsEnabled") is True
    ):
        registered_users.append((uid, token))

if len(registered_users) == 0:
    raise SystemExit(
        "No registered push token found. "
        "Activate notifications on your iPhone first."
    )

if len(registered_users) > 1:
    raise SystemExit(
        "Multiple registered users found. "
        "Please select the intended account before sending."
    )

uid, fcm_token = registered_users[0]

print("FCM token found successfully!")
print("Preparing ChildGuard test notification...")

# Create a single test notification
message = messaging.Message(
    notification=messaging.Notification(
        title="ChildGuard Test Notification",
        body=(
            "This is a test alert from ChildGuard. "
            "Please check your vehicle."
        ),
    ),
    token=fcm_token,
    webpush=messaging.WebpushConfig(
        headers={
            "TTL": "60",
            "Urgency": "high",
        },
        fcm_options=messaging.WebpushFCMOptions(
            link="https://childguard-1094e.web.app/"
        ),
    ),
)

try:
    response = messaging.send(message)

    print("FCM accepted the message!")
    print("Check your iPhone notifications.")

except Exception as error:
    print("Failed to send notification.")
    print("Error type:", type(error).__name__)
    print("Details:", str(error))
