#  AI-Driven IoT-Based EV Fleet Monitoring and Battery Management System for EV Logistics Route Optimization

<p align="center">

**An Intelligent IoT-Based Platform for Electric Vehicle Monitoring, Battery Management and Logistics Route Optimization**

</p>

---
## 👨‍💻 My Role: Team Member

This is our ECE major project at SJC Institute of Technology. This repository contains the project developed collaboratively by our team.

### My Contributions
- Contributed to project development and implementation.
- Worked on Flutter application development and dashboard integration.
- Contributed to Firebase integration and data management.
- Supported overall system integration and project documentation.

**Team Leader:** Sai Shreeja M. P.  
**Team:** Shalini M., Varsha N. V., Yashvanth U.  
**Guide:** Dr. Pranjala Tiwari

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

The project follows a **sensor-to-edge-to-cloud-to-application** architecture. The ESP32 collects measurements from the connected sensors, sends the available vehicle data over Wi-Fi to Firebase Cloud Firestore, and the Flutter application reads the stored data for fleet monitoring.

### 4.1 High-Level Architecture

```mermaid
flowchart TB
    subgraph VEH["EV Prototype and Sensors"]
        INA["INA219<br/>Battery voltage and current"]
        TEMP["4 × DS18B20<br/>Temperature"]
        GPS["NEO-6M GPS<br/>Location and speed"]
        LOAD["Load cell + HX711<br/>Payload"]
        BAT["3S battery pack + BMS"]
    end

    ESP["ESP32<br/>Sensor acquisition and processing"]
    WIFI["Wi-Fi"]
    FIRE["Firebase Cloud Firestore"]
    APP["Flutter Fleet Monitoring App"]

    BAT --> INA
    INA --> ESP
    TEMP --> ESP
    GPS --> ESP
    LOAD --> ESP
    ESP --> WIFI --> FIRE
    FIRE --> APP

    subgraph UI["Application Features"]
        DASH["Fleet dashboard"]
        BM["Battery and temperature monitoring"]
        TRACK["Live vehicle tracking"]
        PAYLOAD["Load monitoring"]
        ROUTE["Route and charging information"]
        ALERT["Alerts and analytics"]
    end

    APP --> DASH
    APP --> BM
    APP --> TRACK
    APP --> PAYLOAD
    APP --> ROUTE
    APP --> ALERT
```

### 4.2 Hardware Layer

- **ESP32:** Main controller for reading sensors and communicating with the cloud.
- **INA219:** Measures battery-side voltage and current; power can be calculated from the measurements.
- **DS18B20 sensors:** Collect temperature readings at multiple points.
- **NEO-6M GPS:** Supplies location and speed data when a valid GPS fix is available.
- **Load cell and HX711:** Measure the prototype payload after calibration.
- **3S battery pack and BMS:** Provide the prototype's battery supply and cell protection.

### 4.3 Cloud and Application Layer

1. The ESP32 reads the connected sensors.
2. Firmware prepares the measurements and sends available fields through Wi-Fi.
3. Firebase Cloud Firestore stores the vehicle data in the configured collection/document.
4. The Flutter application retrieves the stored values.
5. Dashboard modules display the vehicle, battery, temperature, load and location information.
6. Route and charging information are presented by the application using its configured map/service integrations.

### 4.4 Data Flow

```mermaid
sequenceDiagram
    participant S as Sensors
    participant E as ESP32
    participant F as Firebase Firestore
    participant A as Flutter App
    S->>E: Sensor measurements
    E->>E: Read and prepare data
    E->>F: Upload vehicle fields over Wi-Fi
    F-->>A: Stored vehicle data
    A->>A: Update dashboard views
    A-->>A: Show monitoring, tracking and alerts
```

### 4.5 Range Estimation and Route Features

The application includes range-estimation and route-planning features. Range estimation can use available battery, speed, payload and operating-condition inputs. Route and charging information use the configured map and service integrations.

These are application-level features; the presence of an AI-labelled feature does not by itself establish that a trained machine-learning model is deployed. Estimation accuracy should be validated against measured vehicle performance and road tests.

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

The following project images are grouped into collapsible sections to keep the README compact. Expand a category to view its screenshots.

<details>
<summary><strong>Owner Portal</strong></summary>

### 15.1 Owner Portal

**Owner portal login**

![Owner portal login](assets/screenshots/owner/01_owner_login.png)

**Owner dashboard overview**

![Owner dashboard overview](assets/screenshots/owner/02_owner_dashboard_overview.png)

**Fleet status**

![Fleet status](assets/screenshots/owner/03_owner_dashboard_fleet_status.png)

**Dashboard route and alerts**

![Dashboard route and alerts](assets/screenshots/owner/04_owner_dashboard_route_and_alerts.png)

**Vehicle management**

![Vehicle management](assets/screenshots/owner/05_vehicle_management.png)

**Live vehicle tracking**

![Live vehicle tracking](assets/screenshots/owner/06_owner_live_vehicle_tracking.png)

**Charging station details**

![Charging station details](assets/screenshots/owner/07_owner_live_tracking_charging_station_details.png)

**Battery monitoring overview**

![Battery monitoring overview](assets/screenshots/owner/08_owner_battery_monitoring_overview.png)

**Battery details and range estimation**

![Battery details and range estimation](assets/screenshots/owner/09_owner_battery_details_and_range_estimation.png)

**Battery analytics and performance graphs**

![Battery analytics and performance graphs](assets/screenshots/owner/10_owner_battery_analytics_performance_graphs.png)

**Load monitoring**

![Load monitoring](assets/screenshots/owner/11_owner_load_monitoring.png)

**Route optimization**

![Route optimization](assets/screenshots/owner/12_owner_route_optimization.png)

**Fleet alerts overview**

![Fleet alerts overview](assets/screenshots/owner/13_owner_fleet_alerts_overview.png)

**Fleet alert details**

![Fleet alert details](assets/screenshots/owner/14_owner_fleet_alert_details.png)

**Fleet analytics**

![Fleet analytics](assets/screenshots/owner/15_owner_fleet_analytics.png)

**Owner settings**

![Owner settings](assets/screenshots/owner/16_owner_settings.png)

</details>

<details>
<summary><strong>User Portal</strong></summary>

### 15.2 User Portal

**User portal login**

![User portal login](assets/screenshots/user/17_user_login.png)

**User dashboard and vehicle summary**

![User dashboard and vehicle summary](assets/screenshots/user/18_user_dashboard_vehicle_summary.png)

**User live vehicle tracking**

![User live vehicle tracking](assets/screenshots/user/19_user_live_vehicle_tracking.png)

**User battery monitoring overview**

![User battery monitoring overview](assets/screenshots/user/20_user_battery_monitoring_overview.png)

**User battery details and range estimation**

![User battery details and range estimation](assets/screenshots/user/21_user_battery_details_and_range.png)

**Route and charging information**

![Route and charging information](assets/screenshots/user/22_user_route_and_charging_information.png)

</details>

<details>
<summary><strong>ESP32 Firmware and Serial Monitor</strong></summary>

### 15.3 ESP32 Firmware and Serial Monitor

**ESP32 Serial Monitor readings**

![ESP32 Serial Monitor readings](assets/screenshots/arduino/23_esp32_serial_monitor_readings.png)

**ESP32 firmware code and output**

![ESP32 firmware code and output](assets/screenshots/arduino/24_esp32_firmware_code_and_output.png)

</details>

<details>
<summary><strong>Firebase Cloud Firestore</strong></summary>

### 15.4 Firebase Cloud Firestore

**Firebase Firestore sensor data**

![Firebase Firestore sensor data](assets/screenshots/firebase/25_firebase_firestore_sensor_data.png)

</details>

<details>
<summary><strong>Hardware Prototype</strong></summary>

### 15.5 Hardware Prototype

**EV fleet hardware prototype**

![EV fleet hardware prototype](assets/hardware/26_ev_fleet_hardware_prototype.png)

**Complete project setup**

![Complete project setup](assets/hardware/27_complete_project_setup.png)

</details>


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

The repository contains the Flutter application source, supporting documentation and the project demonstration images.

```text
EV-fleet-monitoring/
├── assets/
│   ├── screenshots/
│   │   ├── owner/      # Owner portal screenshots
│   │   ├── user/       # User portal screenshots
│   │   ├── arduino/    # ESP32 firmware and Serial Monitor
│   │   └── firebase/   # Firebase Firestore screenshot
│   └── hardware/       # Physical prototype photographs
├── android/
├── docs/
├── ios/
├── lib/                # Flutter application source
├── linux/
├── macos/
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
| Dr. Pranjala Tiwari | Project Guide |
| [Sai Shreeja M. P.](https://github.com/SaiShreejaMP-2005) | Team Leader |
| Shalini M. | Team Member |
| Varsha N. V. | Team Member |
| [Yashvanth U.](https://github.com/Yashvanth-U) | Team Member / Repository Owner |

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
