# GPS Speedometer (Flutter Frontend - Option 1)

A Flutter Android application frontend for a GPS Speedometer project.

## Included screens

- Splash / Get Started
- Speedometer home
- Trip in progress
- Trip summary and save flow
- Trip history and trip details
- Settings (speed unit, GPS demo toggle, speed alerts)
- Live demo route
- Speed alert and adjustable speed limit
- Statistics based on trips saved during the current app session
- Help and FAQ

## Run in Android Studio

1. Open this folder in Android Studio.
2. Allow Flutter and Gradle to finish syncing.
3. Open the project terminal and run `flutter pub get`.
4. Start an Android emulator or connect an Android device with USB debugging enabled.
5. Run `flutter run` or press the Run button in Android Studio.

## Important frontend scope note

This build uses local in-memory demo data to make the frontend screens and interactions demonstrable without a backend. Speed values and the drawn route are simulated; real device GPS/location tracking, map tiles, cloud storage, and backend integration are not implemented in this Option 1 frontend build. Saved trips remain available while the app process is running and are cleared when the app is restarted.

## Validation

Run `flutter analyze` and `flutter test` from the project root before assessment.
