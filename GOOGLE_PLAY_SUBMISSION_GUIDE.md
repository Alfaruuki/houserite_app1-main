# Google Play Store Submission Guide - Houserite App

## Step 1: Pre-Submission Checklist

### ✅ App Configuration
- [x] App name: `houseriteapp`
- [x] Package ID: `com.houserite.houseriteapp`
- [x] Current version: 1.0.0+1
- [x] Target SDK: Latest (already configured in build.gradle.kts)
- [x] Min SDK: Flutter default
- [x] Permissions configured in AndroidManifest.xml

### ✅ Prepare Assets

Before submitting, you'll need:

**1. App Icon (512x512 PNG)**
   - Location: `client/android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png`
   - Create high-quality icon
   - Current: `@mipmap/ic_launcher`

**2. Feature Graphic (1024x500 PNG)**
   - Banner displayed on Play Store
   - Should showcase app's key features

**3. Screenshots (minimum 2, up to 8)**
   - Minimum: 1080x1920 or 1440x2560
   - Show key features: home page, properties, checkout, profile
   - Can add text overlays

**4. Description**
   - Short description (80 characters max)
   - Full description (4000 characters max)
   - Should highlight: property listings, real estate marketplace, location-based search

**5. Promo Graphics**
   - Optional: 180x120 icon
   - Optional: 1024x500 promo banner

## Step 2: Create Signing Key

### Generate Upload Key (CRITICAL)

```bash
cd /Users/alfaruuki/Desktop/houserite_app1-main/client/android

# Generate keystore file
keytool -genkey -v -keystore ~/houserite_upload_key.jks \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10950 \
  -alias houserite_upload_key
```

**When prompted, fill in:**
- Password: Create a strong password (save it!)
- First/Last Name: Houserite
- Organization Unit: Development
- Organization: Houserite
- City: Your City
- State: Your State
- Country: NG (Nigeria)
- Certificate fingerprint: Will be generated

**IMPORTANT:** 
- Save the `.jks` file securely
- Never commit to git
- Never lose this file (you can't regenerate Android app signing)
- Password needed for all future updates

### Store signing configuration

Create `android/key.properties`:
```properties
storePassword=YOUR_PASSWORD_HERE
keyPassword=YOUR_PASSWORD_HERE
keyAlias=houserite_upload_key
storeFile=/path/to/houserite_upload_key.jks
```

**Don't commit `key.properties` to git!**

### Update build.gradle.kts

Add signing configuration to `client/android/app/build.gradle.kts`:

```gradle
android {
    ...
    
    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile file(keystoreProperties['storeFile'])
            storePassword keystoreProperties['storePassword']
        }
    }
    
    buildTypes {
        release {
            signingConfig signingConfigs.release
        }
    }
}
```

## Step 3: Build Release APK/AAB

### Build Android App Bundle (AAB) - Recommended
```bash
cd /Users/alfaruuki/Desktop/houserite_app1-main/client

flutter clean
flutter pub get
flutter build appbundle --release
```

Output: `client/build/app/outputs/bundle/release/app-release.aab`

### Or Build APK (Alternative)
```bash
flutter build apk --release --split-per-abi
```

## Step 4: Create Google Play Developer Account

1. **Go to:** https://play.google.com/console
2. **Sign in** with your Google account
3. **Pay registration fee:** $25 USD (one-time)
4. **Accept agreements**
5. **Complete account setup**

## Step 5: Create App on Play Console

1. **Click "Create app"**
2. **Fill in:**
   - App name: `Houserite`
   - Default language: English
   - App type: Application
   - Category: Real Estate
3. **Click "Create app"**

## Step 6: Fill in App Details

### Store Listing Tab

**1. Title (50 characters max)**
```
Houserite - Property Listing Platform
```

**2. Short Description (80 characters)**
```
Discover premium properties with Houserite's innovative real estate platform
```

**3. Full Description (4000 characters)**
```
Houserite is a modern real estate marketplace connecting buyers, sellers, and agents.

Key Features:
✓ Browse thousands of properties
✓ Advanced search and filters
✓ Direct messaging with property owners
✓ Secure payment processing
✓ Property favorites/saved listings
✓ Detailed property information with images
✓ Location-based property discovery
✓ Real-time notifications for new listings
✓ Secure messaging system
✓ Easy checkout and payment

Whether you're looking to buy, rent, or sell property, Houserite makes it easy with:
• Comprehensive property listings
• High-quality images and virtual tours
• Detailed property descriptions
• Owner/agent contact information
• Secure in-app messaging
• Safe payment options

Join thousands of users already finding their perfect property on Houserite.
```

**4. Screenshots (minimum 2)**
   - Upload 5-8 screenshots showing:
     - Home page with listings
     - Property detail page
     - Search/filter functionality
     - Checkout page
     - Messages/communications
     - User profile

**5. Feature Graphic (1024x500)**
   - Should show app name and key value proposition
   - Design suggestion: "Houserite - Find Your Perfect Property"

**6. App Icon (512x512)**
   - Should be your app's launcher icon
   - High quality, professional design

### Content Rating Questionnaire

1. Go to "Content rating" tab
2. Fill Google Play questionnaire
3. For real estate app: Usually "Everyone" rating

### Pricing & Distribution

1. **Price:** Set to "Free"
2. **Countries:** Select all or your target countries
3. **Devices:** Leave defaults (most phones/tablets)

### App Content

1. **Target audience:** Adults 18+ (Real Estate Professional/Investment)
2. **Ad Consent:** Select appropriate options

## Step 7: Add APK/AAB

1. **Go to "Release" tab**
2. **Click "Create new release"**
3. **Select "Production" track**
4. **Upload AAB file:**
   - `client/build/app/outputs/bundle/release/app-release.aab`
5. **Review version:**
   - Version code: 1 (auto-populated from pubspec.yaml)
   - Version name: 1.0.0 (auto-populated)
6. **Add release notes:**
   ```
   Initial release of Houserite property listing platform.
   
   Features:
   - Browse and search properties
   - Direct messaging
   - Secure checkout
   - Notifications
   ```
7. **Save & Review**

## Step 8: Check for Errors

Google Play Console will analyze your APK/AAB for:
- ✓ 64-bit support (ARM64-v8a architecture)
- ✓ Target SDK version compliance
- ✓ Permissions correctness
- ✓ App signing certificate

**If errors appear, fix them before proceeding.**

## Step 9: Compliance

Before submitting for review:

1. **Privacy Policy** (REQUIRED)
   - Go to "App content" → "Privacy policy"
   - Add link to your privacy policy
   - Or: Add to your website (e.g., houserite.com/privacy)

2. **Terms of Service** (RECOMMENDED)
   - Add link in your app
   - Link in store listing

3. **Data Safety**
   - Go to "Data safety" tab
   - Declare what data you collect:
     - User profile data (name, email, phone)
     - Location data
     - Photos (property images)
     - Messages (in-app chat)
   - Encryption in transit: Yes (HTTPS)
   - Data deletion: After account deletion

4. **Permissions Justification**
   - Location: Property search by location
   - Camera: Property image upload
   - Photos: Upload property images
   - Notifications: New listings & messages

## Step 10: Submit for Review

1. **Review all sections** in Play Console
2. **Click "Submit for review"** button
3. **Accept policies**
4. **Wait for review** (typically 24-48 hours)

## Important Notes

### Version Management
When updating your app:
1. Increment version in `pubspec.yaml`
   ```yaml
   version: 1.0.0+1  # Format: version+build_number
   ```
2. Update build number each release
3. Build new AAB
4. Upload to "Production" or test tracks

### Test Tracks First
For your first submission, consider:
1. **Internal Testing** (5 testers max)
2. **Closed Testing** (Up to 100 testers)
3. **Open Testing** (Public beta, any users can join)
4. Then: **Production** (Full public release)

This helps catch issues before full release.

### After Approval

Once approved:
- ✅ App appears in Play Store
- ✅ Users can install immediately
- ✅ You can see download numbers and ratings
- ✅ Crash reports available in Play Console

## Troubleshooting

**Issue: "Signature verification failed"**
- Make sure you're using the correct keystore
- Re-check key.properties file

**Issue: "64-bit support required"**
- Already handled by Flutter default configuration
- If error persists: `flutter build appbundle --release` should fix it

**Issue: "Target SDK too old"**
- Update targetSdk in build.gradle.kts to latest Android version

**Issue: "App crashes on startup"**
- Check Firebase initialization
- Verify API keys are correct
- Check Cloud Run backend status

## Checklist Before Submission

- [ ] Version number updated in pubspec.yaml
- [ ] Key signing file created and secured
- [ ] build.gradle.kts configured with signing
- [ ] AAB built successfully: `flutter build appbundle --release`
- [ ] App icon 512x512 PNG prepared
- [ ] Feature graphic 1024x500 PNG prepared
- [ ] Screenshots captured (minimum 5)
- [ ] Store listing filled in (title, description)
- [ ] Privacy policy URL set
- [ ] Data safety form completed
- [ ] Content rating questionnaire filled
- [ ] App category selected (Real Estate)
- [ ] AAB file uploaded to Play Console
- [ ] All fields reviewed and correct
- [ ] Google Play Store listing preview checked
- [ ] Submitted for review

## Support & Resources

- **Google Play Console Help:** https://support.google.com/googleplay/android-developer
- **Flutter Release Guide:** https://docs.flutter.dev/deployment/android
- **App Signing Guide:** https://support.google.com/googleplay/android-developer/answer/9842756

## Timeline

- **App review:** 1-3 hours to 24-48 hours
- **Approval notification:** Email to your Google Play account
- **Availability:** Immediate after approval
- **Statistics available:** Within 3-4 hours of first installations
