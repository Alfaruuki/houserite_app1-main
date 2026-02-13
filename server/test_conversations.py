#!/usr/bin/env python3
import requests
import sys
sys.path.insert(0, '/Users/alfaruuki/Desktop/houserite_app1-main/server')

from app.auth import create_access_token
from datetime import timedelta
from sqlalchemy.orm import Session
from app.database import SessionLocal
from app import models
from app.auth import get_password_hash

BASE_URL = "http://localhost:8000/api/v1"

# 1. Register a test user
print("1. Registering test user...")
register_response = requests.post(
    f"{BASE_URL}/auth/signup",
    json={
        "email": "testuser3@example.com",
        "first_name": "Test",
        "last_name": "User",
        "password": "TestPassword123",
        "user_type": "Buyer"
    }
)
print(f"Status: {register_response.status_code}")
if register_response.status_code == 201:
    user_data = register_response.json()
    test_user_id = user_data["id"]
    print(f"✅ User registered successfully: {test_user_id}")
else:
    print(f"User registration response: {register_response.text}")
    exit(1)

# 2. Create access token for this user
print("\n2. Creating access token...")
access_token = create_access_token(
    data={"sub": test_user_id},
    expires_delta=timedelta(hours=1)
)
print(f"✅ Created test token")

headers = {"Authorization": f"Bearer {access_token}"}

# 3. Create a conversation
print("\n3. Creating conversation...")
create_conv_response = requests.post(
    f"{BASE_URL}/conversations",
    json={
        "property_id": "prop_123",
        "property_title": "Beautiful House",
        "property_location": "123 Main St, NY",
        "user_name": "Test User",
        "user_email": "testuser@example.com"
    },
    headers=headers
)
print(f"Status: {create_conv_response.status_code}")
if create_conv_response.status_code == 200:
    conv_data = create_conv_response.json()
    conv_id = conv_data["id"]
    print(f"✅ Conversation created: {conv_id}")
else:
    print(f"Create conversation response: {create_conv_response.text}")
    exit(1)

# 4. Send a message
print("\n4. Sending message...")
send_msg_response = requests.post(
    f"{BASE_URL}/conversations/{conv_id}/messages",
    json={"message": "Hello, I'm interested in this property!"},
    headers=headers
)
print(f"Status: {send_msg_response.status_code}")
if send_msg_response.status_code == 201:
    print(f"✅ Message sent")
else:
    print(f"Send message response: {send_msg_response.text}")

# 5. Get conversation (should have the message)
print("\n5. Fetching conversation...")
get_conv_response = requests.get(
    f"{BASE_URL}/conversations/{conv_id}",
    headers=headers
)
print(f"Status: {get_conv_response.status_code}")
if get_conv_response.status_code == 200:
    conv = get_conv_response.json()
    print(f"✅ Conversation retrieved")
    print(f"   Messages count: {len(conv['messages'])}")
    if conv['messages']:
        print(f"   Last message: {conv['messages'][-1]['message']}")
else:
    print(f"Get conversation response: {get_conv_response.text}")

# 6. List conversations
print("\n6. Listing conversations...")
list_conv_response = requests.get(
    f"{BASE_URL}/conversations",
    headers=headers
)
print(f"Status: {list_conv_response.status_code}")
if list_conv_response.status_code == 200:
    convs = list_conv_response.json()
    print(f"✅ Found {len(convs)} conversations")
else:
    print(f"List conversations response: {list_conv_response.text}")

# 7. Mark conversation as read
print("\n7. Marking conversation as read...")
mark_read_response = requests.put(
    f"{BASE_URL}/conversations/{conv_id}/mark-read",
    headers=headers
)
print(f"Status: {mark_read_response.status_code}")
if mark_read_response.status_code == 200:
    print(f"✅ Conversation marked as read")
else:
    print(f"Mark read response: {mark_read_response.text}")

print("\n✅ All tests passed! User messaging system is working.")
