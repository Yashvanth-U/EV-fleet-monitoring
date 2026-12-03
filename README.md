# AI-Driven IoT-Based EV Fleet Monitoring and Battery Management System

\<p align="center">   \*\*An IoT-Based Solution for Intelligent Electric Vehicle Fleet Monitoring\*\* \</p>

\<p align="center">   Flutter · Dart · ESP32 · Firebase · IoT · Embedded Systems \</p>

---

## 1. Project Overview

The **AI-Driven IoT-Based EV Fleet Monitoring and Battery Management System** is an IoT-enabled engineering project designed to improve electric vehicle monitoring, battery performance tracking and fleet management operations.

The system integrates an ESP32 microcontroller, multiple sensors, GPS tracking, wireless communication and a Flutter-based application to collect, process and visualize important vehicle parameters.

It provides a unified monitoring platform for battery voltage, current, temperature, vehicle load, GPS location and estimated driving range, supporting more informed EV fleet operations.

## 2. Problem Statement

Electric vehicle fleet operators face challenges in monitoring battery conditions, tracking vehicle locations, understanding energy consumption and managing vehicle performance.

A centralized monitoring solution is needed to collect vehicle data, improve visibility of battery conditions and support efficient fleet operations.

## 3. Proposed Solution

The proposed system combines embedded hardware, IoT communication and mobile application development to provide an integrated EV monitoring platform.

- Sensor-based vehicle parameter collection.
- Battery voltage, current and temperature monitoring.
- GPS-based vehicle tracking.
- Vehicle load measurement.
- Battery State of Charge (SOC) estimation.
- EV range estimation.
- Centralized Flutter dashboard.
- Firebase-based data integration.

## 4. Key Features

| Feature            | Description                                 |
| ------------------ | ------------------------------------------- |
| Battery Monitoring | Voltage, current and temperature monitoring |
| SOC Estimation     | Battery charge-level estimation             |
| GPS Tracking       | Vehicle location monitoring                 |
| Load Monitoring    | Load measurement using HX711                |
| Range Estimation   | Estimated driving range                     |
| Fleet Dashboard    | Centralized vehicle monitoring              |
| Cloud Integration  | Firebase connectivity                       |
| Route Optimization | Support for intelligent route planning      |
| Alerts             | Vehicle and battery status notifications    |

## 5. Technology Stack

**Hardware**

- ESP32 Microcontroller
- INA219 Voltage and Current Sensor
- DS18B20 Temperature Sensors
- NEO-6M GPS Module
- SIM800L GSM Module
- HX711 Load Cell Amplifier
- Load Cell
- 18650 Lithium-Ion Battery Pack
- 3S Battery Management System

**Software and Tools**

- Flutter and Dart
- Firebase
- Embedded C/C++
- Python
- Arduino IDE
- Visual Studio Code
- Git and GitHub

## 6. System Architecture

The system consists of four main layers:

1. **Sensing Layer:** Collects battery, temperature, GPS and load information.
2. **Processing Layer:** ESP32 processes the data received from connected sensors.
3. **Communication Layer:** Transfers relevant information through available wireless connectivity to the backend.
4. **Application Layer:** Flutter dashboard presents vehicle information and monitoring results.

## 7. Hardware and Software Implementation

The hardware prototype integrates the ESP32 with battery monitoring sensors, temperature sensors, GPS and load measurement modules.

The software application is developed using Flutter and Dart. Firebase provides backend integration, while the dashboard presents vehicle information through dedicated monitoring screens.

## 8. Project Modules

- Vehicle Monitoring Module
- Battery Monitoring and Management Module
- GPS Tracking Module
- Load Monitoring Module
- Wireless Communication Module
- Smart Charging Management Module
- EV Range Estimation Module
- Route Optimization Module
- Fleet Dashboard Module

## 9. Application Screenshots

Actual application screenshots will be included here.

Planned screenshots:

- Main Fleet Dashboard
- Battery Monitoring
- GPS and Route Optimization
- Analytics and Performance
- Charging Management
- Load Monitoring

## 10. Repository Structure

```text
EV-fleet-monitoring/
│
├── android/
├── ios/
├── lib/
│   ├── models/
│   ├── screens/
│   ├── services/
│   ├── widgets/
│   ├── firebase_options.dart
│   └── main.dart
│
├── linux/
├── macos/
├── test/
├── web/
├── windows/
│
├── firebase.json
├── pubspec.yaml
├── pubspec.lock
├── .gitignore
└── README.md
```

## 11. Installation and Execution

### Prerequisites

- Flutter SDK
- Dart SDK
- Visual Studio Code
- Firebase configuration

### Clone the Repository

```bash
git clone https://github.com/Yashvanth-U/EV-fleet-monitoring.git
```

### Open the Project

```bash
cd EV-fleet-monitoring
```

### Install Dependencies

```bash
flutter pub get
```

### Run the Application

```bash
flutter run
```

## 12. Future Enhancements

- AI-based route optimization using real-time traffic and road conditions.
- Predictive battery health analysis.
- Improved range prediction based on speed, load and terrain.
- Intelligent charging management.
- Advanced fleet analytics and reporting.

## 13. Project Domain

Internet of Things (IoT) | Electric Vehicles | Embedded Systems | Battery Management | Mobile Application Development | Artificial Intelligence

## 14. Repository

**GitHub Repository:** [EV Fleet Monitoring](https://github.com/Yashvanth-U/EV-fleet-monitoring)

---

*Developed as an engineering prototype integrating IoT hardware, embedded systems, cloud connectivity and mobile application development.*
