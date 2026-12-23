# Screenshot and Photo Upload Guide

Use the project evidence PDF shared for the EV Fleet Monitoring project as the source. Keep the following order when adding the images to this repository.

## Suggested folders

```text
assets/
├── screenshots/
│   ├── owner/
│   ├── user/
│   ├── arduino/
│   └── firebase/
└── hardware/
    ├── prototype/
    └── complete_setup/
```

## Owner portal order

1. Owner login
2. Fleet dashboard
3. Fleet status and quick actions
4. Vehicle management
5. Live tracking map
6. Nearby charging-station details
7. Battery monitoring
8. Battery analytics and performance graphs
9. Load monitoring
10. Route optimization
11. Alerts
12. Analytics
13. Owner settings

## EV user portal order

1. User login
2. User dashboard
3. User live tracking
4. User battery monitoring
5. User battery details and range
6. User route and charging

## Embedded system and cloud evidence

1. Arduino Serial Monitor readings
2. Arduino firmware and output
3. Firebase Firestore EV-01 document
4. Hardware prototype (top view)
5. Complete project demonstration setup

## README image syntax

Use repository-relative paths. Example:

```markdown
![Owner dashboard](assets/screenshots/owner/owner_dashboard.png)
```

Keep filenames lowercase, use underscores instead of spaces, and make sure every image path in README matches the committed file path exactly. Do not upload Wi-Fi passwords, Firebase private keys, API secrets or account credentials in screenshots.
