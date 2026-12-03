# AI-Driven IoT-Based EV Fleet Monitoring and Battery Management System for EV Logistics Route Optimization

## 🚗 Project Overview

The **AI-Driven IoT-Based EV Fleet Monitoring and Battery Management System** is an IoT-based prototype designed to monitor electric vehicle parameters and provide centralized fleet management through a Flutter-based dashboard.

The system integrates an ESP32 microcontroller with multiple sensors to collect battery voltage, current, power, temperature, vehicle load and GPS location. The collected data is transmitted through Wi-Fi to Firebase Cloud Firestore, where it can be accessed and visualized through the Flutter application.

The platform provides fleet monitoring, battery status visualization, vehicle tracking, load monitoring, alerts, route planning and energy-aware range estimation.

## 🎯 Objectives

- Monitor EV battery voltage, current and power in real time.
- Measure battery temperature using multiple temperature sensors.
- Track vehicle location and speed using GPS.
- Monitor vehicle payload using a load cell.
- Store vehicle telemetry in Firebase Cloud Firestore.
- Develop a centralized Flutter-based fleet monitoring dashboard.
- Support route planning and charging-station information.
- Estimate vehicle range based on operating conditions.

## ✨ Key Features

- **Battery Monitoring:** Voltage, current, power and battery status monitoring.
- **Temperature Monitoring:** Multiple DS18B20 sensors for temperature measurement.
- **Live GPS Tracking:** Vehicle location using NEO-6M GPS.
- **Load Monitoring:** Payload measurement using a load cell and HX711.
- **Cloud Integration:** Real-time data storage using Firebase.
- **Fleet Dashboard:** Centralized visualization of vehicle information.
- **Route Planning:** Destination-based route information and distance estimation.
- **Charging Information:** Charging-station information through map integration.
- **Range Estimation:** Energy-aware range estimation using vehicle operating parameters.
- **Alerts:** Visibility of vehicle and battery-related warnings.

## 🏗️ System Architecture

The proposed system follows a sensor-to-cloud-to-dashboard architecture.

### System Workflow

1. Sensors collect battery, temperature, load and location information.
2. ESP32 processes the sensor readings.
3. Wi-Fi connectivity transfers the collected information to Firebase.
4. Firebase Cloud Firestore stores the vehicle information.
5. The Flutter application retrieves the cloud data.
6. The dashboard displays vehicle parameters, fleet status and monitoring information.
7. Route and charging information support logistics-related decisions.

### Architecture

**Vehicle Sensors → ESP32 Controller → Wi-Fi → Firebase Cloud Firestore → Flutter Dashboard → Fleet User**

## 🔧 Hardware Requirements

| Component | Purpose |
|---|---|
| ESP32 DevKit V1 | Main microcontroller |
| INA219 | Battery voltage and current measurement |
| 3 × 18650 Li-ion cells | Battery pack |
| 3S BMS | Battery protection |
| DS18B20 (4 sensors) | Temperature monitoring |
| NEO-6M GPS | Location and speed tracking |
| Load Cell (10 kg) | Payload measurement |
| HX711 | Load cell signal amplification |
| DC Motor | Motor demonstration |
| Buck Converter | Voltage regulation |
| Connecting Wires | Hardware interfacing |

## 💻 Software Requirements

| Software / Platform | Purpose |
|---|---|
| Arduino IDE | ESP32 firmware development |
| Flutter | Dashboard development |
| Dart | Application programming |
| Firebase | Cloud backend |
| Cloud Firestore | Vehicle data storage |
| Visual Studio Code | Application development |
| OpenStreetMap | Map visualization |
| OpenRouteService | Route information, where configured |
| Open Charge Map | Charging-station information |

## 📡 Embedded System and Sensor Integration

The ESP32 acts as the central controller and collects data from the connected sensors.

The firmware uses the following libraries:

- `WiFi.h` – Wi-Fi connectivity.
- `WiFiClientSecure.h` – Secure network communication.
- `FirebaseClient.h` – Firebase communication.
- `Wire.h` – I2C communication.
- `Adafruit_INA219.h` – Battery monitoring.
- `OneWire.h` – OneWire communication.
- `DallasTemperature.h` – DS18B20 temperature sensing.
- `HX711.h` – Load cell interfacing.
- `TinyGPS++.h` – GPS data processing.

### Parameters Monitored

| Parameter | Sensor / Module |
|---|---|
| Battery Voltage | INA219 |
| Battery Current | INA219 |
| Battery Power | INA219 |
| Temperature | DS18B20 |
| Vehicle Load | Load Cell + HX711 |
| Latitude and Longitude | NEO-6M GPS |
| GPS Speed | NEO-6M GPS |

## 🔋 Battery Management

The prototype uses a three-cell lithium-ion battery pack with a 3S Battery Management System.

The INA219 sensor measures battery voltage and current, allowing the system to calculate electrical power.

The dashboard presents battery-related information, including voltage, current, power, temperature and estimated battery status.

The BMS provides battery protection functions according to its supported specifications.

## 🌡️ Temperature Monitoring

Four DS18B20 temperature sensors are used to monitor temperature at different measurement points.

The ESP32 collects the readings and transfers them to Firebase for visualization in the battery monitoring dashboard.

## 📍 GPS-Based Vehicle Tracking

The NEO-6M GPS module provides:

- Latitude
- Longitude
- Vehicle speed
- GPS positioning information

The ESP32 processes the GPS information and uploads the vehicle location to Firebase.

The Flutter application uses the stored location information for vehicle tracking and map visualization.

## ⚖️ Load Monitoring

A 10 kg load cell connected through the HX711 amplifier measures the vehicle payload.

The ESP32 reads the load measurement and transfers the value to Firebase.

Payload information can be considered in energy consumption and range estimation.

## ☁️ Firebase Integration

Firebase Cloud Firestore is used as the cloud database for storing vehicle telemetry.

The ESP32 uploads vehicle information, while the Flutter application retrieves the stored information for dashboard visualization.

### Firestore Structure

**Collection:** `vehicles`

**Document:** `EV-01`

The vehicle document contains fields such as:

| Field | Description |
|---|---|
| vehicleID | Vehicle identification |
| voltage | Battery voltage |
| current | Battery current |
| power | Electrical power |
| temperature1 | Temperature sensor 1 |
| temperature2 | Temperature sensor 2 |
| temperature3 | Temperature sensor 3 |
| temperature4 | Temperature sensor 4 |
| load | Vehicle payload |
| latitude | GPS latitude |
| longitude | GPS longitude |
| speed | Vehicle speed |
| status | Vehicle status |
| plannedRouteDestination | Planned destination |
| plannedRouteDistanceKm | Planned route distance |
| plannedRouteDurationMinutes | Estimated route duration |

Additional fields may be included according to the application implementation.

## 📱 Flutter Fleet Monitoring Dashboard

The Flutter application provides a centralized interface for fleet monitoring.

The dashboard includes:

- Fleet overview
- Vehicle information
- Live tracking
- Battery monitoring
- Load monitoring
- Route optimization
- Charging-station information
- Alerts
- Analytics
- Settings

The application connects to Firebase to retrieve vehicle information and display it through monitoring screens.

## 🗺️ Route Planning and Charging Information

The application includes route-planning functionality for destination-based vehicle navigation.

Map-related functionality can provide route distance, estimated travel duration and charging-station information through the configured mapping services.

OpenStreetMap, OpenRouteService and Open Charge Map are used as mapping and route/charging information services where configured in the application.

## 📊 Range Estimation

The system includes an energy-aware range estimation feature intended to consider:

- Battery condition
- Vehicle speed
- Vehicle payload
- Motor operating conditions
- Route distance
- Road gradients and terrain

The estimated range is intended to support vehicle operation and route-planning decisions.

The accuracy of the estimation depends on sensor calibration, vehicle parameters and practical road-test validation.

## ⚙️ Installation and Setup

### 1. ESP32 Firmware Setup

1. Install Arduino IDE.
2. Install the ESP32 board package.
3. Install the required sensor and Firebase libraries.
4. Open the project firmware file.
5. Configure Wi-Fi and Firebase connection details.
6. Select the appropriate ESP32 development board and COM port.
7. Upload the firmware.
8. Open Serial Monitor to inspect sensor readings.

### 2. Firebase Setup

1. Create a Firebase project.
2. Enable Cloud Firestore.
3. Configure the required Firebase authentication method.
4. Create the `vehicles` collection.
5. Create the required vehicle document.
6. Configure the ESP32 and Flutter application with the appropriate Firebase settings.
7. Apply suitable Firestore security rules.

### 3. Flutter Application Setup

1. Install Flutter SDK.
2. Install Android Studio or Visual Studio Code.
3. Configure the Flutter development environment.
4. Open the Flutter project directory.
5. Install the project dependencies.
6. Configure Firebase for the selected platform.
7. Configure mapping service credentials where required.
8. Run the application on the selected device.

Typical Flutter commands:

```bash
flutter pub get
flutter run
```

For Chrome:

```bash
flutter run -d chrome
```

**Note:** These are standard Flutter commands. Exact platform configuration depends on the project's source files.

## 🔐 Security Considerations

- Do not upload Wi-Fi passwords or Firebase credentials to GitHub.
- Do not expose API keys or application passwords.
- Use environment configuration for sensitive values.
- Configure appropriate Firebase authentication.
- Apply restrictive Firestore security rules.
- Avoid committing private configuration files.

## 📸 Project Demonstration

The project demonstration includes:

1. Hardware prototype setup.
2. ESP32 sensor integration.
3. Serial Monitor sensor readings.
4. Firebase Cloud Firestore vehicle data.
5. Flutter login interface.
6. Fleet management dashboard.
7. Battery monitoring interface.
8. Vehicle tracking and route-planning screens.

*Insert the corresponding original project screenshots in this section.*

## 🚀 Future Enhancements

- Machine-learning-based battery health prediction.
- Improved state-of-charge estimation.
- More accurate range prediction through road testing.
- Advanced energy consumption analysis.
- Intelligent charging scheduling.
- Multi-vehicle hardware integration.
- Improved sensor calibration.
- Predictive maintenance and fault detection.
- Enhanced route optimization using real-time operating data.

## 👥 Project Team

Department of Electronics and Communication Engineering  
SJC Institute of Technology, Chickballapur, Karnataka, India.

| Team Member |
|---|
| Sai Shreeja M. P. |
| Shalini M. |
| Varsha N. V. |
| Yashvanth U. |

## 📌 Conclusion

The project demonstrates the integration of IoT hardware, embedded systems, cloud computing and mobile application development for EV fleet monitoring.

By combining battery monitoring, temperature sensing, GPS tracking, payload measurement and Firebase-based cloud communication, the system provides a centralized platform for monitoring electric vehicle parameters.

The Flutter dashboard brings the collected information together and supports fleet visibility, route planning and energy-aware vehicle management.

---

**Project Domain:** Internet of Things (IoT), Electric Vehicles, Embedded Systems, Cloud Computing and Fleet Management.

**Institution:** SJC Institute of Technology, Chickballapur, Karnataka, India.
