# Admin User Management - Testing Guide

## Quick Start

### Prerequisites
- Admin account with `is_admin = true`
- Backend server running on `localhost:8000`
- Fresh authentication token in `flutter_secure_storage`

## Testing Delete User

### Steps
1. Open AdminUsersPage from admin dashboard
2. Find a test user (non-admin preferred)
3. Click PopupMenu (three dots) on user card
4. Select "Delete User"
5. Confirmation dialog appears
6. Click "Delete" button
7. Verify:
   - ✅ User removed from list immediately
   - ✅ SnackBar shows: "[First] [Last] has been deleted"
   - ✅ List automatically refilters if search is active

### Error Cases
- **Delete yourself:** Should show error "You cannot delete your own account"
- **Network error:** Shows "Error deleting user: {exception}"
- **Unauthorized (403):** Shows "Failed to delete user: 403"

## Testing Toggle Admin Status

### Steps
1. Open AdminUsersPage from admin dashboard
2. Find a test user
3. Click PopupMenu (three dots) on user card
4. Select "Make Admin" (if user is not admin) or "Remove Admin" (if user is admin)
5. Verify:
   - ✅ Label changes based on current status
   - ✅ SnackBar shows: "[Name] is now an admin" or "[Name] is no longer an admin"
   - ✅ Admin badge (red "ADMIN" label) appears/disappears on card
   - ✅ User list refilters automatically

### Error Cases
- **Remove own admin:** Should show error "You cannot remove your own admin status"
- **Make non-existent user admin:** Shows "Failed to update admin status: 404"
- **Unauthorized (403):** Shows "Failed to update admin status: 403"

## Backend Testing (with curl/Postman)

### Toggle Admin Status
```bash
curl -X PUT http://localhost:8000/api/v1/admin/users/{user_id}/toggle-admin \
  -H "Authorization: Bearer {token}" \
  -H "Content-Type: application/json" \
  -d '{"is_admin": true}'
```

**Expected Response (200):**
```json
{
  "id": "user_id",
  "first_name": "John",
  "last_name": "Doe",
  "email": "john@example.com",
  "is_admin": true,
  ...
}
```

### Delete User
```bash
curl -X DELETE http://localhost:8000/api/v1/admin/users/{user_id} \
  -H "Authorization: Bearer {token}" \
  -H "Content-Type: application/json"
```

**Expected Response (200):**
```json
{
  "message": "User John Doe has been deleted"
}
```

## Common Issues

### Issue: "Failed to delete user: 500"
**Cause:** Server error, check backend logs
**Solution:** 
1. Check if user exists in database
2. Check for foreign key constraints (if user has related data)
3. Review server error logs

### Issue: Status code 401
**Cause:** Invalid or expired token
**Solution:** 
1. Log out and log back in
2. Check token stored in flutter_secure_storage
3. Verify backend auth configuration

### Issue: User not removed from list
**Cause:** Frontend state not updated
**Solution:**
1. Check browser console for JavaScript errors
2. Verify HTTP 200 response
3. Verify response parsing is correct

### Issue: Admin badge not updating
**Cause:** UI not refreshing after toggle
**Solution:**
1. Check that `setState()` was called
2. Verify `_filterUsers()` is being called
3. Force hot reload in Flutter

## Code Locations

### Frontend
- **File:** `/client/lib/AdminUsersPage.dart`
- **Functions:**
  - `_toggleAdminStatus()` - Line 222
  - `_deleteUser()` - Line 298
  - `_confirmDeleteUser()` - Line 270

### Backend
- **File:** `/server/app/api/v1/endpoints/users.py`
- **Endpoints:**
  - `PUT /admin/users/{user_id}/toggle-admin` - Line 62
  - `DELETE /admin/users/{user_id}` - Line 109

## API Response Schema

### Toggle Admin Success
```dart
{
  "id": String,
  "first_name": String,
  "last_name": String,
  "email": String,
  "phone_number": String?,
  "is_admin": bool,
  "is_active": bool,
  "profile_picture_url": String?,
  "created_at": String (ISO 8601),
  ...
}
```

### Delete User Success
```json
{
  "message": "User {first_name} {last_name} has been deleted"
}
```

## Database Impact

### On Delete User
- User record removed from `users` table
- All related conversations/messages preserved (if they have FK constraints with ON DELETE CASCADE, they'll be deleted)
- Related entries in `properties_enquiries`, `listings`, etc. may be affected

### On Toggle Admin
- `is_admin` field updated in `users` table
- User can immediately access admin features after promotion
- Admin features restricted after demotion

## Security Checklist

- [x] Token validation (Bearer token required)
- [x] Admin-only access (is_admin check)
- [x] Self-deletion prevention
- [x] Self-demotion prevention
- [x] User existence validation
- [x] Proper HTTP status codes
- [x] Error message details (no sensitive info exposure)

## Next Steps for Production

1. **Add loading indicator** during requests
2. **Add undo/restore** functionality (soft delete)
3. **Add audit logging** for all admin actions
4. **Add email notifications** for deleted/demoted users
5. **Add bulk operations** (delete/promote multiple users at once)
6. **Add rate limiting** on delete endpoint
7. **Add two-factor confirmation** for critical operations
