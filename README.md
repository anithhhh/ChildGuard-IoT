# ChildGuard – IoT-Based Child Safety Monitoring System

## Project Overview

ChildGuard is an Internet of Things (IoT) based child safety monitoring system developed as part of my Final Year Project (FYP) at Universiti Malaysia Pahang Al-Sultan Abdullah (UMPSA).

The system aims to address child-left-in-vehicle incidents through multi-sensor detection, wireless communication, real-time monitoring and emergency push notifications.

## Key Features

- Child and driver seat occupancy detection
- Real-time cabin temperature monitoring
- PIR motion detection
- BLE-based driver proximity detection
- ESP32-CAM visual monitoring
- Real-time vehicle monitoring dashboard
- QR-based device registration
- User authentication
- Emergency push notifications on iPhone
- Emergency alert history

## Hardware Components

| Component | Function |
|---|---|
| ESP32 | Main microcontroller and sensor processing |
| ESP32-C3 | Wireless BLE key fob |
| ESP32-CAM | Vehicle camera monitoring |
| FSR Sensors | Child and driver presence detection |
| DHT22 | Cabin temperature monitoring |
| PIR Sensor | Motion detection |

## Technologies Used

- C/C++
- Dart
- Python
- Flutter
- Arduino IDE
- Firebase Authentication
- Firebase Realtime Database
- Firebase Cloud Messaging
- Bluetooth Low Energy (BLE)
- Wi-Fi
- Progressive Web Application (PWA)

## System Workflow

1. Sensors collect real-time vehicle information.
2. ESP32 processes the sensor readings.
3. ESP32-C3 monitors driver proximity through BLE.
4. Sensor data is transmitted to Firebase Realtime Database.
5. The Flutter web application displays real-time monitoring information.
6. Emergency push notifications are triggered when a potential child-left-in-vehicle situation is detected.

## Repository Structure

- Hardware – ESP32 firmware, BLE key fob and camera source code.
- Software – Flutter application and notification-related implementation.
- Screenshots – Hardware prototype and application demonstrations.

## Skills Demonstrated

- IoT Development
- Embedded Systems Programming
- Wireless Networking
- Software Development
- Cloud Integration
- Database Management
- Hardware and Software Integration
- System Troubleshooting
- Functional Testing

## Project Status

Functional academic prototype under development and testing.

This project is developed for academic purposes and is not a certified automotive safety product.

## Developer

**Anis Zarifah Binti Talib**

Bachelor of Computer Science (Computer Systems & Networking) with Honours

Universiti Malaysia Pahang Al-Sultan Abdullah (UMPSA)

Final Year Project | 2026
