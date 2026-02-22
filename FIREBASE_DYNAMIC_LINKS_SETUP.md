# Firebase Dynamic Links Setup for HouseRite

## Overview
Firebase Dynamic Links automatically route users based on whether the app is installed:
- **App installed**: Opens app directly to property detail
- **App not installed**: Opens browser to landing page (houserite.ng)

## Setup Steps

### Step 1: Enable Dynamic Links in Firebase Console

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: **houserite** (or your project name)
3. Left sidebar → **Dynamic Links**
4. Click **"Get Started"** (if first time)
5. Accept the terms

### Step 2: Configure Dynamic Links Domain

1. In Dynamic Links section, you'll see your default domain:
   ```
   https://houserite.page.link/
   ```
   
2. **To use your custom domain** (houserite.ng):
   - Click **"Add domain"**
   - Enter: `houserite.ng`
   - Click **"Add domain"**
   - Follow verification steps (update DNS records)

For now, we'll use the default `houserite.page.link` - it works perfectly!

### Step 3: Update Flutter Code

**File**: `client/lib/apartmentDetailPage.dart`

Replace the share function:

```dart
Future<void> _shareProperty() async {
  // Using Firebase Dynamic Links format
  const dynamicLinkDomain = 'houserite.page.link';
  final deepLink = 'https://houserite.ng/property/${widget.propertyId}';
  
  // Construct dynamic link
  final dynamicLink = 'https://$dynamicLinkDomain/?link=${Uri.encodeComponent(deepLink)}&apn=com.houserite.app';

  final text = '🏡 Check out this property!\n\n'
      '${widget.description}\n'
      '💰 Price: ${widget.price}\n'
      '📍 Location: ${widget.location}\n\n'
      '🔗 View details: $dynamicLink\n\n'
      'Shared via HouseRite App';

  try {
    await Share.share(
      text,
      subject: 'HouseRite: ${widget.description}',
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Failed to share property'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}
```

### Step 4: Update Android Manifest

**File**: `client/android/app/src/main/AndroidManifest.xml`

The existing deep link configuration will handle the redirect. Firebase Dynamic Links will use the intent filter you already set up.

### Step 5: Install Firebase SDK (if needed)

Check if already in pubspec.yaml:
```yaml
firebase_core: ^2.24.0  ✅ Already there
firebase_dynamic_links: ^7.0.0  # Add this if not present
```

To add:
```bash
flutter pub add firebase_dynamic_links
```

### Step 6: Handle Dynamic Links in App

**File**: `client/lib/main.dart`

Add to HouseriteAppState:

```dart
// Initialize dynamic links listener
Future<void> _initDynamicLinks() async {
  try {
    final initialLink = await FirebaseDynamicLinks.instance.getInitialLink();
    if (initialLink != null) {
      _handleDynamicLink(initialLink.link);
    }
    
    // Listen for future links
    FirebaseDynamicLinks.instance.onLink.listen(
      (dynamicLinkData) {
        final uri = dynamicLinkData.link;
        debugPrint('🔗 Dynamic link received: $uri');
        _handleDynamicLink(uri);
      },
      onError: (error) {
        debugPrint('❌ Dynamic link error: $error');
      },
    );
  } catch (e) {
    debugPrint('Error initializing dynamic links: $e');
  }
}

void _handleDynamicLink(Uri uri) {
  if (uri.path.startsWith('/property/')) {
    final propertyId = uri.path.replaceFirst('/property/', '');
    debugPrint('🏠 Opening property: $propertyId');
    _navigatorKey.currentState?.pushNamed('/property/$propertyId');
  }
}
```

Call this in initState:
```dart
@override
void initState() {
  super.initState();
  _checkAuthState();
  _initDeepLinkListener();
  _initDynamicLinks();  // Add this
}
```

## How It Works

### When App is Installed:

```
User receives share: https://houserite.page.link/?link=https://houserite.ng/property/abc123...
                  ↓
         User clicks link
                  ↓
  Firebase detects app is installed
                  ↓
  Opens app directly with propertyId
                  ↓
  Shows property detail page ✅
```

### When App is NOT Installed:

```
User receives share: https://houserite.page.link/?link=https://houserite.ng/property/abc123...
                  ↓
         User clicks link
                  ↓
  Firebase detects app is NOT installed
                  ↓
  Redirects to https://houserite.ng
                  ↓
  Shows landing page with download button ✅
```

## Testing

### Test 1: App Installed
1. Install APK on device
2. Open app, create property
3. Share via WhatsApp
4. Click link → App opens to property ✅

### Test 2: App NOT Installed
1. Remove app from another device
2. Click same share link
3. Browser opens houserite.ng ✅

## Firebase Console Configuration

No additional setup needed! Dynamic Links are automatically enabled once you enable the feature.

## Benefits of Dynamic Links

✅ Automatic app detection
✅ Works across all platforms (Android, iOS, web)
✅ Free (included with Firebase)
✅ No additional setup beyond what's already done
✅ Tracks link analytics automatically
✅ Can shorten links

## Next Steps

1. Add `firebase_dynamic_links` to pubspec.yaml
2. Update share function in apartmentDetailPage.dart
3. Add dynamic links handler in main.dart
4. Test on device
5. Monitor analytics in Firebase Console

## Troubleshooting

**Links not working?**
- Ensure Firebase is initialized
- Check app package name is correct: `com.houserite.app`
- Verify deep link intent filter is in AndroidManifest.xml ✅

**App not opening?**
- Make sure app is actually installed
- Check propertyId is being passed correctly
- Verify route handler in onGenerateRoute

**Landing page not showing?**
- Ensure houserite.ng is accessible
- Check browser console for errors
- Verify DNS is pointing to correct server

---

**Status**: Ready to implement ✅
**Complexity**: Medium
**Time to implement**: 15 minutes
