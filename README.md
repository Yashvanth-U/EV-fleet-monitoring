#  AI-Driven IoT-Based EV Fleet Monitoring and Battery Management System for EV Logistics Route Optimization

<p align="center">

**An Intelligent IoT-Based Platform for Electric Vehicle Monitoring, Battery Management and Logistics Route Optimization**

</p>

---

##  1. Project Overview

The **AI-Driven IoT-Based EV Fleet Monitoring and Battery Management System** is an IoT-based solution developed to monitor electric vehicle operating conditions and support efficient fleet management.

The project integrates an ESP32 microcontroller with multiple sensors to collect vehicle parameters such as battery voltage, current, power, temperature, payload and GPS location. The collected data is transmitted through Wi-Fi to Firebase Cloud Firestore for cloud storage and monitoring.

A Flutter-based application provides a centralized dashboard for visualizing vehicle information, monitoring battery performance, tracking vehicle locations, viewing payload information and accessing route-planning and charging-station information.

The system aims to improve vehicle monitoring, support energy-aware decision-making and provide a foundation for intelligent EV logistics management.

##  2. Project Objectives

- Develop an IoT-based electric vehicle monitoring system.
- Monitor battery voltage, current and power in real time.
- Measure battery temperature using multiple temperature sensors.
- Track vehicle location and speed using GPS.
- Monitor vehicle payload using a load cell.
- Integrate ESP32 with Firebase Cloud Firestore.
- Develop a centralized Flutter-based fleet management dashboard.
- Implement route planning and charging-station information.
- Support energy-aware vehicle range estimation.
- Improve fleet visibility and battery monitoring.

## 3. Key Features

| Feature | Description |
|---|---|
| 🔋 Battery Monitoring | Battery voltage, current and power monitoring |
| 🌡️ Temperature Monitoring | Four DS18B20 temperature sensors |
| 📍 GPS Tracking | Vehicle location and speed monitoring |
| ⚖️ Load Monitoring | Payload measurement using HX711 |
| ☁️ Cloud Connectivity | Firebase Cloud Firestore integration |
| 📊 Fleet Dashboard | Centralized vehicle monitoring |
| 🗺️ Route Planning | Destination-based route information |
| ⚡ Charging Information | Charging-station information through map services |
| 📈 Range Estimation | Energy-aware range estimation |
| 🚨 Alerts | Battery and vehicle status warnings |

## 🏗️ 4. System Architecture

The proposed system follows a sensor-to-cloud-to-dashboard architecture.

### 4.1 System Workflow

1. Sensors collect battery, temperature, load and location information.
2. ESP32 processes the sensor readings.
3. Wi-Fi connectivity transfers the collected information to Firebase.
4. Firebase Cloud Firestore stores the vehicle information.
5. The Flutter application retrieves the stored information.
6. The dashboard displays vehicle parameters and fleet status.
7. Route-planning and charging information support logistics-related decisions.

### 4.2 Architecture Diagram

```text
              ELECTRIC VEHICLE
                     |
          +----------+----------+
          |          |          |
        INA219     DS18B20    NEO-6M
          |          |          |
          |          |          |
          |       Temperature  GPS
          |       Monitoring   Data
          |          |          |
          +----------+----------+
                     |
              Load Cell + HX711
                     |
                  ESP32
                     |
                Wi-Fi Network
                     |
             Firebase Firestore
                     |
             Flutter Application
                     |
       +-------------+-------------+
       |             |             |
    Dashboard    Monitoring    Live Tracking
       |             |             |
       +-------------+-------------+
                     |
          Route and Charging
              Information
```

## 🔩 5. Hardware Requirements

| Sl. No. | Component | Specification / Function |
|---|---|---|
| 1 | ESP32 DevKit V1 | Main microcontroller |
| 2 | INA219 | Voltage and current monitoring |
| 3 | 18650 Li-ion Cells | Three-cell battery pack |
| 4 | 3S BMS | Battery protection |
| 5 | DS18B20 | Four temperature sensors |
| 6 | NEO-6M GPS | Location and speed tracking |
| 7 | Load Cell | 10 kg load measurement |
| 8 | HX711 | Load cell amplifier |
| 9 | DC Motor | Motor demonstration |
| 10 | Buck Converter | Voltage regulation |
| 11 | Connecting Wires | Hardware interfacing |

## 💻 6. Software and Technologies

| Technology | Application |
|---|---|
| Embedded C/C++ | ESP32 firmware programming |
| Arduino IDE | Firmware development |
| Flutter | Dashboard development |
| Dart | Application programming |
| Firebase | Cloud backend |
| Cloud Firestore | Vehicle data storage |
| Visual Studio Code | Application development |
| OpenStreetMap | Map visualization |
| OpenRouteService | Route information |
| Open Charge Map | Charging-station information |

### 6.1 Arduino Libraries

The ESP32 firmware uses the following libraries:

- `WiFi.h` – Wi-Fi connectivity.
- `WiFiClientSecure.h` – Secure network communication.
- `FirebaseClient.h` – Firebase communication.
- `Wire.h` – I2C communication.
- `Adafruit_INA219.h` – INA219 sensor interfacing.
- `OneWire.h` – OneWire communication.
- `DallasTemperature.h` – DS18B20 temperature sensing.
- `HX711.h` – Load cell interfacing.
- `TinyGPS++.h` – GPS data processing.

## 🔌 7. Hardware Implementation

### 7.1 Battery Monitoring

The system uses a three-cell 18650 lithium-ion battery pack with a 3S Battery Management System.

The INA219 sensor measures battery voltage and current. Electrical power is calculated using:

\[
P=V\times I
\]

The measured parameters are transmitted to Firebase for monitoring through the Flutter dashboard.

### 7.2 Temperature Monitoring

Four DS18B20 temperature sensors are used to monitor temperature at different measurement points.

The ESP32 collects the sensor readings and uploads them to Firebase for visualization.

### 7.3 GPS-Based Vehicle Tracking

The NEO-6M GPS module provides:

- Latitude
- Longitude
- Vehicle speed
- Position information

The ESP32 processes the GPS information and transfers it to Firebase.

### 7.4 Load Monitoring

A 10 kg load cell connected through the HX711 amplifier measures vehicle payload.

The ESP32 reads the load measurement and transfers the value to Firebase for dashboard visualization.

## ☁️ 8. Firebase Cloud Integration

Firebase Cloud Firestore acts as the cloud database connecting the ESP32 hardware and Flutter application.

### 8.1 Data Flow

1. ESP32 collects sensor readings.
2. The collected information is transmitted through Wi-Fi.
3. Firebase Cloud Firestore stores vehicle information.
4. Flutter retrieves the stored vehicle data.
5. Dashboard components display the latest available information.

### 8.2 Firestore Database Structure

**Collection:** `vehicles`

**Document:** `EV-01`

```text
Firebase Project
       |
       └── vehicles
              |
              └── EV-01
                     |
                     ├── vehicleID
                     ├── voltage
                     ├── current
                     ├── power
                     ├── temperature1
                     ├── temperature2
                     ├── temperature3
                     ├── temperature4
                     ├── load
                     ├── latitude
                     ├── longitude
                     ├── speed
                     ├── status
                     ├── plannedRouteDestination
                     ├── plannedRouteDistanceKm
                     └── plannedRouteDurationMinutes
```

Additional fields can be included according to the application implementation.

## 📱 9. Flutter Fleet Monitoring Dashboard

The Flutter application provides a centralized interface for EV fleet monitoring.

### Application Modules

| Module | Functionality |
|---|---|
| Dashboard | Overall fleet status and vehicle summary |
| Vehicles | Individual vehicle information |
| Live Tracking | GPS-based vehicle location |
| Battery Monitoring | Voltage, current, power and temperature |
| Load Monitoring | Vehicle payload information |
| Route Optimization | Route planning and distance information |
| Alerts | Vehicle and battery warnings |
| Analytics | Fleet information and monitoring statistics |
| Settings | Application configuration |

### 9.1 Dashboard

Displays an overall fleet summary, vehicle status and important monitoring information.

### 9.2 Battery Monitoring

Displays battery voltage, current, power, temperature and estimated battery information.

### 9.3 Live Tracking

Uses GPS location information to display the vehicle's geographical position.

### 9.4 Load Monitoring

Displays vehicle payload information collected through the load cell.

## 🗺️ 10. Route Planning and Charging-Station Information

The application incorporates map-related functionality to support destination-based route planning and charging-station discovery.

The mapping services used include:

- **OpenStreetMap:** Map visualization.
- **OpenRouteService:** Route information and distance estimation.
- **Open Charge Map:** Charging-station information.

The route-planning module supports the display of destination information, planned route distance and estimated travel duration.

## 📈 11. Energy-Aware Range Estimation

The project incorporates a range-estimation feature intended to consider multiple vehicle operating parameters.

The estimation considers:

- Battery condition.
- Vehicle speed.
- Vehicle payload.
- Motor operating conditions.
- Route distance.
- Road gradients and terrain.

The purpose is to support better energy utilization and vehicle route planning.

The accuracy of the estimation depends on sensor calibration, vehicle specifications and practical road-test validation.

## 📊 12. Experimental Demonstration

The ESP32 Serial Monitor provides sensor readings collected from the physical prototype.

### Example Recorded Parameters

| Parameter | Example Reading |
|---|---:|
| Battery Voltage | 11.42 V |
| Battery Current | 123.50 mA |
| Battery Power | 1.41 W |
| Temperature Sensor 1 | 23.75 °C |
| Temperature Sensor 2 | 34.38 °C |
| Temperature Sensor 3 | 30.50 °C |
| Temperature Sensor 4 | 31.37 °C |
| GPS Latitude | 13.395903 |
| GPS Longitude | 77.726114 |
| GPS Speed | 0.46 km/h |

*These are example readings from a recorded test session and are not fixed system specifications.*

## 🛠️ 13. Problems Faced and Solutions Implemented

During the development of the project, several technical challenges were encountered in hardware interfacing, sensor calibration, power management, cloud communication and application integration.

The following table summarizes the major challenges and the approaches used to address them.

### 13.1 Hardware and Sensor Integration Issues

| Problems Encountered | Solutions / Troubleshooting |
|---|---|
| INA219 sensor was not detected by ESP32. | Checked I2C wiring, SDA and SCL pin assignments, power supply and common ground connections. |
| Incorrect battery voltage readings. | Rechecked sensor placement and compared measurements with a multimeter. |
| I2C hardware timeout errors. | Verified wiring, I2C configuration and individual sensor communication. |
| INA219 readings changed unexpectedly when the motor was connected. | Investigated sensor placement, power supply connections and motor-related electrical disturbances. |
| DS18B20 displayed -127°C readings. | Checked OneWire wiring, sensor connections and individual sensor operation. |
| Load cell produced fluctuating values. | Rechecked HX711 connections, calibration factors and measurements using known weights. |
| GPS initially failed to provide valid location information. | Checked module connections, NMEA data reception and satellite positioning. |
| Voltage regulation difficulties. | Used a buck converter for regulated power supply and checked common ground connections. |

### 13.2 ESP32 Firmware and Communication Issues

| Problems Encountered | Solutions / Troubleshooting |
|---|---|
| ESP32 failed to communicate with certain sensors. | Verified library compatibility, pin configurations and sensor connections. |
| Inconsistent sensor readings in Serial Monitor. | Performed individual sensor testing and checked measurement calculations. |
| Wi-Fi connection difficulties. | Verified network credentials and network availability. |
| Firebase data synchronization issues. | Checked Firebase configuration, authentication and database paths. |
| Sensor values were not consistently reflected in Firestore. | Verified the upload process, document structure and field names. |

### 13.3 Firebase and Flutter Integration Issues

| Problems Encountered | Solutions / Troubleshooting |
|---|---|
| Firebase configuration difficulties. | Verified project configuration and connection settings. |
| Mismatch between ESP32 and Firestore field names. | Standardized field names and checked data types. |
| Dashboard values did not match the latest sensor readings. | Checked Firestore updates and Flutter data retrieval logic. |
| Map and route integration difficulties. | Configured the required mapping services and checked API credentials. |
| Charging-station information integration challenges. | Checked the charging-station service configuration and API availability. |

### 13.4 Important Technical Learnings

The troubleshooting process provided practical experience in:

- I2C communication and sensor interfacing.
- Battery measurement and voltage regulation.
- Sensor calibration and measurement accuracy.
- GPS data acquisition and processing.
- ESP32 Wi-Fi communication.
- Firebase authentication and cloud database integration.
- Flutter and Firebase connectivity.
- API configuration and map integration.
- Hardware debugging and system-level testing.

## 🔧 14. Troubleshooting Guide

| Issue | Recommended Check |
|---|---|
| ESP32 not detected | Check USB cable, driver and COM port. |
| INA219 not responding | Check I2C address, SDA, SCL and power connections. |
| Incorrect voltage measurement | Compare with a multimeter and verify sensor wiring. |
| DS18B20 showing invalid readings | Check OneWire connections and sensor identification. |
| HX711 fluctuating readings | Check load cell wiring and recalibrate. |
| GPS showing zero coordinates | Check antenna placement and satellite reception. |
| Wi-Fi disconnected | Verify network availability and credentials. |
| Firebase upload failure | Check authentication, database rules and document paths. |
| Flutter dashboard not updating | Verify Firestore connectivity, field names and data types. |
| Map not loading | Verify API key, service configuration and network restrictions. |

### Hardware Safety

- Disconnect the battery before modifying power connections.
- Use an appropriate BMS and fuse.
- Ensure proper insulation of battery connections.
- Use correctly rated voltage regulators.
- Never connect battery voltage directly to ESP32 GPIO pins.
- Verify polarity and voltage before powering the circuit.

## 📸 15. Project Demonstration and Screenshots

The gallery follows the order of the screenshots in the project demonstration PDF: Fleet Owner Portal, EV User Portal, ESP32 firmware, Firebase Cloud Firestore and the physical prototype.

### 15.1 Fleet Owner Portal

<table>
<tr>
<td width="50%" align="center"><b>Owner Login</b><br><img src="screenshots/owner/01_login_owner.png" width="100%" alt="Fleet owner login"></td>
<td width="50%" align="center"><b>Owner Dashboard</b><br><img src="screenshots/owner/02_owner_dashboard.png" width="100%" alt="Fleet owner dashboard"></td>
</tr>
<tr>
<td align="center"><b>Fleet Status Overview</b><br><img src="screenshots/owner/03_owner_dashboard_fleet_status.png" width="100%" alt="Fleet status overview"></td>
<td align="center"><b>Dashboard Alerts and Route Overview</b><br><img src="screenshots/owner/04_owner_dashboard_alerts.png" width="100%" alt="Dashboard alerts and route overview"></td>
</tr>
<tr>
<td align="center"><b>Vehicle Management</b><br><img src="screenshots/owner/05_vehicle_management.png" width="100%" alt="Vehicle management"></td>
<td align="center"><b>Live Vehicle Tracking and Charging Station Details</b><br><img src="screenshots/owner/06_owner_live_tracking.png" width="100%" alt="Owner live vehicle tracking"></td>
</tr>
<tr>
<td align="center"><b>Battery Monitoring Overview</b><br><img src="screenshots/owner/07_owner_live_tracking_charger_details.png" width="100%" alt="Live tracking and charging station details"></td>
<td align="center"><b>Battery Details and Range Estimation</b><br><img src="screenshots/owner/08_owner_battery_monitoring.png" width="100%" alt="Owner battery monitoring overview"></td>
</tr>
<tr>
<td align="center"><b>Battery Analytics and Performance Graphs</b><br><img src="screenshots/owner/09_owner_battery_monitoring_details.png" width="100%" alt="Battery details and range estimation"></td>
<td align="center"><b>Additional Battery Analytics</b><br><img src="screenshots/owner/10_battery_analytics.png" width="100%" alt="Battery analytics and performance graphs"></td>
</tr>
<tr>
<td align="center"><b>Load Monitoring</b><br><img src="screenshots/owner/11_load_monitoring.png" width="100%" alt="Vehicle load monitoring"></td>
<td align="center"><b>Route Optimization</b><br><img src="screenshots/owner/12_route_optimization.png" width="100%" alt="Route optimization"></td>
</tr>
<tr>
<td align="center"><b>Fleet Alerts</b><br><img src="screenshots/owner/13_alerts.png" width="100%" alt="Fleet alerts"></td>
<td align="center"><b>Fleet Analytics</b><br><img src="screenshots/owner/14_analytics.png" width="100%" alt="Fleet analytics"></td>
</tr>
<tr>
<td align="center"><b>Owner Settings</b><br><img src="screenshots/owner/15_owner_settings.png" width="100%" alt="Owner settings"></td>
<td></td>
</tr>
</table>

### 15.2 EV User Portal

<table>
<tr>
<td width="50%" align="center"><b>EV User Login</b><br><img src="screenshots/user/16_user_login.png" width="100%" alt="EV user login"></td>
<td align="center"><b>User Dashboard and Vehicle Summary</b><br><img src="screenshots/user/17_user_dashboard.png" width="100%" alt="User dashboard and vehicle summary"></td>
</tr>
<tr>
<td align="center"><b>Live Vehicle Tracking</b><br><img src="screenshots/user/18_user_live_tracking.png" width="100%" alt="User live vehicle tracking"></td>
<td align="center"><b>Battery Monitoring Overview</b><br><img src="screenshots/user/19_user_battery_monitoring.png" width="100%" alt="User battery monitoring overview"></td>
</tr>
<tr>
<td align="center"><b>Battery Details and Range Estimation</b><br><img src="screenshots/user/20_user_battery_details.png" width="100%" alt="User battery details and range estimation"></td>
<td align="center"><b>Route and Charging Information</b><br><img src="screenshots/user/21_user_route_charging.png" width="100%" alt="User route and charging information"></td>
</tr>
</table>

### 15.3 ESP32 Firmware and Serial Output

<table>
<tr>
<td width="50%" align="center"><b>ESP32 Serial Monitor Readings</b><br><img src="screenshots/arduino/22_arduino_serial_monitor.png" width="100%" alt="ESP32 serial monitor readings"></td>
<td align="center"><b>ESP32 Firmware Code and Execution Output</b><br><img src="screenshots/arduino/23_arduino_code_and_output.png" width="100%" alt="ESP32 firmware code and execution output"></td>
</tr>
</table>

### 15.4 Firebase Cloud Firestore

**EV-01 Sensor Data Stored in Firebase Cloud Firestore**

<p align="center">
<img src="screenshots/firebase/24_firebase_firestore.png" width="75%" alt="EV-01 sensor data stored in Firebase Cloud Firestore">
</p>

### 15.5 Physical Prototype and Complete Project Setup

<table>
<tr>
<td width="50%" align="center"><b>EV Fleet Hardware Prototype</b><br><img src="hardware/25_hardware_prototype.png" width="100%" alt="EV Fleet hardware prototype"></td>
<td align="center"><b>Complete Project Setup</b><br><img src="hardware/26_complete_project_setup.png" width="100%" alt="Complete EV Fleet project setup with laptop and prototype"></td>
</tr>
</table>

## ⚙️ 16. Installation and Execution

### 16.1 Prerequisites

- Arduino IDE.
- ESP32 board package.
- Flutter SDK.
- Dart SDK.
- Visual Studio Code.
- Firebase project.
- Required sensor libraries.
- Mapping service API credentials, where applicable.

### 16.2 ESP32 Firmware Setup

1. Install Arduino IDE.
2. Install the ESP32 board package.
3. Install the required sensor and Firebase libraries.
4. Open the ESP32 firmware.
5. Configure Wi-Fi and Firebase connection details.
6. Select DOIT ESP32 DEVKIT V1.
7. Select the appropriate COM port.
8. Upload the firmware.
9. Open Serial Monitor at the configured baud rate.

### 16.3 Firebase Setup

1. Create a Firebase project.
2. Enable Cloud Firestore.
3. Configure the required authentication method.
4. Create the `vehicles` collection.
5. Create the required vehicle document.
6. Configure the ESP32 and Flutter application with appropriate Firebase settings.
7. Apply secure Firestore rules.

### 16.4 Flutter Application Setup

Open the Flutter project directory and execute:

Install dependencies:

```bash
flutter pub get
```

Run the application in Chrome:

```bash
flutter run -d chrome
```

Run the application on a connected device:

```bash
flutter run
```

Configure Firebase and mapping credentials before running the application.

## 🔐 17. Security Considerations

- Never upload Wi-Fi passwords to GitHub.
- Do not expose Firebase login credentials.
- Keep API keys out of publicly accessible source files.
- Use environment configuration for sensitive information.
- Apply appropriate Firebase authentication.
- Configure restrictive Firestore security rules.
- Add sensitive configuration files to `.gitignore`.
- Rotate credentials if they have previously been exposed.

## 📁 18. Repository Structure

The repository currently uses the following main folders:

```text
EV-fleet-monitoring/
├── android/
├── assets/
├── docs/
├── hardware/
│   ├── 25_hardware_prototype.png
│   └── 26_complete_project_setup.png
├── ios/
├── lib/                 # Flutter application source
├── linux/
├── macos/
├── screenshots/
│   ├── arduino/
│   ├── firebase/
│   ├── owner/
│   └── user/
├── test/
├── web/
├── windows/
├── pubspec.yaml
├── firebase.json
└── README.md
```

## 🚀 19. Future Enhancements

- Machine-learning-based battery health prediction.
- Improved State of Charge (SoC) estimation.
- Accurate range prediction using practical road-test data.
- Intelligent charging scheduling.
- Advanced route optimization considering terrain and energy consumption.
- Predictive maintenance and fault detection.
- Multi-vehicle hardware integration.
- Improved sensor calibration and measurement reliability.
- Advanced energy consumption analysis.
- Enhanced fleet analytics and reporting.

## 👥 20. Project Team

**Department of Electronics and Communication Engineering**

**SJC Institute of Technology, Chickballapur, Karnataka, India.**

| Name | Role |
|---|---|
| Sai Shreeja M. P. | Team Leader |
| Shalini M. | Team Member |
| Varsha N. V. | Team Member |
| Yashvanth U. | Team Member |

## 🎓 21. Project Domain

- Internet of Things (IoT)
- Electric Vehicles (EV)
- Embedded Systems
- Cloud Computing
- Mobile Application Development
- Fleet Management
- Energy Monitoring

## 📝 22. Conclusion

The **AI-Driven IoT-Based EV Fleet Monitoring and Battery Management System** demonstrates the integration of embedded systems, IoT sensors, cloud computing and Flutter application development for electric vehicle fleet monitoring.

By combining battery monitoring, temperature measurement, GPS tracking and payload sensing with Firebase cloud communication, the prototype provides a centralized platform for observing vehicle operating conditions.

The project also incorporates route-planning, charging-station information and energy-aware range estimation to support EV logistics management.

The development process provided practical experience in hardware interfacing, sensor calibration, embedded programming, cloud integration, application development and troubleshooting.

The system establishes a foundation for further development of intelligent, connected and energy-efficient EV fleet management solutions.

---

**Developed by:** Electronics and Communication Engineering Students

**Institution:** SJC Institute of Technology, Chickballapur, Karnataka, India.
