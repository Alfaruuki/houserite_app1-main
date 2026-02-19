# Content Management System - Implementation Guide

## Overview
A comprehensive content management system has been added to allow admins to manage dynamic content like payment account details, terms, and privacy policies.

## Features

### 1. **Bank Details Management**
- Admin can update bank account information displayed on checkout page
- Fields:
  - Bank Name
  - Account Number
  - Account Name
- Changes reflected in real-time on checkout page
- Default fallback values if not configured

### 2. **Extensible Architecture**
- Generic content management system for future features
- Support for Terms & Conditions, Privacy Policy, FAQ, etc.
- Flexible JSON-based storage

### 3. **Admin Dashboard Integration**
- New "Content" tile on admin dashboard
- Quick navigation to content management interface
- Icon-based interface for easy identification

## Frontend Components

### AdminContentManagementPage
**Location:** `client/lib/AdminContentManagementPage.dart`

**Features:**
- Clean, professional UI with card-based layout
- Bank details form with three input fields
- Save button with loading state and success indication
- Info box explaining usage
- Coming Soon sections for future features (Terms, Privacy, FAQ)

**Functionality:**
```dart
// Load existing content on page init
_loadContent() // Fetches bank details from API

// Save changes
_saveBankDetails() // Posts updated details to backend

// Error handling and user feedback with SnackBars
```

### Admin Dashboard Update
**Location:** `client/lib/adminDashboardPage.dart`

**Changes:**
- Added content management tile with article icon
- Routes to `/admin/content`
- Follows existing admin dashboard pattern

### Route Registration
**Location:** `client/lib/main.dart`

**Route:**
```dart
'/admin/content': (context) => const AdminContentManagementPage(),
```

## Backend API

### Database Model
**Location:** `server/app/models.py`

```python
class ContentManagement(Base):
    __tablename__ = "content_management"
    
    id = Column(UUID...)  # Primary key
    content_type = Column(String, unique=True)  # 'bank_details', etc
    content_data = Column(JSON)  # Flexible data storage
    created_at = Column(DateTime)
    updated_at = Column(DateTime)
```

### Endpoints
**Location:** `server/app/api/v1/endpoints/admin_content.py`

#### 1. Get Bank Details
```
GET /api/v1/admin/bank-details
Authorization: Bearer {token}

Response:
{
  "bank_name": "Jaiz Bank",
  "account_number": "1234 5678 9012 3456",
  "account_name": "Houserite Ltd"
}
```
- Accessible to all authenticated users (for checkout page)
- Returns default values if not configured

#### 2. Update Bank Details
```
POST /api/v1/admin/bank-details
Authorization: Bearer {admin_token}
Content-Type: application/json

Body:
{
  "bank_name": "Jaiz Bank",
  "account_number": "1234 5678 9012 3456",
  "account_name": "Houserite Ltd"
}

Response:
{
  "message": "Bank details updated successfully",
  "data": {...}
}
```
- Admin-only access (verified via `verify_admin` middleware)
- Validates all required fields
- Returns 403 Forbidden if user is not admin

#### 3. Generic Content Management (Future Use)
```
GET /api/v1/admin/content/{content_type}
POST /api/v1/admin/content/{content_type}
DELETE /api/v1/admin/content/{content_type}
```
- Same admin verification required
- Supports any content type (terms, privacy, faq, etc)

## API Service Integration

### Updated Methods
**Location:** `client/lib/Service/api_service.dart`

```dart
// Fetch bank details (with fallback defaults)
static Future<Map<String, dynamic>> getBankDetails({
  String? token,
}) async { ... }

// Save bank details (POST request)
static Future<void> saveBankDetails({
  required Map<String, dynamic> bankDetails,
  required String token,
}) async { ... }
```

**Features:**
- Automatic error handling
- Graceful fallback to defaults if API fails
- Timeout protection (10 seconds)
- JSON encoding/decoding

## Data Flow

### Updating Bank Details
```
Admin → AdminContentManagementPage
  ↓
Fill form fields (bank name, account #, account name)
  ↓
Click "Save Bank Details"
  ↓
_saveBankDetails() → ApiService.saveBankDetails()
  ↓
POST /api/v1/admin/bank-details
  ↓
Backend validates fields, saves to database
  ↓
Returns success message
  ↓
Show success SnackBar, UI updates
```

### Customer Viewing Bank Details
```
Customer → Checkout Page
  ↓
Page loads → ApiService.getBankDetails()
  ↓
GET /api/v1/admin/bank-details
  ↓
Backend fetches from database (or returns defaults)
  ↓
Display bank details on checkout page
  ↓
Customer can transfer money using provided details
```

## Testing the System

### 1. Admin Access
1. Login as admin account
2. Navigate to Admin Dashboard
3. Click on "Content" tile
4. Should see bank details form

### 2. Update Bank Details
1. Modify bank name, account number, or account name
2. Click "Save Bank Details"
3. Should see success message: "✅ Bank details saved successfully"
4. Form should remain populated

### 3. Verify on Checkout Page
1. Logout and login as regular user
2. Navigate to any property
3. Click "Checkout" or "Proceed to Payment"
4. Scroll down to see bank transfer section
5. Verify updated bank details are displayed

### 4. API Testing (via curl)
```bash
# Get bank details
curl -X GET https://houseapp-871194659701.europe-west1.run.app/api/v1/admin/bank-details \
  -H "Authorization: Bearer {token}"

# Update bank details (admin only)
curl -X POST https://houseapp-871194659701.europe-west1.run.app/api/v1/admin/bank-details \
  -H "Authorization: Bearer {admin_token}" \
  -H "Content-Type: application/json" \
  -d '{
    "bank_name": "New Bank",
    "account_number": "0987 6543 2109 8765",
    "account_name": "New Company Ltd"
  }'
```

## Future Extensions

The system is designed to be extensible. To add more content types:

### 1. Frontend
1. Add new input fields to `AdminContentManagementPage`
2. Create save function similar to `_saveBankDetails()`
3. Add section to the UI

### 2. Backend
1. Use existing POST `/api/v1/admin/content/{content_type}` endpoint
2. No code changes needed - just POST with desired content_type and data

### 3. Display
1. Update respective pages (checkout, settings, etc) to fetch and display content
2. Use `ApiService.getBankDetails()` pattern to fetch from `/api/v1/admin/content/{type}`

## Deployment Status

✅ **Frontend:** Committed to https://github.com/Alfaruuki/houserite_app1-main.git
- Branch: main
- Commit: a0361dd

✅ **Backend:** Deployed to Cloud Run
- Repository: https://github.com/Alfaruuki/houseriteapp-main-backend.git
- Commit: cb381e3
- Auto-deployed to: https://houseapp-871194659701.europe-west1.run.app

## Files Changed

### Frontend
- ✅ `client/lib/AdminContentManagementPage.dart` (NEW)
- ✅ `client/lib/adminDashboardPage.dart` (MODIFIED)
- ✅ `client/lib/main.dart` (MODIFIED)
- ✅ `client/lib/Service/api_service.dart` (MODIFIED)

### Backend
- ✅ `server/app/models.py` (MODIFIED)
- ✅ `server/app/main.py` (MODIFIED)
- ✅ `server/app/api/v1/endpoints/admin_content.py` (NEW)

## Security Considerations

✅ Admin-only access via `verify_admin` middleware
✅ Token-based authentication on all endpoints
✅ Input validation (required fields check)
✅ Error handling with appropriate HTTP status codes
✅ 403 Forbidden for non-admin users
✅ 404 Not Found for missing content
✅ 500 Server Error for database issues

## Performance

- Minimal database queries (single lookup per request)
- JSON-based flexible schema (no schema migrations needed)
- Caching can be added at frontend level
- Cloud Run auto-scales based on demand

## Next Steps

1. **Test the system:** Update bank details and verify on checkout page
2. **Add more content types:** Terms, Privacy Policy, FAQ using same pattern
3. **Add content approval workflow:** Optional review step before publishing
4. **Add audit logging:** Track who changed what and when
5. **Add versioning:** Keep history of previous content versions
