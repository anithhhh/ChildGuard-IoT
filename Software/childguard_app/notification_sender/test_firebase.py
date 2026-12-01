
import firebase_admin
from firebase_admin import credentials, db

KEY_PATH = r"C:\UMP\FYP 2\childguard_private\serviceAccountKey.json"

DATABASE_URL = (
    "https://childguard-1094e-default-rtdb."
    "asia-southeast1.firebasedatabase.app"
)

cred = credentials.Certificate(KEY_PATH)

firebase_admin.initialize_app(
    cred,
    {"databaseURL": DATABASE_URL}
)

print("Connecting to ChildGuard Firebase...")

sensor_data = db.reference("childguard/sensors").get()

print("Firebase connection successful!")
print("Current sensor data:")
print(sensor_data)
