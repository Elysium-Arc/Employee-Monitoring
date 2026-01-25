# Employee Monitor API Documentation

## Overview

The Employee Monitor API (v1) provides endpoints for desktop agents to authenticate, manage work sessions, upload screenshots, track activities, and manage task time tracking.

**Base URL:** `/api/v1`

**API Version:** 1.0.0

---

## Authentication

The API uses Bearer token authentication. Tokens are obtained via the login endpoint and must be included in the `Authorization` header for all authenticated requests.

### Token Format

```
Authorization: Bearer <token>
```

### Token Security

- Tokens are stored as SHA256 digests in the database
- Each token is associated with a device name for identification
- Tokens can be revoked individually or all at once
- `last_used_at` is updated on each authenticated request

---

## Response Format

All responses follow a consistent JSON structure:

### Success Response

```json
{
  "success": true,
  "message": "Optional success message",
  "data_key": { ... }
}
```

### Error Response

```json
{
  "success": false,
  "error": "Error description",
  "errors": ["Optional array of detailed errors"]
}
```

### HTTP Status Codes

| Code | Description |
|------|-------------|
| 200 | Success |
| 201 | Created |
| 400 | Bad Request - Missing or invalid parameters |
| 401 | Unauthorized - Invalid or missing token |
| 403 | Forbidden - Valid token but insufficient permissions |
| 404 | Not Found - Resource doesn't exist |
| 409 | Conflict - Action conflicts with current state |
| 422 | Unprocessable Entity - Validation failed |
| 500 | Internal Server Error |

---

## Endpoints

### Health Check

Check API availability. No authentication required.

```
GET /api/v1/health
```

**Response:**

```json
{
  "status": "ok",
  "version": "1.0.0",
  "timestamp": "2024-01-15T10:30:00Z"
}
```

---

### Authentication

#### Login

Exchange email/password for an agent token.

```
POST /api/v1/auth/login
```

**Request Body:**

```json
{
  "email": "employee@company.com",
  "password": "password123",
  "device_name": "MacBook Pro - Office"
}
```

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| email | string | Yes | User's email address |
| password | string | Yes | User's password |
| device_name | string | No | Identifier for the device (default: "Unknown Device") |

**Success Response (200):**

```json
{
  "success": true,
  "token": "abc123def456...",
  "user": {
    "id": 1,
    "email": "employee@company.com",
    "first_name": "John",
    "last_name": "Doe",
    "full_name": "John Doe",
    "role": "employee",
    "department": "Engineering"
  }
}
```

**Error Responses:**

- 400: Missing email or password
- 401: Invalid credentials
- 403: Account deactivated

---

#### Logout

Revoke the current agent token.

```
DELETE /api/v1/auth/logout
```

**Headers:**

```
Authorization: Bearer <token>
```

**Success Response (200):**

```json
{
  "success": true,
  "message": "Logged out successfully"
}
```

---

### User Information

#### Get Current User

Retrieve information about the authenticated user.

```
GET /api/v1/me
```

**Success Response (200):**

```json
{
  "success": true,
  "user": {
    "id": 1,
    "email": "employee@company.com",
    "first_name": "John",
    "last_name": "Doe",
    "full_name": "John Doe",
    "role": "employee",
    "department": "Engineering",
    "active": true,
    "working": true,
    "current_session": {
      "id": 42,
      "status": "active",
      "started_at": "2024-01-15T09:00:00Z",
      "duration_seconds": 5400
    },
    "active_tasks_count": 3,
    "today_worked_hours": 4.5
  }
}
```

---

### Work Sessions

#### Get Current Session

Retrieve the current work session status.

```
GET /api/v1/session/current
```

**Success Response (200) - Active Session:**

```json
{
  "success": true,
  "session": {
    "id": 42,
    "status": "active",
    "started_at": "2024-01-15T09:00:00Z",
    "ended_at": null,
    "duration_seconds": 5400,
    "formatted_duration": "1h 30m",
    "total_active_seconds": 5000,
    "total_idle_seconds": 400,
    "screenshot_count": 18
  }
}
```

**Success Response (200) - No Session:**

```json
{
  "success": true,
  "session": null,
  "message": "No active session"
}
```

---

#### Start Session

Start a new work session.

```
POST /api/v1/session/start
```

**Success Response (200):**

```json
{
  "success": true,
  "message": "Work session started",
  "session": {
    "id": 43,
    "status": "active",
    "started_at": "2024-01-15T09:00:00Z",
    "ended_at": null,
    "duration_seconds": 0,
    "formatted_duration": "0m",
    "total_active_seconds": 0,
    "total_idle_seconds": 0,
    "screenshot_count": 0
  }
}
```

**Error Response (409):**

```json
{
  "success": false,
  "error": "You already have an active work session"
}
```

---

#### End Session

End the current work session.

```
POST /api/v1/session/end
```

**Request Body (Optional):**

```json
{
  "notes": "Completed feature implementation"
}
```

**Success Response (200):**

```json
{
  "success": true,
  "message": "Work session ended",
  "session": {
    "id": 42,
    "status": "completed",
    "started_at": "2024-01-15T09:00:00Z",
    "ended_at": "2024-01-15T17:30:00Z",
    "duration_seconds": 30600,
    "formatted_duration": "8h 30m",
    "total_active_seconds": 28000,
    "total_idle_seconds": 2600,
    "screenshot_count": 102
  }
}
```

**Error Response (404):**

```json
{
  "success": false,
  "error": "No active work session to end"
}
```

---

#### Pause Session

Pause the current active work session.

```
POST /api/v1/session/pause
```

**Success Response (200):**

```json
{
  "success": true,
  "message": "Work session paused",
  "session": {
    "id": 42,
    "status": "paused",
    ...
  }
}
```

**Error Response (404):**

```json
{
  "success": false,
  "error": "No active work session to pause"
}
```

---

#### Resume Session

Resume a paused work session.

```
POST /api/v1/session/resume
```

**Success Response (200):**

```json
{
  "success": true,
  "message": "Work session resumed",
  "session": {
    "id": 42,
    "status": "active",
    ...
  }
}
```

**Error Response (404):**

```json
{
  "success": false,
  "error": "No paused work session to resume"
}
```

---

### Screenshots

#### Upload Single Screenshot

Upload a screenshot from the desktop agent.

```
POST /api/v1/screenshots
```

**Request Body (multipart/form-data):**

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| image | file | Yes | PNG/JPEG image file |
| captured_at | string | No | ISO8601 timestamp (default: current time) |
| mouse_clicks | integer | No | Mouse clicks since last screenshot |
| keystrokes | integer | No | Keystrokes since last screenshot |
| window_title | string | No | Active window title |
| app_name | string | No | Active application name |

**Success Response (200):**

```json
{
  "success": true,
  "message": "Screenshot uploaded successfully",
  "screenshot": {
    "id": 1234,
    "captured_at": "2024-01-15T10:30:00Z",
    "activity_level": "active",
    "mouse_clicks": 45,
    "keystrokes": 230,
    "current_app_name": "Visual Studio Code",
    "current_window_title": "main.rb - employee_monitor"
  }
}
```

**Activity Level Determination:**

| Total Activity (clicks + keystrokes) | Level |
|-------------------------------------|-------|
| >= 50 | active |
| >= 10 | idle |
| < 10 | away |

**Error Responses:**

- 400: Image is required
- 422: Must have an active work session

---

#### Batch Upload Screenshots

Upload multiple screenshots at once (for offline sync).

```
POST /api/v1/screenshots/batch
```

**Request Body (JSON):**

```json
{
  "screenshots": [
    {
      "image": "<base64_encoded_image_or_file>",
      "captured_at": "2024-01-15T10:25:00Z",
      "mouse_clicks": 32,
      "keystrokes": 180,
      "window_title": "Terminal",
      "app_name": "iTerm2"
    },
    {
      "image": "<base64_encoded_image_or_file>",
      "captured_at": "2024-01-15T10:30:00Z",
      "mouse_clicks": 45,
      "keystrokes": 230,
      "window_title": "main.rb",
      "app_name": "Visual Studio Code"
    }
  ]
}
```

**Success Response (200):**

```json
{
  "success": true,
  "uploaded_count": 2,
  "failed_count": 0,
  "results": {
    "uploaded": [
      { "index": 0, "id": 1234 },
      { "index": 1, "id": 1235 }
    ],
    "failed": []
  }
}
```

**Partial Success Response (200):**

```json
{
  "success": true,
  "uploaded_count": 1,
  "failed_count": 1,
  "results": {
    "uploaded": [
      { "index": 0, "id": 1234 }
    ],
    "failed": [
      { "index": 1, "errors": ["Image can't be blank"] }
    ]
  }
}
```

---

### Activities

#### Log Activity

Record an activity event.

```
POST /api/v1/activities
```

**Request Body:**

```json
{
  "activity_type": "app_switch",
  "metadata": {
    "from_app": "Slack",
    "to_app": "Visual Studio Code"
  }
}
```

**Valid Activity Types:**

| Type | Description |
|------|-------------|
| session_start | Work session started |
| session_end | Work session ended |
| break_start | Break started |
| break_end | Break ended |
| app_switch | User switched applications |
| idle_start | User became idle |
| idle_end | User resumed activity |
| task_start | Started tracking a task |
| task_stop | Stopped tracking a task |
| heartbeat | Periodic heartbeat signal |

**Success Response (200):**

```json
{
  "success": true,
  "message": "Activity logged successfully",
  "activity": {
    "id": 5678,
    "activity_type": "app_switch",
    "created_at": "2024-01-15T10:30:00Z",
    "metadata": {
      "from_app": "Slack",
      "to_app": "Visual Studio Code"
    }
  }
}
```

---

#### Heartbeat

Send periodic heartbeat to indicate agent is running.

```
POST /api/v1/activities/heartbeat
```

**Request Body:**

```json
{
  "mouse_clicks": 15,
  "keystrokes": 87,
  "active_window": "main.rb - Visual Studio Code",
  "active_app": "Visual Studio Code",
  "idle_seconds": 0
}
```

| Field | Type | Description |
|-------|------|-------------|
| mouse_clicks | integer | Clicks since last heartbeat |
| keystrokes | integer | Keystrokes since last heartbeat |
| active_window | string | Current window title |
| active_app | string | Current application name |
| idle_seconds | integer | Seconds idle since last activity |

**Success Response (200):**

```json
{
  "success": true,
  "message": "Heartbeat received",
  "session_status": "active",
  "session_duration": 5400
}
```

**Note:** If `idle_seconds` exceeds 180 (3 minutes), it's automatically added to the session's `total_idle_seconds`.

---

### Tasks

#### List Active Tasks

Get all active tasks assigned to the current user.

```
GET /api/v1/tasks
```

**Success Response (200):**

```json
{
  "success": true,
  "tasks": [
    {
      "id": 1,
      "title": "Implement user authentication",
      "description": "Add login/logout functionality",
      "status": "in_progress",
      "priority": "high",
      "due_date": "2024-01-20",
      "estimated_hours": 8.0,
      "total_time_spent_seconds": 14400,
      "total_time_spent_hours": 4.0,
      "currently_tracking": true,
      "project": {
        "id": 5,
        "name": "Employee Monitor"
      }
    },
    {
      "id": 2,
      "title": "Write API documentation",
      "description": "Document all API endpoints",
      "status": "pending",
      "priority": "medium",
      "due_date": "2024-01-25",
      "estimated_hours": 4.0,
      "total_time_spent_seconds": 0,
      "total_time_spent_hours": 0.0,
      "currently_tracking": false,
      "project": {
        "id": 5,
        "name": "Employee Monitor"
      }
    }
  ],
  "currently_tracking": 1
}
```

---

#### Start Task Tracking

Start tracking time on a specific task.

```
POST /api/v1/tasks/:id/start
```

**Success Response (200):**

```json
{
  "success": true,
  "message": "Started tracking task",
  "task": {
    "id": 1,
    "title": "Implement user authentication",
    "currently_tracking": true,
    ...
  }
}
```

**Error Responses:**

- 409: Already tracking another task
- 403: Task not assigned to you
- 422: Must have an active work session

---

#### Stop Task Tracking

Stop tracking time on a specific task.

```
POST /api/v1/tasks/:id/stop
```

**Success Response (200):**

```json
{
  "success": true,
  "message": "Stopped tracking task",
  "task": {
    "id": 1,
    "title": "Implement user authentication",
    "currently_tracking": false,
    ...
  },
  "time_entry": {
    "duration_seconds": 3600,
    "formatted_duration": "1h 0m"
  }
}
```

**Error Responses:**

- 404: Task is not being tracked
- 403: Cannot stop tracking another user's task

---

## Rate Limiting

The API implements rate limiting to prevent abuse:

| Endpoint | Limit |
|----------|-------|
| POST /auth/login | 5 requests per minute per IP |
| POST /screenshots | 20 requests per minute per user |
| POST /activities/heartbeat | 2 requests per minute per user |
| All other endpoints | 60 requests per minute per user |

**Rate Limit Headers:**

```
X-RateLimit-Limit: 60
X-RateLimit-Remaining: 58
X-RateLimit-Reset: 1705312800
```

**Rate Limit Exceeded Response (429):**

```json
{
  "success": false,
  "error": "Rate limit exceeded. Try again in 45 seconds."
}
```

---

## Error Handling

### Common Error Scenarios

**Invalid Token:**

```json
{
  "success": false,
  "error": "Invalid or missing authentication token"
}
```

**Resource Not Found:**

```json
{
  "success": false,
  "error": "Couldn't find Task with 'id'=999"
}
```

**Validation Error:**

```json
{
  "success": false,
  "error": "Validation failed: Email has already been taken",
  "errors": ["Email has already been taken"]
}
```

---

## Webhooks (Future)

The following webhooks may be implemented in future versions:

- `session.started` - When a work session begins
- `session.ended` - When a work session ends
- `screenshot.uploaded` - When a new screenshot is received
- `task.completed` - When a task is marked complete

---

## SDK Examples

### cURL

```bash
# Login
curl -X POST https://api.example.com/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"user@example.com","password":"secret","device_name":"My Laptop"}'

# Start session
curl -X POST https://api.example.com/api/v1/session/start \
  -H "Authorization: Bearer abc123..."

# Upload screenshot
curl -X POST https://api.example.com/api/v1/screenshots \
  -H "Authorization: Bearer abc123..." \
  -F "image=@screenshot.png" \
  -F "captured_at=2024-01-15T10:30:00Z" \
  -F "mouse_clicks=45" \
  -F "keystrokes=230"

# Send heartbeat
curl -X POST https://api.example.com/api/v1/activities/heartbeat \
  -H "Authorization: Bearer abc123..." \
  -H "Content-Type: application/json" \
  -d '{"mouse_clicks":15,"keystrokes":87,"idle_seconds":0}'
```

### JavaScript (Fetch)

```javascript
// Login
const response = await fetch('/api/v1/auth/login', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({
    email: 'user@example.com',
    password: 'secret',
    device_name: 'Desktop Agent'
  })
});
const { token } = await response.json();

// Make authenticated request
const sessionResponse = await fetch('/api/v1/session/current', {
  headers: { 'Authorization': `Bearer ${token}` }
});
```

---

## Changelog

### v1.0.0 (Initial Release)

- Authentication endpoints (login/logout)
- Work session management (start/end/pause/resume)
- Screenshot upload (single and batch)
- Activity logging and heartbeat
- Task tracking (list/start/stop)
