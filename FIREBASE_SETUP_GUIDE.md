# Firebase Cloud Messaging Setup Guide

## Step 1: Get Firebase Project Details

1. Go to Firebase Console: https://console.firebase.google.com
2. Select your project "houserite-app"
3. Go to Project Settings (gear icon)
4. Note down:
   - Project ID: `houserite-app`
   - Sender ID: `195491650631`

## Step 2: Configure firebase_options.dart

Update `/Users/alfaruuki/Desktop/houserite_app1-main/client/lib/firebase_options.dart` with your actual credentials:

### For Web:
- Go to Project Settings > Your Apps > Web App
- Copy the firebaseConfig object
- Update the values in firebase_options.dart

### For Android:
- Go to Project Settings > Your Apps > Android
- Download google-services.json
- Place in `android/app/`

### For iOS:
- Go to Project Settings > Your Apps > iOS
- Download GoogleService-Info.plist
- Place in `ios/Runner/`

## Step 3: Configure Android

1. Open `android/build.gradle`:
```gradle
buildscript {
    dependencies {
        classpath 'com.google.gms:google-services:4.3.15'
    }
}
```

2. Open `android/app/build.gradle`:
```gradle
apply plugin: 'com.google.gms.google-services'

dependencies {
    implementation 'com.google.firebase:firebase-messaging'
}
```

## Step 4: Configure iOS

1. Open Xcode: `ios/Runner.xcworkspace`
2. Select Runner project
3. Go to Build Settings
4. Set minimum deployment target to iOS 11.0+

## Step 5: Add Notification Sounds

Create directories and add sound files:

### Android:
- Create: `android/app/src/main/res/raw/`
- Add sound files:
  - `property_alert.m4a`
  - `message_alert.m4a`
  - `default.m4a`

### iOS:
- Create: `ios/Runner/Sounds/`
- Add sound files:
  - `property_alert.aiff`
  - `message_alert.aiff`

## Step 6: Test the Implementation

After setup, run:
```bash
cd client
flutter run
```

Then test with backend API:
```bash
# Register FCM token
curl -X POST http://localhost:8000/api/v1/notifications/register-token \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"fcm_token": "device_token_here"}'

# Test notification
curl -X POST http://localhost:8000/api/v1/notifications/test \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json"
```

## Troubleshooting

If notifications don't work:
1. Check Firebase console shows your app is enabled
2. Verify firebase-adminsdk.json is in server root
3. Check app has notification permissions on device
4. Check logcat/console for errors
