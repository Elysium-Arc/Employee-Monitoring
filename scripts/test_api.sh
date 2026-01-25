#!/bin/bash

# API Test Script for Employee Monitor
# Usage: ./scripts/test_api.sh [base_url]

BASE_URL="${1:-http://localhost:3000}"
API_URL="$BASE_URL/api/v1"

echo "==================================="
echo "Employee Monitor API Test Script"
echo "Base URL: $API_URL"
echo "==================================="
echo ""

# Test 1: Health Check
echo "1. Testing Health Check (no auth required)"
curl -s "$API_URL/health" | jq .
echo ""

# Test 2: Login (get token)
echo "2. Testing Login"
LOGIN_RESPONSE=$(curl -s -X POST "$API_URL/auth/login" \
  -H "Content-Type: application/json" \
  -d '{"email": "admin@example.com", "password": "password123", "device_name": "Test Script"}')

echo "$LOGIN_RESPONSE" | jq .

TOKEN=$(echo "$LOGIN_RESPONSE" | jq -r '.token // empty')

if [ -z "$TOKEN" ]; then
  echo "Login failed! Cannot continue tests."
  exit 1
fi

echo "Token obtained successfully"
echo ""

# Test 3: Get current user info
echo "3. Testing Get User Info (GET /me)"
curl -s "$API_URL/me" \
  -H "Authorization: Bearer $TOKEN" | jq .
echo ""

# Test 4: Get current session
echo "4. Testing Get Current Session"
curl -s "$API_URL/session/current" \
  -H "Authorization: Bearer $TOKEN" | jq .
echo ""

# Test 5: Start session
echo "5. Testing Start Session"
curl -s -X POST "$API_URL/session/start" \
  -H "Authorization: Bearer $TOKEN" | jq .
echo ""

# Test 6: Get tasks
echo "6. Testing Get Tasks"
curl -s "$API_URL/tasks" \
  -H "Authorization: Bearer $TOKEN" | jq .
echo ""

# Test 7: Log activity (heartbeat)
echo "7. Testing Heartbeat"
curl -s -X POST "$API_URL/activities/heartbeat" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"mouse_clicks": 50, "keystrokes": 100, "active_window": "Terminal", "active_app": "Terminal", "idle_seconds": 0}' | jq .
echo ""

# Test 8: Pause session
echo "8. Testing Pause Session"
curl -s -X POST "$API_URL/session/pause" \
  -H "Authorization: Bearer $TOKEN" | jq .
echo ""

# Test 9: Resume session
echo "9. Testing Resume Session"
curl -s -X POST "$API_URL/session/resume" \
  -H "Authorization: Bearer $TOKEN" | jq .
echo ""

# Test 10: End session
echo "10. Testing End Session"
curl -s -X POST "$API_URL/session/end" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"notes": "Test session completed"}' | jq .
echo ""

# Test 11: Logout
echo "11. Testing Logout"
curl -s -X DELETE "$API_URL/auth/logout" \
  -H "Authorization: Bearer $TOKEN" | jq .
echo ""

echo "==================================="
echo "All tests completed!"
echo "==================================="
