# Deep Linking Setup - HouseRite Property Sharing

## Overview
This document explains the deep linking implementation for HouseRite property sharing. Users can now share property links (`https://houserite.ng/property/{propertyId}`) which will open directly in the app on mobile devices.

## Architecture

### Flow
```
User shares: https://houserite.ng/property/abc123
           ↓
Mobile device receives link
           ↓
App installed? → YES → Deep link listener catches it → Extracts propertyId → Navigates to property detail page
                ↓ NO
              Browser → Shows web version of property
```

## Changes Made

### 1. **Share Link Generation** 
**File**: `client/lib/apartmentDetailPage.dart`

Updated the share function to use the correct domain:
```dart
const appUrl = 'https://houserite.ng';
final deepLink = '$appUrl/property/${widget.propertyId}';
```

**Before**: `https://houseriteapp.com` (non-existent domain)
**After**: `https://houserite.ng` (your actual domain)

### 2. **Deep Link Listener** 
**File**: `client/lib/main.dart`

Added imports:
```dart
import 'package:app_links/app_links.dart';
import 'dart:async';
```

Added to HouseriteAppState:
- `_deepLinkSubscription`: StreamSubscription for listening to links
- `_navigatorKey`: Global navigator key for programmatic navigation
- `_initDeepLinkListener()`: Initializes the app_links listener
- `_handleDeepLink()`: Parses URI and extracts propertyId
- Deep link route handler in `onGenerateRoute`

**How it works:**
1. App detects deep link: `https://houserite.ng/property/abc123`
2. Listener extracts propertyId: `abc123`
3. Routes to `/property/abc123`
4. Route handler navigates to HomePage first (ensures auth), then opens property detail

### 3. **Android Configuration**
**File**: `client/android/app/src/main/AndroidManifest.xml`

Added intent filter to MainActivity:
```xml
<intent-filter android:autoVerify="true">
    <action android:name="android.intent.action.VIEW" />
    <category android:name="android.intent.category.DEFAULT" />
    <category android:name="android.intent.category.BROWSABLE" />
    <data
        android:scheme="https"
        android:host="houserite.ng"
        android:pathPrefix="/property/" />
</intent-filter>
```

**What this does:**
- Tells Android to intercept links matching the pattern
- `android:autoVerify="true"` enables automatic verification
- App will handle `https://houserite.ng/property/*` links

### 4. **iOS Configuration**
**File**: `client/ios/Runner/Info.plist`

Added URL scheme configuration:
```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleURLName</key>
        <string>com.houserite.app</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>https</string>
        </array>
    </dict>
</array>
```

**What this does:**
- Registers the app to handle HTTPS URLs
- iOS will offer to open the link in HouseRite app when clicked

## Testing

### Android Testing
1. Build and install the app on Android device/emulator
2. Create a test link in your app
3. Share the link via WhatsApp, SMS, email, etc.
4. Click the link on the same device with app installed
5. App should open and navigate to property detail page

### iOS Testing
1. Build and install the app on iOS device
2. Create a test link
3. Share via iMessage, Mail, etc.
4. Click the link → App should open to property detail
5. If not working immediately, may need to wait for Apple's verification

### Web Testing
1. Share link from web app or click directly in browser
2. If app not installed: Shows web version of property
3. If app installed: Offers to open in app or browser

## Dependencies

The implementation uses:
- **app_links** ^6.1.0 - Already in pubspec.yaml ✅
- **flutter** - Core framework
- No new dependencies needed!

## Domain Configuration

### Prerequisites
Your domain `houserite.ng` must be set up correctly:

1. **DNS Records** - A or CNAME record pointing to your hosting
2. **SSL Certificate** - HTTPS must be enabled (required for deep links)
3. **Web Server** - Must serve the property page or redirect to app

### Recommended Setup
If you want users to see web version when app isn't installed:
1. Set up a web server at `houserite.ng`
2. Create route: `houserite.ng/property/{propertyId}`
3. Show property details with "Open in App" button
4. For app: Use deep link detection to go directly to detail page

## Common Issues & Solutions

### Issue: Deep links not working on Android
**Solution**: 
- Ensure app is built with signed APK/AAB (debug builds may not work)
- Check that AndroidManifest.xml has the intent filter
- Verify domain has HTTPS enabled

### Issue: iOS deep links not opening app
**Solution**:
- Build and install app fresh (not just run)
- Wait a few minutes for Apple's verification
- Check that Info.plist has CFBundleURLTypes

### Issue: Link opens browser instead of app
**Solution**:
- App may not be installed on user's device
- Browser will open link - this is expected behavior
- If app is installed, user should see "Open in HouseRite" prompt

### Issue: Property doesn't load after deep link
**Solution**:
- Check that propertyId is being extracted correctly
- Verify apartment detail page can accept propertyId parameter
- Check that API can fetch property with that ID
- May need to add property fetch when propertyId is provided

## Future Enhancements

1. **Web Support** - Set up `houserite.ng/property/{id}` web page
2. **Analytics** - Track how many users share and click links
3. **Smart Banners** - Show app install prompts for non-installed users
4. **Social Media Metadata** - Add OpenGraph tags for preview cards
5. **Link Shortening** - Use bit.ly or similar for cleaner share text

## Files Modified

```
client/lib/apartmentDetailPage.dart          ✅ Updated share URL
client/lib/main.dart                         ✅ Added deep link listener & route
client/android/app/src/main/AndroidManifest.xml  ✅ Added intent filter
client/ios/Runner/Info.plist                 ✅ Added URL scheme
```

## Verification Checklist

- [ ] Share URL shows `https://houserite.ng/property/{id}`
- [ ] Android intent filter is in manifest
- [ ] iOS URL scheme is in Info.plist
- [ ] App builds without errors
- [ ] Test share on Android device
- [ ] Test share on iOS device
- [ ] Click shared link with app installed → opens property detail
- [ ] Click shared link without app installed → shows error or web version

## Next Steps

1. **Test on real devices** - Try sharing and clicking links
2. **Set up web version** (optional) - Create web pages for users without app
3. **Monitor analytics** - Track deep link usage
4. **Rebuild and test** - After making changes to your app

---

**Implementation Date**: February 21, 2026
**Status**: ✅ Ready for Testing
