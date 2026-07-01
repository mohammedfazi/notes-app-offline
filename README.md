# Offline-First Notes App

A Flutter notes application that works completely offline and synchronizes with a mock REST API when connectivity is restored. Built with **Hive** for local storage, **Riverpod** for state management, and **json-server** as the mock backend.

## Features

- Create, edit, delete, and view notes (title + body)
- Full offline support — all operations persist locally via Hive
- Automatic sync when connectivity is restored
- Sync status indicators: **Synced**, **Pending Sync**, **Conflict**
- Conflict detection and resolution UI (keep local, keep server, or merge)

## Architecture

```
lib/
├── models/          # Note model & SyncStatus enum
├── data/
│   ├── local/       # Hive data source & adapters
│   ├── remote/      # REST API client
│   └── repositories/# Note repository (CRUD + conflict resolution)
├── services/        # Sync engine & connectivity monitoring
├── providers/       # Riverpod providers
├── screens/         # List, editor, conflict resolution
└── widgets/         # Reusable UI components
```

## Getting Started

### 1. Install Flutter dependencies

```bash
flutter pub get
```

### 2. Start the mock API server

```bash
cd mock_api
npm install
npm start
```

The server runs at `http://localhost:3000` and exposes `/notes`.

### 3. Run the app

```bash
flutter run
```

**API base URL by platform:**
- Android emulator: `http://10.0.2.2:3000` (configured automatically)
- iOS simulator / desktop / web: `http://localhost:3000`

## Testing Offline Sync

1. Start the app with the mock server running — notes sync from the server.
2. Turn off Wi‑Fi or stop the mock server.
3. Create or edit notes — they show **Pending Sync**.
4. Restore connectivity — changes push to the server automatically.

## Testing Conflict Resolution

1. Create a note and wait until it shows **Synced**.
2. Stop the mock server (or go offline).
3. Edit the note locally.
4. While still offline, manually edit the same note in `mock_api/db.json` and bump `updatedAt`.
5. Restart the mock server and go back online.
6. Sync detects the conflict — the note shows **Conflict**.
7. Tap the note to open the resolution screen and choose local, server, or merged version.

## Sync Status

| Status        | Meaning                                      |
|---------------|----------------------------------------------|
| Synced        | Local and server versions match              |
| Pending Sync  | Local changes waiting to be pushed           |
| Conflict      | Both local and server were modified          |

## Tech Stack

- Flutter 3.x
- Hive (local persistence)
- Riverpod (state management)
- connectivity_plus (network monitoring)
- http (REST client)
- json-server (mock API)
