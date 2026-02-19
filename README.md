# Smart Public Event Parking - Flutter App

A complete Flutter application for managing public event parking using QR codes and Firebase Realtime Database.

## Features
- **Volunteer/Admin Role**: Login, Dashboard (Occupancy View), Zone Management, QR Scanner for Exit.
- **Visitor Role**: No login required. "Get Slot" allocates nearest free slot. View Ticket & QR.
- **Realtime Updates**: Live slot status changes using Firebase Streams.
- **Race Condition Handling**: Uses Firebase Transactions to ensure unique slot allocation.

## Setup Instructions

### 1. Firebase Configuration
1. Go to [Firebase Console](https://console.firebase.google.com/).
2. Create a new project.
3. **Authentication**: Enable "Email/Password" sign-in provider.
4. **Realtime Database**: Create a database. Start in **Test Mode** (or configure rules).
   - *Rules Warning*: For production, set proper read/write rules.
5. **Add Android App**:
   - Register app with package name: `com.example.smart_parking_event`
   - Download `google-services.json`.
   - Place it in: `android/app/google-services.json`.

### 2. Dependencies
Run the following in the project root:
```bash
flutter pub get
```

### 3. Run the App
```bash
flutter run
```

### 4. Initial Data Seeding
The app works best if Zones and Slots exist. Call `DatabaseService().initializeZones()` once (e.g., from a temporary button or main) or manually import JSON:
```json
{
  "zones": {
    "zoneA": { "name": "Zone A", "totalSlots": 20, "freeSlots": 20 },
    "zoneB": { "name": "Zone B", "totalSlots": 20, "freeSlots": 20 }
  },
  "slots": {
    "zoneA": {
       "A01": { "status": "free" },
       "A02": { "status": "free" }
       ...
    }
  }
}
```

## Future Extensions

### IoT Sensor Integration
- **Concept**: Install ultrasonic or magnetic sensors at each parking slot.
- **Implementation**:
  - Sensors send data (Occupied/Free) to an MQTT Broker or direct to Firebase via Cloud Functions.
  - The App listens to the same `slots` path.
  - **Benefit**: Removes need for manual entry scanning/checks. The app becomes a "Digital Twin" of the physical ground.

### Dynamic Pricing
- **Concept**: Charge more for peak hours or premium zones.
- **Implementation**:
  - Add `basePrice` to `ParkingZone` model.
  - In `ParkingSession`, calculate cost based on `duration * zone.priceRate`.
  - Add Stripe/Razorpay integration in `MyParkingScreen` before showing Exit QR.

### License Plate Recognition (ALPR)
- **Concept**: Cameras at entry/exit read status.
- **Implementation**:
  - Camera sends plate number to Cloud Function.
  - Cloud Function matches plate to Booking ID.
  - Auto-open boom barrier.
