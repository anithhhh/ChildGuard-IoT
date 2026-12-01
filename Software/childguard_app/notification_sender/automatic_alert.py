
import time
import firebase_admin

from firebase_admin import credentials, db, messaging

# =====================================
# CHILDGUARD FIREBASE CONFIGURATION
# =====================================

KEY_PATH = (
    r"C:\UMP\FYP 2\childguard_private"
    r"\serviceAccountKey.json"
)

DATABASE_URL = (
    "https://childguard-1094e-default-rtdb."
    "asia-southeast1.firebasedatabase.app"
)

CHECK_INTERVAL = 3  # Check Firebase every 3 seconds

# =====================================
# CONNECT TO FIREBASE
# =====================================

cred = credentials.Certificate(KEY_PATH)

firebase_admin.initialize_app(
    cred,
    {"databaseURL": DATABASE_URL}
)

print("===================================")
print("      CHILDGUARD ALERT SYSTEM")
print("===================================")
print("Firebase connected successfully!")
print("Monitoring sensor readings...")
print("Press CTRL + C to stop.")
print()

# =====================================
# SEND PUSH NOTIFICATION
# =====================================

def send_notification(title, body):
    users = db.reference("users").get()

    if not isinstance(users, dict):
        print("No registered users found.")
        return

    for uid, profile in users.items():
        if not isinstance(profile, dict):
            continue

        if profile.get("notificationsEnabled") is not True:
            continue

        if profile.get("pushRegistered") is not True:
            continue

        token = profile.get("fcmToken")

        if not isinstance(token, str) or not token.strip():
            continue

        message = messaging.Message(
            notification=messaging.Notification(
                title=title,
                body=body,
            ),
            token=token,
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
            messaging.send(message)
            print("Push notification sent successfully!")

        except Exception as error:
            print("Notification failed:", error)


# =====================================
# MONITOR CHILDGUARD SENSOR DATA
# =====================================

last_alert_level = "NONE"

try:
    while True:
        sensor_data = db.reference(
            "childguard/sensors"
        ).get()

        if not isinstance(sensor_data, dict):
            print("Waiting for ESP32 sensor data...")
            time.sleep(CHECK_INTERVAL)
            continue

        child_present = sensor_data.get(
            "child_present", False
        )

        driver_present = sensor_data.get(
            "driver_present", False
        )

        temperature = sensor_data.get(
            "temperature", 0
        )

        key_status = sensor_data.get(
            "key_status", "UNKNOWN"
        )

        alert_active = sensor_data.get(
            "alert_active", False
        )

        emergency_active = sensor_data.get(
            "emergency_active", False
        )

        alert_level = str(
            sensor_data.get("alert_level", "NONE")
        ).upper()

        print(
            f"Child: {child_present} | "
            f"Driver: {driver_present} | "
            f"Temp: {temperature} C | "
            f"Key: {key_status} | "
            f"Alert: {alert_level}"
        )

        # Determine active alert state
        current_alert = "NONE"

        if emergency_active:
            current_alert = "EMERGENCY"

        elif alert_active or alert_level == "WARNING":
            current_alert = "WARNING"

        # Send only when the alert state changes
        if current_alert != last_alert_level:

            if current_alert == "EMERGENCY":
                print("EMERGENCY DETECTED!")

                send_notification(
                    "CHILDGUARD EMERGENCY!",
                    (
                        "Danger! A child may be left "
                        "inside the vehicle. "
                        f"Temperature: {temperature} C. "
                        "Check the vehicle immediately!"
                    ),
                )

            elif current_alert == "WARNING":
                print("WARNING DETECTED!")

                send_notification(
                    "CHILDGUARD WARNING!",
                    (
                        "A child may have been left "
                        "inside the vehicle. "
                        "Please check immediately."
                    ),
                )

            else:
                print("Alert cleared. System is safe.")

            last_alert_level = current_alert

        time.sleep(CHECK_INTERVAL)

except KeyboardInterrupt:
    print()
    print("ChildGuard monitoring stopped.")

except Exception as error:
    print("Monitoring error:", error)
