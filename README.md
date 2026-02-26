# CareMate – Intelligent Health Tracker

A mobile elder wellness and medication tracking app (Flutter) with Firebase backend and ML-based dependency classification.

## Features

- **User auth** – Register / login (email + password)
- **Health assessment** – Sliders for medication adherence, hydration, exercise, sleep, mood → **dependency category** (Independent / Moderately Dependent / Highly Dependent)
- **Dashboard** – Today’s medication, next reminder, quick actions
- **Medicines** – Add medicine with name, dosage, and reminder times; local notifications
- **Reminders** – List and toggle reminders on/off
- **History** – Medicine logs (taken vs missed)
- **Profile** – User details, retake assessment, sign out
- **Admin** – Admin login, dashboard (user count + dependency distribution), user list

## Setup

1. **Flutter**  
   Install [Flutter](https://flutter.dev) and ensure `flutter doctor` passes.

2. **Firebase**  
   - Create a project at [Firebase Console](https://console.firebase.google.com).  
   - Install FlutterFire CLI and generate config:
     ```bash
     dart pub global activate flutterfire_cli
     flutterfire configure
     ```
   - This overwrites `lib/firebase_options.dart` with your project’s keys.

3. **Firestore indexes**  
   If you use the medicine log stream with `where('userId')` and `orderBy('scheduledAt')`, create the composite index when the app first runs (link is in the error message) or in Firebase Console → Firestore → Indexes.

4. **Run the app**  
   ```bash
   flutter pub get
   flutter run
   ```

## Admin

- Use **Admin login** from the user login screen.
- The first email you use to sign in as admin is stored as the “admin email”; that user is treated as admin on later logins until you sign out.

## Project structure

- `lib/main.dart` – Entry point, Firebase init, `AuthService` provider
- `lib/app.dart` – MaterialApp with theme and router
- `lib/router/` – GoRouter routes
- `lib/theme/` – Elder-friendly theme (large touch targets, clear typography)
- `lib/models/` – User profile, medicine, medicine log, health assessment
- `lib/services/` – Auth, Firestore, dependency classifier (rule-based “ML”), notifications
- `lib/screens/` – User screens (splash, auth, assessment, ML result, dashboard, medicine, reminders, history, profile)
- `lib/admin/` – Admin login, dashboard, users list

## Design note

The spec describes a **Random Forest** classifier. This app uses a **rule-based** classifier over the same five inputs to produce the three dependency categories, so it runs fully on-device without a separate ML backend. You can replace it later with a TensorFlow Lite model or a cloud ML API.
