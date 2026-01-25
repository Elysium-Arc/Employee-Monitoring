# Desktop Agent Specification

## Overview

The Employee Monitor Desktop Agent is an Electron-based application that runs in the system tray, capturing screenshots, tracking activity, and communicating with the Employee Monitor server.

**Target Platforms:** Windows 10+, macOS 11+, Linux (Ubuntu 20.04+)

---

## Table of Contents

1. [Architecture](#architecture)
2. [Features](#features)
3. [User Interface](#user-interface)
4. [Communication Protocol](#communication-protocol)
5. [Security](#security)
6. [Configuration](#configuration)
7. [Offline Support](#offline-support)
8. [Installation & Distribution](#installation--distribution)
9. [Development Setup](#development-setup)

---

## Architecture

### Technology Stack

- **Framework:** Electron 28+
- **Language:** TypeScript
- **UI Framework:** React (for settings window) or native HTML
- **State Management:** Electron Store
- **Build Tool:** electron-builder
- **Auto-Update:** electron-updater

### Process Structure

```
┌─────────────────────────────────────────────────────────────┐
│                      Main Process                            │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────┐  │
│  │   Tray      │  │  Screenshot │  │  Activity Monitor   │  │
│  │   Manager   │  │  Capture    │  │  (keyboard/mouse)   │  │
│  └─────────────┘  └─────────────┘  └─────────────────────┘  │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────┐  │
│  │   API       │  │  Offline    │  │  Auto-Start         │  │
│  │   Client    │  │  Queue      │  │  Manager            │  │
│  └─────────────┘  └─────────────┘  └─────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                    Renderer Process                          │
│  ┌─────────────────┐  ┌─────────────────────────────────┐   │
│  │  Login Window   │  │  Settings Window                │   │
│  └─────────────────┘  └─────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘
```

### File Structure

```
desktop-agent/
├── src/
│   ├── main/
│   │   ├── index.ts              # Main process entry
│   │   ├── tray.ts               # System tray management
│   │   ├── screenshot.ts         # Screenshot capture
│   │   ├── activity-monitor.ts   # Keyboard/mouse tracking
│   │   ├── api-client.ts         # Server communication
│   │   ├── offline-queue.ts      # Offline data storage
│   │   ├── auth.ts               # Token management
│   │   └── auto-start.ts         # Auto-launch configuration
│   ├── renderer/
│   │   ├── login/                # Login window
│   │   └── settings/             # Settings window
│   └── shared/
│       ├── types.ts              # TypeScript interfaces
│       └── constants.ts          # Configuration constants
├── assets/
│   ├── icons/                    # Tray icons (idle, working, paused)
│   └── sounds/                   # Notification sounds (optional)
├── package.json
├── electron-builder.yml
└── tsconfig.json
```

---

## Features

### Core Features

| Feature | Description | Priority |
|---------|-------------|----------|
| System Tray | Minimal UI, runs in background | P0 |
| Authentication | Login with email/password | P0 |
| Session Management | Start/pause/resume/end shifts | P0 |
| Screenshot Capture | Periodic screenshots at intervals | P0 |
| Activity Detection | Track mouse clicks and keystrokes | P0 |
| Window Detection | Track active application/window | P0 |
| Offline Queue | Store data when offline, sync later | P0 |
| Auto-Start | Launch on system boot | P1 |
| Idle Detection | Detect when user is away | P1 |
| Task Selection | Select active task from dropdown | P1 |
| App Blocklist | Don't capture certain apps | P2 |
| Screenshot Blur | Optional privacy blur | P2 |
| Capture Notification | Show when screenshot taken | P2 |

### Feature Details

#### Screenshot Capture

- Capture all displays (multi-monitor support)
- Configurable interval (default: 5 minutes)
- Skip capture if screen is locked
- Optional: Blur sensitive areas
- Format: PNG with quality optimization
- Max resolution: Scale down to 1920px width

#### Activity Monitoring

- Track mouse clicks (left, right, middle)
- Track keystrokes (count only, not content)
- Track mouse movement distance (optional)
- Reset counters after each screenshot/heartbeat

#### Idle Detection

- Monitor time since last keyboard/mouse input
- Configurable idle threshold (default: 5 minutes)
- Auto-pause session after extended idle (optional)
- Resume tracking when activity detected

---

## User Interface

### System Tray

#### Tray Icon States

| State | Icon | Description |
|-------|------|-------------|
| Not logged in | Gray circle | User needs to authenticate |
| Logged in, no session | Blue circle | Ready to start shift |
| Active session | Green circle | Currently working |
| Paused session | Yellow circle | Session paused |
| Syncing | Blue with spinner | Uploading offline data |
| Error | Red circle | Connection or auth error |

#### Tray Menu Structure

```
┌──────────────────────────────────────┐
│  John Doe                            │
│  Engineering                         │
├──────────────────────────────────────┤
│  ● Working (2h 34m)                  │  ← Status indicator
├──────────────────────────────────────┤
│  ▶ Start Shift          (Disabled)  │
│  ⏸ Pause                            │
│  ⏹ End Shift                        │
├──────────────────────────────────────┤
│  Current Task: None      ►          │  ← Submenu with tasks
│    ├─ Implement API docs            │
│    ├─ Fix login bug                 │
│    ├─ Write unit tests              │
│    └─ No task (general time)        │
├──────────────────────────────────────┤
│  ⚙ Settings...                      │
│  ℹ About                            │
├──────────────────────────────────────┤
│  ✕ Quit                             │
└──────────────────────────────────────┘
```

### Login Window

Simple, focused login dialog:

```
┌─────────────────────────────────────────┐
│         Employee Monitor                │
│                                         │
│  ┌───────────────────────────────────┐  │
│  │ Email                             │  │
│  └───────────────────────────────────┘  │
│                                         │
│  ┌───────────────────────────────────┐  │
│  │ Password                          │  │
│  └───────────────────────────────────┘  │
│                                         │
│  ☑ Remember me                          │
│  ☑ Start on login                       │
│                                         │
│        [ Cancel ]  [ Sign In ]          │
│                                         │
│  Server: https://monitor.company.com    │
└─────────────────────────────────────────┘
```

**Dimensions:** 400x350px, non-resizable, centered

### Settings Window

Tabbed interface for configuration:

```
┌─────────────────────────────────────────────────────────────┐
│  Settings                                          [×]      │
├─────────────────────────────────────────────────────────────┤
│  [ General ] [ Screenshots ] [ Privacy ] [ About ]          │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  GENERAL                                                    │
│  ────────────────────────────────────────────               │
│                                                             │
│  ☑ Launch at startup                                        │
│  ☑ Show in menu bar (macOS)                                 │
│  ☑ Play sound on screenshot                                 │
│                                                             │
│  Server URL:                                                │
│  ┌─────────────────────────────────────────────────────┐    │
│  │ https://monitor.company.com                         │    │
│  └─────────────────────────────────────────────────────┘    │
│                                                             │
│  Idle timeout:  [ 5 ▼] minutes                              │
│                                                             │
│                                                             │
│                               [ Cancel ]  [ Save ]          │
└─────────────────────────────────────────────────────────────┘
```

**Tabs:**

1. **General:** Startup, sounds, server URL, idle timeout
2. **Screenshots:** Interval, quality, multi-monitor options
3. **Privacy:** App blocklist, blur option, capture notification
4. **About:** Version, update check, logout, clear data

**Dimensions:** 600x500px, resizable

---

## Communication Protocol

### API Client Configuration

```typescript
interface APIConfig {
  baseURL: string;           // Server URL
  timeout: number;           // Request timeout (30s default)
  retryAttempts: number;     // Retry on failure (3 default)
  retryDelay: number;        // Delay between retries (1000ms)
}
```

### Request Flow

```
┌─────────┐       ┌─────────────┐       ┌────────────┐
│  Agent  │──────▶│ API Client  │──────▶│   Server   │
└─────────┘       └─────────────┘       └────────────┘
     │                   │                     │
     │    1. Prepare     │                     │
     │    request        │                     │
     │                   │    2. Send          │
     │                   │────────────────────▶│
     │                   │                     │
     │                   │    3. Response      │
     │                   │◀────────────────────│
     │                   │                     │
     │    4. Process     │                     │
     │◀──────────────────│                     │
     │                   │                     │
     │    5. Update UI   │                     │
     │                   │                     │
```

### Heartbeat Protocol

Send heartbeat every 60 seconds while session is active:

```typescript
interface HeartbeatPayload {
  mouse_clicks: number;
  keystrokes: number;
  active_window: string;
  active_app: string;
  idle_seconds: number;
}
```

**Heartbeat Response Actions:**

| Response | Action |
|----------|--------|
| 200 OK | Continue normally |
| 401 Unauthorized | Show re-login prompt |
| 404 No Session | Prompt to start session |
| 5xx Error | Queue for retry |

### Screenshot Upload Protocol

```typescript
interface ScreenshotPayload {
  image: File;               // PNG file
  captured_at: string;       // ISO8601 timestamp
  mouse_clicks: number;
  keystrokes: number;
  window_title: string;
  app_name: string;
}
```

**Upload Strategy:**

1. Capture screenshot to temp file
2. Attempt immediate upload
3. On failure, add to offline queue
4. Retry queue items exponentially (1s, 2s, 4s, 8s, max 60s)

---

## Security

### Token Storage

**Platform-Specific Secure Storage:**

| Platform | Storage Method |
|----------|---------------|
| macOS | Keychain Services |
| Windows | Windows Credential Manager |
| Linux | libsecret (GNOME Keyring) |

```typescript
// Use keytar library
import * as keytar from 'keytar';

const SERVICE_NAME = 'EmployeeMonitor';

async function saveToken(email: string, token: string): Promise<void> {
  await keytar.setPassword(SERVICE_NAME, email, token);
}

async function getToken(email: string): Promise<string | null> {
  return keytar.getPassword(SERVICE_NAME, email);
}

async function deleteToken(email: string): Promise<void> {
  await keytar.deletePassword(SERVICE_NAME, email);
}
```

### App Blocklist

Prevent screenshots when certain apps are in focus:

```typescript
const DEFAULT_BLOCKLIST = [
  // Password managers
  '1Password',
  'LastPass',
  'Bitwarden',
  'KeePass',

  // Banking
  'Chase',
  'Bank of America',

  // Healthcare
  'MyChart',

  // Patterns (regex)
  /password/i,
  /banking/i,
  /medical/i,
];
```

**Implementation:**

1. Before capture, check active window title and app name
2. If matches blocklist, skip capture
3. Log that capture was skipped (without sensitive details)

### Screenshot Privacy Options

```typescript
interface PrivacySettings {
  blurEnabled: boolean;       // Blur entire screenshot
  blurIntensity: number;      // 1-10 blur level
  showNotification: boolean;  // Notify user on capture
  blocklist: string[];        // Apps to skip
}
```

### Data Transmission

- All API calls over HTTPS only
- Certificate pinning (optional, for enterprise)
- No sensitive data in URLs (tokens in headers only)

---

## Configuration

### Default Configuration

```typescript
const DEFAULT_CONFIG = {
  // Server
  serverUrl: '',  // Must be configured

  // Screenshots
  screenshotInterval: 300,      // 5 minutes in seconds
  screenshotQuality: 80,        // JPEG quality (if used)
  maxScreenshotWidth: 1920,     // Scale down if larger
  captureAllDisplays: true,

  // Activity
  heartbeatInterval: 60,        // 1 minute
  idleThreshold: 300,           // 5 minutes
  autoEndAfterIdle: 3600,       // 1 hour (0 = disabled)

  // Privacy
  blurScreenshots: false,
  showCaptureNotification: false,
  blocklist: [],

  // System
  autoStart: true,
  minimizeToTray: true,
  startMinimized: true,
};
```

### Configuration File Location

| Platform | Path |
|----------|------|
| macOS | `~/Library/Application Support/EmployeeMonitor/config.json` |
| Windows | `%APPDATA%\EmployeeMonitor\config.json` |
| Linux | `~/.config/EmployeeMonitor/config.json` |

### Environment Variables

```bash
# Override server URL
EMPLOYEE_MONITOR_SERVER_URL=https://monitor.company.com

# Enable debug logging
EMPLOYEE_MONITOR_DEBUG=true

# Disable auto-update
EMPLOYEE_MONITOR_DISABLE_UPDATES=true
```

---

## Offline Support

### Offline Queue Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     Offline Queue                            │
├─────────────────────────────────────────────────────────────┤
│  ┌─────────────────────────────────────────────────────┐    │
│  │ Screenshots Queue (SQLite)                          │    │
│  │  - id, file_path, metadata, created_at, attempts    │    │
│  └─────────────────────────────────────────────────────┘    │
│                                                             │
│  ┌─────────────────────────────────────────────────────┐    │
│  │ Activities Queue (SQLite)                           │    │
│  │  - id, activity_type, payload, created_at, attempts │    │
│  └─────────────────────────────────────────────────────┘    │
│                                                             │
│  ┌─────────────────────────────────────────────────────┐    │
│  │ Sync Manager                                        │    │
│  │  - Monitors network status                          │    │
│  │  - Processes queue when online                      │    │
│  │  - Handles retries with backoff                     │    │
│  └─────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────┘
```

### Queue Storage

Use SQLite for reliable offline storage:

```sql
CREATE TABLE screenshot_queue (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  file_path TEXT NOT NULL,
  captured_at TEXT NOT NULL,
  mouse_clicks INTEGER DEFAULT 0,
  keystrokes INTEGER DEFAULT 0,
  window_title TEXT,
  app_name TEXT,
  created_at TEXT DEFAULT CURRENT_TIMESTAMP,
  attempts INTEGER DEFAULT 0,
  last_attempt_at TEXT,
  error_message TEXT
);

CREATE TABLE activity_queue (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  activity_type TEXT NOT NULL,
  payload TEXT NOT NULL,  -- JSON
  created_at TEXT DEFAULT CURRENT_TIMESTAMP,
  attempts INTEGER DEFAULT 0,
  last_attempt_at TEXT,
  error_message TEXT
);
```

### Sync Strategy

```typescript
class SyncManager {
  private isOnline: boolean = navigator.onLine;
  private syncInProgress: boolean = false;

  async startSync(): Promise<void> {
    if (this.syncInProgress || !this.isOnline) return;

    this.syncInProgress = true;

    try {
      // 1. Sync activities first (smaller payloads)
      await this.syncActivities();

      // 2. Sync screenshots (larger, use batch API)
      await this.syncScreenshots();

    } finally {
      this.syncInProgress = false;
    }
  }

  private async syncScreenshots(): Promise<void> {
    const pending = await db.getScreenshotQueue(10);  // Batch of 10

    for (const item of pending) {
      try {
        await api.uploadScreenshot(item);
        await db.removeFromQueue(item.id);
        await fs.unlink(item.file_path);  // Clean up temp file
      } catch (error) {
        await db.incrementAttempts(item.id, error.message);

        // Remove after 10 failed attempts
        if (item.attempts >= 10) {
          await db.removeFromQueue(item.id);
          await fs.unlink(item.file_path);
        }
      }
    }
  }
}
```

### Network Detection

```typescript
import { net } from 'electron';

function checkServerReachable(): Promise<boolean> {
  return new Promise((resolve) => {
    const request = net.request({
      method: 'GET',
      url: `${config.serverUrl}/api/v1/health`,
      timeout: 5000
    });

    request.on('response', (response) => {
      resolve(response.statusCode === 200);
    });

    request.on('error', () => {
      resolve(false);
    });

    request.end();
  });
}
```

---

## Installation & Distribution

### Build Configuration

**electron-builder.yml:**

```yaml
appId: com.company.employeemonitor
productName: Employee Monitor
directories:
  output: dist
  buildResources: assets

mac:
  category: public.app-category.productivity
  icon: assets/icons/icon.icns
  hardenedRuntime: true
  gatekeeperAssess: false
  entitlements: entitlements.mac.plist
  entitlementsInherit: entitlements.mac.plist
  notarize:
    teamId: YOUR_TEAM_ID

win:
  icon: assets/icons/icon.ico
  target:
    - nsis
    - portable
  certificateFile: ${WIN_CERT_FILE}
  certificatePassword: ${WIN_CERT_PASSWORD}

linux:
  icon: assets/icons
  target:
    - AppImage
    - deb
  category: Office

nsis:
  oneClick: false
  allowToChangeInstallationDirectory: true
  installerIcon: assets/icons/icon.ico
  uninstallerIcon: assets/icons/icon.ico
  createDesktopShortcut: true
  createStartMenuShortcut: true

publish:
  provider: github
  owner: company
  repo: employee-monitor-agent
```

### Auto-Update

```typescript
import { autoUpdater } from 'electron-updater';

autoUpdater.autoDownload = true;
autoUpdater.autoInstallOnAppQuit = true;

autoUpdater.on('update-available', (info) => {
  showNotification('Update Available', `Version ${info.version} is available`);
});

autoUpdater.on('update-downloaded', (info) => {
  showNotification('Update Ready', 'Restart to apply update');
});

// Check for updates on startup and every 4 hours
autoUpdater.checkForUpdates();
setInterval(() => autoUpdater.checkForUpdates(), 4 * 60 * 60 * 1000);
```

### System Requirements

| Platform | Minimum | Recommended |
|----------|---------|-------------|
| **Windows** | Windows 10 (1809+) | Windows 11 |
| **macOS** | macOS 11 (Big Sur) | macOS 14 (Sonoma) |
| **Linux** | Ubuntu 20.04 / Fedora 33 | Ubuntu 22.04 / Fedora 38 |
| **RAM** | 256 MB | 512 MB |
| **Disk** | 200 MB | 500 MB (for offline queue) |

### macOS Permissions

The app requires these permissions (configured in Info.plist):

- **Screen Recording:** For screenshot capture
- **Accessibility:** For keyboard/mouse monitoring (optional)
- **Automation:** For getting window titles

```xml
<key>NSScreenCaptureUsageDescription</key>
<string>Employee Monitor needs screen recording access to capture periodic screenshots during your work session.</string>
```

---

## Development Setup

### Prerequisites

- Node.js 18+
- npm or yarn
- Platform-specific build tools:
  - **Windows:** Visual Studio Build Tools
  - **macOS:** Xcode Command Line Tools
  - **Linux:** build-essential, libsecret-1-dev

### Getting Started

```bash
# Clone repository
git clone https://github.com/company/employee-monitor-agent.git
cd employee-monitor-agent

# Install dependencies
npm install

# Start in development mode
npm run dev

# Build for current platform
npm run build

# Build for all platforms
npm run build:all
```

### Development Scripts

```json
{
  "scripts": {
    "dev": "electron-vite dev",
    "build": "electron-vite build && electron-builder",
    "build:mac": "electron-vite build && electron-builder --mac",
    "build:win": "electron-vite build && electron-builder --win",
    "build:linux": "electron-vite build && electron-builder --linux",
    "test": "vitest",
    "lint": "eslint src --ext .ts,.tsx",
    "typecheck": "tsc --noEmit"
  }
}
```

### Debugging

**Main Process:**

```bash
# VS Code launch.json
{
  "type": "node",
  "request": "launch",
  "name": "Debug Main Process",
  "runtimeExecutable": "${workspaceFolder}/node_modules/.bin/electron",
  "args": [".", "--remote-debugging-port=9222"],
  "env": { "EMPLOYEE_MONITOR_DEBUG": "true" }
}
```

**Renderer Process:**

Use Chrome DevTools via View > Toggle Developer Tools or Ctrl+Shift+I

---

## Appendix

### Error Codes

| Code | Description | User Action |
|------|-------------|-------------|
| AUTH_001 | Invalid credentials | Check email/password |
| AUTH_002 | Account deactivated | Contact administrator |
| AUTH_003 | Token expired | Re-authenticate |
| NET_001 | Server unreachable | Check internet connection |
| NET_002 | Request timeout | Retry automatically |
| CAP_001 | Screenshot failed | Check screen recording permission |
| CAP_002 | No displays found | Reconnect monitor |
| SYNC_001 | Upload failed | Will retry automatically |
| SYNC_002 | Queue full | Clear old items |

### Logging

Log files location:

| Platform | Path |
|----------|------|
| macOS | `~/Library/Logs/EmployeeMonitor/` |
| Windows | `%APPDATA%\EmployeeMonitor\logs\` |
| Linux | `~/.config/EmployeeMonitor/logs/` |

Log format:

```
[2024-01-15T10:30:00.000Z] [INFO] [main] Session started: session_id=42
[2024-01-15T10:35:00.000Z] [INFO] [screenshot] Captured: displays=2, size=1.2MB
[2024-01-15T10:35:01.000Z] [INFO] [api] Screenshot uploaded: id=1234
[2024-01-15T10:40:00.000Z] [WARN] [api] Request failed, queuing: error=timeout
```

### Telemetry (Optional)

Anonymous usage data (if enabled by user):

- App version
- Platform/OS version
- Feature usage counts
- Error rates (no PII)

**Never collected:**

- Screenshot content
- Window titles
- Keystroke content
- User credentials

---

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0.0 | TBD | Initial release |

---

## Support

- **Documentation:** https://docs.company.com/employee-monitor
- **Issues:** https://github.com/company/employee-monitor-agent/issues
- **Email:** support@company.com
