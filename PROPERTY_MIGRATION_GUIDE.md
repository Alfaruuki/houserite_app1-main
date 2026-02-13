# Property Management - FastAPI Backend Setup & Migration Guide

## Overview
This guide helps you migrate property data from Supabase to PostgreSQL and set up the FastAPI backend for property management.

## Files Created/Updated

### Backend (Python/FastAPI)
1. **models.py** - Added `Property` SQLAlchemy model
2. **schemas.py** - Added property Pydantic schemas (Create, Update, Response, List)
3. **crud.py** - Added property CRUD operations (full)
4. **endpoints/properties.py** - Created properties API endpoints
5. **api/v1/security.py** - Created security module for authentication
6. **main.py** - Updated to include properties router
7. **migrate_properties.py** - Migration script from Supabase to PostgreSQL

### Frontend (Flutter/Dart)
1. **Service/api_service.dart** - Added methods:
   - `getProperties()` - Fetch properties with filtering
   - `getProperty()` - Get single property
   - `createProperty()` - Create new property
   - `incrementPropertyViews()` - Track property views

## Step-by-Step Setup

### 1. Update PostgreSQL Database

Run this SQL to create the properties table (if migrations aren't set up):
```sql
CREATE TABLE properties (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id),
  title VARCHAR NOT NULL,
  description TEXT,
  location VARCHAR NOT NULL,
  listing_type VARCHAR NOT NULL,
  price FLOAT NOT NULL,
  status VARCHAR DEFAULT 'pending',
  image_urls TEXT[] DEFAULT '{}',
  amenities TEXT[] DEFAULT '{}',
  size FLOAT,
  bedrooms INTEGER,
  bathrooms INTEGER,
  total_price FLOAT,
  houserite_charges FLOAT DEFAULT 0,
  service_charge_percentage FLOAT DEFAULT 0,
  views_count INTEGER DEFAULT 0,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_properties_user_id ON properties(user_id);
CREATE INDEX idx_properties_status ON properties(status);
CREATE INDEX idx_properties_location ON properties(location);
CREATE INDEX idx_properties_created_at ON properties(created_at);
```

### 2. Migrate Data from Supabase (Optional)

If you have existing properties in Supabase:

#### a. Install Supabase Client
```bash
cd server
pip install supabase
```

#### b. Add Supabase Credentials to .env
```
SUPABASE_URL=your_supabase_url
SUPABASE_KEY=your_supabase_key
```

#### c. Run Migration Script
```bash
# Dry run (no data saved):
python migrate_properties.py --dry-run

# Actual migration:
python migrate_properties.py
```

### 3. Test Backend

#### Start FastAPI Server
```bash
cd server
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

#### Test Properties Endpoints
```bash
# Get all approved properties
curl http://localhost:8000/api/v1/properties

# Get with filters
curl "http://localhost:8000/api/v1/properties?status=approved&listing_type=Sale&min_price=100000&max_price=1000000"

# Get single property
curl http://localhost:8000/api/v1/properties/{property_id}

# Increment views
curl -X POST http://localhost:8000/api/v1/properties/{property_id}/views
```

### 4. Update Flutter App

#### a. Uncomment Properties Streaming in homePage.dart

Replace the empty stream in `_filteredPropertiesStream`:

```dart
Stream<List<Map<String, dynamic>>> get _filteredPropertiesStream {
  try {
    // Call FastAPI instead of Supabase
    // For now, return properties from API call
    return Stream.value([]);
    
    // TODO: Implement properties fetching with ApiService
  } catch (e) {
    debugPrint('Error streaming properties: $e');
    return Stream.value([]);
  }
}
```

#### b. Update _loadUserData() in homePage.dart

```dart
Future<void> _loadUserData() async {
  try {
    // TODO: Get current user from app state instead of Supabase
    // final currentUser = context.findAncestorStateOfType<HouseriteAppState>()?.currentUser;
    
    // For now, keep minimal
    setState(() {
      _isAdmin = false;
      _userFirstName = '';
      _loadingUser = false;
    });
  } catch (e) {
    debugPrint('Error loading user data: $e');
    setState(() {
      _isAdmin = false;
      _userFirstName = '';
      _loadingUser = false;
    });
  }
}
```

## API Endpoints

### Public Endpoints (No Auth Required)
```
GET  /api/v1/properties                 # List all approved properties (with filters)
GET  /api/v1/properties/{id}            # Get single property
POST /api/v1/properties/{id}/views      # Increment property view count
```

### Protected Endpoints (Auth Required)
```
POST   /api/v1/properties               # Create new property
PUT    /api/v1/properties/{id}          # Update property (owner only)
DELETE /api/v1/properties/{id}          # Delete property (owner only)
GET    /api/v1/properties/user/my-properties  # Get current user's properties
```

### Admin Endpoints
```
PUT /api/v1/properties/{id}/approve     # Approve property
PUT /api/v1/properties/{id}/reject      # Reject property
```

## Query Parameters

```
GET /api/v1/properties?
  skip=0                           # Pagination offset
  limit=20                         # Pagination limit (max 100)
  status=approved                  # Filter by status
  listing_type=Sale                # Filter by type
  min_price=100000                 # Minimum price
  max_price=1000000                # Maximum price
  location=Lagos                   # Location search
  search=apartment                 # Search title/description
```

## Field Mapping (Supabase → PostgreSQL)

| Supabase | PostgreSQL |
|----------|-----------|
| uid | id |
| user_id | user_id |
| title | title |
| description | description |
| location | location |
| listingType | listing_type |
| price | price |
| status | status |
| image_urls | image_urls |
| amenities | amenities |
| size | size |
| bedrooms | bedrooms |
| bathrooms | bathrooms |
| total_price | total_price |
| houserite_charges | houserite_charges |
| service_charge_percentage | service_charge_percentage |
| views_count | views_count |

## Next Steps

1. ✅ **Backend Setup** - Create models, schemas, CRUD, endpoints
2. ✅ **Database** - Create PostgreSQL table
3. ✅ **Data Migration** - Migrate from Supabase (optional)
4. ⏳ **Flutter Integration** - Update homePage.dart to use FastAPI
5. ⏳ **Testing** - Test all endpoints
6. ⏳ **Property Detail Page** - Connect to property detail view

## Troubleshooting

### Migration Issues
- Verify Supabase credentials in .env
- Check PostgreSQL connection is working
- Ensure user_id references exist in users table

### API Issues
- Check server logs: `uvicorn output`
- Verify CORS middleware is enabled
- Check token format in Authorization header

### Data Issues
- Verify array fields (amenities, image_urls) format
- Check price calculations for total_price
- Ensure UUIDs are valid format

## Example Usage (Flutter)

```dart
// Fetch properties
final properties = await ApiService.getProperties(
  status: 'approved',
  listingType: 'Sale',
  location: 'Lagos',
);

// Get single property
final property = await ApiService.getProperty(
  propertyId: 'prop-id',
);

// Track views
await ApiService.incrementPropertyViews(
  propertyId: 'prop-id',
);
```

## Security Notes

- Properties endpoint requires valid JWT token for protected routes
- Views increment doesn't require auth (public tracking)
- User can only modify/delete own properties
- Admin can approve/reject all properties
