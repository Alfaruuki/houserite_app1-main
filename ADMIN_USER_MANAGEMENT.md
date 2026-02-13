# Admin User Management Features

## Overview
Implemented user deletion and admin role management functionality in the AdminUsersPage with corresponding backend API endpoints.

## Frontend Implementation

### AdminUsersPage.dart (`client/lib/AdminUsersPage.dart`)

#### New Imports
```dart
import 'package:http/http.dart' as http;
import 'dart:convert';
```

#### API Configuration
```dart
static const String apiUrl = 'http://localhost:8000/api/v1';
```

#### Toggle Admin Status Function
**Endpoint:** `PUT /api/v1/admin/users/{user_id}/toggle-admin`

**Functionality:**
- Toggles user's admin status (true → false or false → true)
- Updates local UI state immediately
- Shows success/error feedback via SnackBar
- Automatically filters users list after update

**Request Body:**
```json
{
  "is_admin": true/false
}
```

**Response:** HTTP 200 with updated user object

**Implementation:**
```dart
Future<void> _toggleAdminStatus(Map<String, dynamic> user) async {
  // Makes HTTP PUT request to backend
  // Receives token from _secureStorage
  // Updates local user list on success
  // Shows appropriate snackbar message
}
```

#### Delete User Function
**Endpoint:** `DELETE /api/v1/admin/users/{user_id}`

**Functionality:**
- Deletes user from system
- Removes user from local list immediately
- Shows confirmation dialog before deletion
- Shows success/error feedback via SnackBar

**Response:** HTTP 200 with success message

**Implementation:**
```dart
Future<void> _deleteUser(Map<String, dynamic> user) async {
  // Makes HTTP DELETE request to backend
  // Receives token from _secureStorage
  // Removes user from local list on success
  // Shows confirmation message with user name
}
```

#### User Actions
The existing PopupMenuButton provides three options:
1. **View Details** - Shows user information dialog
2. **Make Admin / Remove Admin** - Toggles admin status (dynamic text)
3. **Delete User** - Opens confirmation dialog before deletion

## Backend Implementation

### users.py (`server/app/api/v1/endpoints/users.py`)

#### Toggle Admin Status Endpoint
```python
@router.put("/admin/users/{user_id}/toggle-admin", response_model=schemas.UserResponse)
async def toggle_admin_status(
    user_id: str,
    body: dict,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
```

**Features:**
- Admin-only access check
- Validates user exists
- Prevents self-removal of admin status
- Updates database and returns updated user

**Security:**
- Requires authentication token
- Checks `current_user.is_admin` 
- Validates target user exists before modifying

#### Delete User Endpoint
```python
@router.delete("/admin/users/{user_id}", status_code=status.HTTP_200_OK)
async def delete_user(
    user_id: str,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
```

**Features:**
- Admin-only access check
- Validates user exists
- Prevents self-deletion
- Returns success message with user name

**Security:**
- Requires authentication token
- Checks `current_user.is_admin`
- Validates target user exists before deletion
- Blocks self-deletion to prevent accidental admin lockout

## API Specifications

### Headers Required
```
Authorization: Bearer {token}
Content-Type: application/json
```

### Error Responses

#### 403 Forbidden
- User is not an admin
- Attempting self-removal of admin status
- Attempting to delete self

#### 404 Not Found
- Target user does not exist

#### 400 Bad Request
- Attempting to remove own admin status
- Attempting to delete own account

## User Flow

### Toggle Admin Status
1. Admin clicks PopupMenu on user card
2. Selects "Make Admin" or "Remove Admin" (dynamic based on current state)
3. Frontend makes PUT request with `is_admin` status
4. Backend validates and updates user
5. Frontend updates local list immediately
6. SnackBar shows: "[Name] is now an admin" or "[Name] is no longer an admin"

### Delete User
1. Admin clicks PopupMenu on user card
2. Selects "Delete User"
3. Confirmation dialog appears with user name
4. Admin confirms deletion
5. Frontend makes DELETE request
6. Backend validates and removes user
7. Frontend removes from local list immediately
8. SnackBar shows: "[First Name] [Last Name] has been deleted"

## Error Handling

**Frontend:**
- Try-catch blocks around HTTP requests
- SnackBar error messages: "Failed to delete user: {statusCode}" or "Error deleting user: {exception}"
- Token validation before making requests

**Backend:**
- HTTPException with appropriate status codes
- Detailed error messages in response
- Database transaction rollback on error (SQLAlchemy default)

## UI/UX Features

### Visual Feedback
- **During request:** No visual change (request completes quickly)
- **On success:** SnackBar with green/default styling + automatic list update
- **On error:** SnackBar with error message + red styling (implicit from error context)

### List Updates
- User immediately removed from visible list after deletion
- User admin status badge updates immediately after toggle
- Search filters applied automatically after changes
- No manual refresh required

### Admin Badge
- Red "ADMIN" badge displayed on admin user cards
- Badge removed when user is demoted
- Badge added when user is promoted

## Testing Checklist

- [ ] Verify toggle admin status works (changes badge on card)
- [ ] Verify delete user works (removes from list)
- [ ] Verify admin cannot delete themselves
- [ ] Verify admin cannot remove own admin status
- [ ] Verify error handling for network failures
- [ ] Verify search filters work after user deletion
- [ ] Verify success messages display correctly
- [ ] Verify unauthorized users cannot access endpoints (403 response)

## Future Enhancements

- Add loading indicator during request
- Add undo functionality for deletion (soft delete)
- Add email notifications to deleted/demoted users
- Add audit logging for admin actions
- Add bulk user operations (delete/promote multiple users)
