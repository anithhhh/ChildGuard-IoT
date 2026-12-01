
#include <Arduino.h>
#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <WebServer.h>
#include <DHT.h>
#include <BLEDevice.h>
#include <BLEScan.h>
#include <BLEAdvertisedDevice.h>

// ==========================================
// CHILDGUARD - MAIN ESP32 CONFIGURATION
// ==========================================

// SENSOR PINS
#define DRIVER_FSR 35
#define CHILD_FSR 34
#define DHT_PIN 4
#define PIR_PIN 27
#define DHT_TYPE DHT22

// WIFI CONFIGURATION
// Enter your current iPhone hotspot details
const char *ssid = "YOUR_WIFI_SSID";
const char *password = "YOUR_WIFI_PASSWORD";

// FIREBASE CONFIGURATION
// Copy your existing Firebase settings here
const char* FIREBASE_API_KEY = "AIzaSyDoO2rT-4vDgBLqY169Z58nCt5buFY3G8U";

const char* FIREBASE_DATABASE_URL =
  "https://childguard-1094e-default-rtdb.asia-southeast1.firebasedatabase.app";

const char* FIREBASE_EMAIL = "YOUR_FIREBASE_EMAIL";
const char* FIREBASE_PASSWORD = "YOUR_FIREBASE_PASSWORD";

// ESP32-CAM
// Change if your camera receives a new IP
const char* CAMERA_URL = "http://172.20.10.2";

// BLE KEY FOB
const char* KEY_NAME = "ChildGuard_KeyFob";

// ==========================================
// SENSOR SETTINGS
// ==========================================

DHT dht(DHT_PIN, DHT_TYPE);
WebServer server(80);

int driverADC = 0;
int childADC = 0;
int pirValue = 0;

float temperature = NAN;

// Previous FSR calibration
const float CAL_WEIGHT = 0.12f;
const float DRIVER_CAL = 3083.0f;
const float CHILD_CAL = 2161.0f;

float driverWeight = 0;
float childWeight = 0;

// Adjust after calibration
const int DRIVER_THRESHOLD = 500;
const int CHILD_THRESHOLD = 500;

// Temperature emergency threshold
const float HIGH_TEMP_THRESHOLD = 38.0f;

bool driverPresent = false;
bool childPresent = false;
bool motionDetected = false;

bool alertActive = false;
bool emergencyActive = false;

String alertLevel = "SAFE";

// ==========================================
// BLE KEY FOB SETTINGS
// ==========================================

BLEScan* bleScanner = nullptr;

volatile int keyRSSI = -127;
volatile bool keySeen = false;
volatile unsigned long lastKeySeen = 0;

// RSSI thresholds
const int RSSI_NEAR = -65;
const int RSSI_FAR = -80;

// Consider disconnected after 10 seconds
const unsigned long BLE_TIMEOUT = 10000UL;

class KeyFobCallback :
  public BLEAdvertisedDeviceCallbacks {

  void onResult(BLEAdvertisedDevice device) override {

    if (device.haveName() &&
        device.getName() == KEY_NAME) {

      keyRSSI = device.getRSSI();
      lastKeySeen = millis();
      keySeen = true;
    }
  }
};

String getKeyStatus() {

  if (!keySeen ||
      millis() - lastKeySeen > BLE_TIMEOUT) {

    return "NOT DETECTED";
  }

  if (keyRSSI >= RSSI_NEAR) {
    return "NEAR";
  }

  if (keyRSSI >= RSSI_FAR) {
    return "GETTING FAR";
  }

  return "WEAK SIGNAL";
}

// ==========================================
// FIREBASE AUTHENTICATION
// ==========================================

String firebaseToken = "";
unsigned long tokenExpiry = 0;

unsigned long nextLoginAttempt = 0;
bool firebaseLoginBlocked = false;

const unsigned long LOGIN_RETRY_DELAY = 60000UL;

String extractJsonString(
  const String& json,
  const String& key
) {

  String target = "\"" + key + "\"";

  int pos = json.indexOf(target);
  if (pos < 0) return "";

  int colon = json.indexOf(
    ':', pos + target.length()
  );

  if (colon < 0) return "";

  int firstQuote = json.indexOf(
    '"', colon + 1
  );

  if (firstQuote < 0) return "";

  int lastQuote = json.indexOf(
    '"', firstQuote + 1
  );

  if (lastQuote < 0) return "";

  return json.substring(
    firstQuote + 1, lastQuote
  );
}

bool firebaseLogin() {

  if (WiFi.status() != WL_CONNECTED) {
    return false;
  }

  if (firebaseLoginBlocked) {
    return false;
  }

  unsigned long now = millis();

  if ((long)(now - nextLoginAttempt) < 0) {
    return false;
  }

  nextLoginAttempt =
    now + LOGIN_RETRY_DELAY;

  WiFiClientSecure client;

  // Prototype only: certificate not verified
  client.setInsecure();

  HTTPClient http;

  String url =
    "https://identitytoolkit.googleapis.com/v1/"
    "accounts:signInWithPassword?key=" +
    String(FIREBASE_API_KEY);

  if (!http.begin(client, url)) {
    return false;
  }

  http.addHeader(
    "Content-Type",
    "application/json"
  );

  http.setTimeout(5000);

  String payload = "{";

  payload += "\"email\":\"" +
    String(FIREBASE_EMAIL) + "\",";

  payload += "\"password\":\"" +
    String(FIREBASE_PASSWORD) + "\",";

  payload += "\"returnSecureToken\":true";
  payload += "}";

  int code = http.POST(payload);
  String response = http.getString();

  http.end();

  if (code == 200) {

    firebaseToken =
      extractJsonString(response, "idToken");

    if (firebaseToken.length() == 0) {
      Serial.println("Firebase token missing");
      return false;
    }

    tokenExpiry =
      millis() + 50UL * 60UL * 1000UL;

    firebaseLoginBlocked = false;

    Serial.println(
      "Firebase authentication successful!"
    );

    return true;
  }

  Serial.print("Firebase login HTTP: ");
  Serial.println(code);

  if (
    response.indexOf(
      "INVALID_LOGIN_CREDENTIALS"
    ) >= 0 ||
    response.indexOf(
      "INVALID_PASSWORD"
    ) >= 0 ||
    response.indexOf(
      "EMAIL_NOT_FOUND"
    ) >= 0 ||
    response.indexOf(
      "TOO_MANY_ATTEMPTS_TRY_LATER"
    ) >= 0
  ) {

    firebaseLoginBlocked = true;

    Serial.println(
      "Firebase login stopped. "
      "Check credentials or cooldown."
    );

  } else {

    Serial.println(
      "Firebase login retry in 60 seconds"
    );
  }

  return false;
}

// ==========================================
// FSR WEIGHT ESTIMATION
// ==========================================

float calculateWeight(
  int adc,
  float calibration
) {

  if (calibration <= 0) return 0;

  float kg =
    adc * CAL_WEIGHT / calibration;

  return kg < 0 ? 0 : kg;
}

// ==========================================
// SENSOR READINGS
// ==========================================

void readSensors() {

  driverADC = analogRead(DRIVER_FSR);
  childADC = analogRead(CHILD_FSR);

  pirValue = digitalRead(PIR_PIN);

  motionDetected = (pirValue == HIGH);

  float t = dht.readTemperature();

  if (!isnan(t)) {
    temperature = t;
  }

  driverWeight =
    calculateWeight(driverADC, DRIVER_CAL);

  childWeight =
    calculateWeight(childADC, CHILD_CAL);

  driverPresent =
    driverADC > DRIVER_THRESHOLD;

  childPresent =
    childADC > CHILD_THRESHOLD;

 String keyStatus = getKeyStatus();

bool keyAway =
  keyStatus == "GETTING FAR" ||
  keyStatus == "WEAK SIGNAL" ||
  keyStatus == "NOT DETECTED";

// Child-left-behind warning
alertActive =
  childPresent && !driverPresent && keyAway;

// High-temperature emergency
emergencyActive =
  childPresent &&
  !isnan(temperature) &&
  temperature >= HIGH_TEMP_THRESHOLD;

if (emergencyActive) {
  alertLevel = "EMERGENCY";
} else if (alertActive) {
  alertLevel = "WARNING";
} else {
  alertLevel = "SAFE";
}
}

// ==========================================
// JSON SENSOR DATA
// ==========================================

String buildSensorJSON() {

  String json = "{";

  json += "\"driver_adc\":" +
    String(driverADC);

  json += ",\"child_adc\":" +
    String(childADC);

  json += ",\"driver_weight\":" +
    String(driverWeight, 3);

  json += ",\"child_weight\":" +
    String(childWeight, 3);

  json += ",\"driver_present\":";
  json += driverPresent ? "true" : "false";

  json += ",\"child_present\":";
  json += childPresent ? "true" : "false";

  json += ",\"temperature\":";

  json += isnan(temperature)
    ? String("null")
    : String(temperature, 1);

  json += ",\"motion\":";
  json += motionDetected ? "true" : "false";

  json += ",\"key_status\":\"" +
    getKeyStatus() + "\"";

  json += ",\"key_rssi\":" +
    String(keyRSSI);

  json += ",\"alert_active\":";
  json += alertActive ? "true" : "false";

  json += ",\"emergency_active\":";
  json += emergencyActive ? "true" : "false";

  json += ",\"alert_level\":\"" +
    alertLevel + "\"";

  json += "}";

  return json;
}

// ==========================================
// FIREBASE UPLOAD
// ==========================================

void uploadToFirebase() {

  if (WiFi.status() != WL_CONNECTED) {
    Serial.println(
      "Firebase skipped: WiFi disconnected"
    );
    return;
  }

  if (
    firebaseToken.length() == 0 ||
    (long)(millis() - tokenExpiry) >= 0
  ) {

    firebaseToken = "";

    if (!firebaseLogin()) {
      return;
    }
  }

  WiFiClientSecure client;

  // Prototype only
  client.setInsecure();

  HTTPClient http;

  String url =
    String(FIREBASE_DATABASE_URL) +
    "/childguard/sensors.json?auth=" +
    firebaseToken;

  if (!http.begin(client, url)) {
    Serial.println("Firebase connection error");
    return;
  }

  http.addHeader(
    "Content-Type",
    "application/json"
  );

  http.setTimeout(5000);

  String json = buildSensorJSON();

  int code = http.PUT(json);

  Serial.print("Firebase upload HTTP: ");
  Serial.println(code);

  if (code == 200) {

    Serial.println(
      "Sensor data uploaded successfully!"
    );

  } else {

    Serial.println("Firebase upload failed");

    // Force fresh authentication on next cycle
    // when Firebase rejects the token.
    if (code == 401 || code == 403) {
      firebaseToken = "";
    }
  }

  http.end();
}

// ==========================================
// WEB DASHBOARD
// ==========================================

const char webpage[] PROGMEM = R"rawliteral(
<!DOCTYPE html>
<html>
<head>
<meta name="viewport"
content="width=device-width, initial-scale=1">

<title>ChildGuard Dashboard</title>

<style>
body {
  background: #FFF8EB;
  font-family: Arial, sans-serif;
  color: #654B35;
  padding: 20px;
  text-align: center;
}

h1 {
  margin-bottom: 5px;
}

.container {
  display: grid;
  grid-template-columns:
    repeat(auto-fit, minmax(220px, 1fr));
  gap: 15px;
  max-width: 1000px;
  margin: 20px auto;
}

.card {
  background: white;
  padding: 22px;
  border-radius: 15px;
  box-shadow: 0 3px 10px #00000015;
}

.value {
  font-size: 26px;
  font-weight: bold;
  color: #C49A6C;
  margin-top: 12px;
}

.small {
  font-size: 13px;
  margin-top: 8px;
}

.alert {
  background: white;
  border-radius: 15px;
  padding: 18px;
  max-width: 700px;
  margin: 25px auto;
  font-weight: bold;
}

button {
  background: #C49A6C;
  color: white;
  border: none;
  padding: 12px 20px;
  border-radius: 10px;
  cursor: pointer;
}
</style>
</head>

<body>

<h1>ChildGuard</h1>
<p>Child Safety Monitoring System</p>

<div class="container">

<div class="card">
<h3>Driver Seat FSR</h3>
<div class="value" id="driver">--</div>
<div class="small">Estimated kg</div>
<div id="driverStatus">--</div>
</div>

<div class="card">
<h3>Child Seat FSR</h3>
<div class="value" id="child">--</div>
<div class="small">Estimated kg</div>
<div id="childStatus">--</div>
</div>

<div class="card">
<h3>Cabin Temperature</h3>
<div class="value" id="temp">--</div>
</div>

<div class="card">
<h3>PIR Motion</h3>
<div class="value" id="motion">--</div>
</div>

<div class="card">
<h3>BLE Key Fob</h3>
<div class="value" id="key">--</div>
<div class="small" id="rssi">--</div>
</div>

</div>

<div class="alert" id="alert">
Checking safety status...
</div>

<p>
<button onclick="window.open(
'http://172.20.10.2','_blank')">
Open ESP32-CAM
</button>
</p>

<script>
async function updateDashboard() {
  try {
    const response = await fetch(
      '/data?t=' + Date.now()
    );

    const data = await response.json();

    document.getElementById('driver')
      .textContent =
      Number(data.driver_weight).toFixed(3);

    document.getElementById('child')
      .textContent =
      Number(data.child_weight).toFixed(3);

    document.getElementById('driverStatus')
      .textContent =
      data.driver_present
        ? 'PRESENT' : 'NOT PRESENT';

    document.getElementById('childStatus')
      .textContent =
      data.child_present
        ? 'PRESENT' : 'NOT PRESENT';

    document.getElementById('temp')
      .textContent =
      data.temperature === null
        ? '--' : data.temperature + ' °C';

    document.getElementById('motion')
      .textContent =
      data.motion
        ? 'Motion Detected'
        : 'No Motion';

    document.getElementById('key')
      .textContent = data.key_status;

    document.getElementById('rssi')
      .textContent =
      data.key_rssi + ' dBm';

    const alertBox =
      document.getElementById('alert');

    if (data.emergency_active) {
      alertBox.textContent =
        'EMERGENCY: CHILD LEFT IN HOT VEHICLE!';
      alertBox.style.color = 'red';

    } else if (data.alert_active) {
      alertBox.textContent =
        'WARNING: CHILD DETECTED AND KEY AWAY!';
      alertBox.style.color = 'orange';

    } else {
      alertBox.textContent =
        'No active child-left-in-car alert';
      alertBox.style.color = 'green';
    }

  } catch (e) {
    console.log('Dashboard update failed', e);
  }
}

setInterval(updateDashboard, 2000);
updateDashboard();
</script>

</body>
</html>
)rawliteral";

// ==========================================
// WEB SERVER
// ==========================================

void handleHome() {
  server.send_P(
    200,
    "text/html; charset=utf-8",
    webpage
  );
}

void handleData() {
  server.send(
    200,
    "application/json",
    buildSensorJSON()
  );
}

// ==========================================
// TIMERS
// ==========================================

unsigned long lastSensorRead = 0;
unsigned long lastFirebaseUpload = 0;
unsigned long lastWifiAttempt = 0;
unsigned long lastSerialPrint = 0;

// ==========================================
// SERIAL MONITOR
// ==========================================

void printSensorStatus() {

  Serial.println();
  Serial.println("==========================");
  Serial.println("CHILDGUARD LIVE MONITOR");
  Serial.println("==========================");

  Serial.print("Driver FSR ADC: ");
  Serial.println(driverADC);

  Serial.print("Child FSR ADC: ");
  Serial.println(childADC);

  Serial.print("Driver Weight: ");
  Serial.print(driverWeight, 3);
  Serial.println(" kg (estimate)");

  Serial.print("Child Weight: ");
  Serial.print(childWeight, 3);
  Serial.println(" kg (estimate)");

  Serial.print("Driver Present: ");
  Serial.println(
    driverPresent ? "YES" : "NO"
  );

  Serial.print("Child Present: ");
  Serial.println(
    childPresent ? "YES" : "NO"
  );

  Serial.print("Temperature: ");

  if (isnan(temperature)) {
    Serial.println("Sensor Error");
  } else {
    Serial.print(temperature, 1);
    Serial.println(" C");
  }

  Serial.print("PIR Motion: ");
  Serial.println(
    motionDetected
      ? "Motion Detected"
      : "No Motion"
  );

  Serial.print("Key Fob RSSI: ");
  Serial.print(keyRSSI);
  Serial.println(" dBm");

  Serial.print("Key Fob Status: ");
  Serial.println(getKeyStatus());

  Serial.print("Alert Level: ");
  Serial.println(alertLevel);

  Serial.println("==========================");
}

// ==========================================
// SETUP
// ==========================================

void setup() {

  Serial.begin(115200);
  delay(1000);

  analogReadResolution(12);

  pinMode(DRIVER_FSR, INPUT);
  pinMode(CHILD_FSR, INPUT);
  pinMode(PIR_PIN, INPUT);

  dht.begin();

  Serial.println("Starting ChildGuard...");

  // WiFi
  WiFi.mode(WIFI_STA);
  WiFi.setSleep(false);

  WiFi.begin(
    WIFI_SSID,
    WIFI_PASSWORD
  );

  Serial.print("Connecting to WiFi");

  unsigned long startTime = millis();

  while (
    WiFi.status() != WL_CONNECTED &&
    millis() - startTime < 20000
  ) {

    delay(500);
    Serial.print(".");
  }

  if (WiFi.status() == WL_CONNECTED) {

    Serial.println();
    Serial.println("WiFi connected!");

    Serial.print("Dashboard IP: ");
    Serial.println(WiFi.localIP());

  } else {

    Serial.println();
    Serial.println("WiFi not connected yet");
  }

  // Web server
  server.on("/", HTTP_GET, handleHome);
  server.on("/data", HTTP_GET, handleData);

  server.begin();

  // BLE scanner
  BLEDevice::init("");

  bleScanner = BLEDevice::getScan();

  bleScanner->setAdvertisedDeviceCallbacks(
    new KeyFobCallback(),
    true
  );

  bleScanner->setActiveScan(true);
  bleScanner->setInterval(100);
  bleScanner->setWindow(50);

  // Continuous BLE scanning
  bleScanner->start(0, nullptr, false);

  readSensors();

  Serial.println("ChildGuard ready!");
}

// ==========================================
// MAIN LOOP
// ==========================================

void loop() {

  server.handleClient();

  unsigned long now = millis();

  // Read sensors every 2 seconds
  if (now - lastSensorRead >= 2000) {

    lastSensorRead = now;
    readSensors();
  }

  // Print sensor status every 3 seconds
  if (now - lastSerialPrint >= 3000) {

    lastSerialPrint = now;
    printSensorStatus();
  }

  // Reconnect WiFi
  if (
    WiFi.status() != WL_CONNECTED &&
    now - lastWifiAttempt >= 10000
  ) {

    lastWifiAttempt = now;
    WiFi.reconnect();
  }

  // Firebase login
  if (
    WiFi.status() == WL_CONNECTED &&
    firebaseToken.length() == 0 &&
    !firebaseLoginBlocked
  ) {

    firebaseLogin();
  }

  // Firebase upload every 5 seconds
  if (
    now - lastFirebaseUpload >= 5000
  ) {

    lastFirebaseUpload = now;
    uploadToFirebase();
  }

  delay(2);
}

