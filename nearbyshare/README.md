# NearbyShare

A cross-platform mobile app (Android + iOS) for local Wi-Fi peer-to-peer file sharing with a Telegram-style chat interface, end-to-end encryption, and smart file management.

## Features

### Core File Sharing
- **Wi-Fi Direct P2P** — direct device-to-device transfers over local network
- **Automatic Discovery** — UDP broadcast finds nearby devices automatically
- **QR Code Pairing** — scan or display QR codes for instant connection
- **Batch Transfers** — send up to 100 files in a single batch
- **Resume Support** — resume interrupted transfers from where they left off
- **Broadcast Mode** — send one file to multiple devices simultaneously
- **Real-time Progress** — live speed, progress bar, and ETA display

### Chat System
- **Telegram-style Interface** — familiar chat bubbles with sender info
- **Private & Group Chats** — 1:1 conversations or groups up to 50 members
- **Inline File Sharing** — files appear directly in the chat thread
- **Delivery Receipts** — sent, delivered, and read indicators (double-check marks)
- **Message Search** — full-text search across all conversations

### End-to-End Encryption
- **AES-256-CBC** for file and message encryption
- **RSA-2048** key exchange for secure session establishment
- **Per-peer session keys** — unique encryption keys per connection

### File Management
- **Smart Auto-Sorting** — received files organized by category:
  - Images, Videos, Audio, Documents, Archives, Other
- **Storage Stats** — per-category size breakdown
- **SQLite Database** — local storage for chat history and file metadata

### UI/UX
- **Material Design 3** — modern, minimal interface
- **Dark Mode** — system-aware with manual override
- **8 Accent Colors** — customizable theme colors
- **Animated Discovery** — radar-style device scanning animation
- **Responsive Navigation** — bottom nav with unread badges

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Frontend | Flutter 3.x (Dart) |
| State Management | Provider |
| Database | SQLite (sqflite) |
| Encryption | AES-256 (encrypt/pointycastle), RSA-2048 |
| Networking | TCP Sockets, UDP Broadcast, Wi-Fi Direct abstraction |
| QR Codes | qr_flutter + mobile_scanner |
| File Handling | file_picker, path_provider, mime |

## Architecture

```
lib/
├── core/                    # Foundation layer
│   ├── constants/           # App constants, enums
│   ├── encryption/          # AES-256 & RSA encryption service
│   ├── theme/               # Material Design theme (light/dark)
│   └── utils/               # File, time, formatting utilities
├── data/                    # Data layer
│   ├── database/            # SQLite schema & helper (singleton)
│   ├── models/              # Device, Chat, Message, FileTransfer
│   └── repositories/        # CRUD abstractions (Chat, File, Device)
├── services/                # Business logic
│   ├── chat/                # Chat service with E2E encryption
│   ├── discovery/           # UDP broadcast device discovery
│   ├── file_transfer/       # Transfer engine + file manager
│   └── networking/          # TCP connection manager, protocol
├── providers/               # State management (ChangeNotifier)
│   ├── app_provider.dart    # Theme, device identity, settings
│   ├── chat_provider.dart   # Chat list & messages state
│   ├── discovery_provider.dart # Nearby & trusted devices
│   └── transfer_provider.dart  # Active/completed transfers
├── screens/                 # Full-page UI screens
│   ├── chat/                # Chat list + conversation screen
│   ├── discovery/           # Device discovery with radar animation
│   ├── file_manager/        # Category-based file browser
│   ├── home/                # Main screen with bottom navigation
│   ├── settings/            # Theme, encryption, storage settings
│   └── transfer/            # Active & completed transfer tabs
├── widgets/                 # Reusable UI components
│   ├── chat/                # Message bubbles, input bar, chat tiles
│   ├── discovery/           # Device tiles, QR dialog
│   └── transfer/            # Transfer progress tiles
└── main.dart                # App entry point
```

## Setup

### Prerequisites
- Flutter SDK 3.x ([install guide](https://docs.flutter.dev/get-started/install))
- Android Studio or Xcode for platform builds
- A physical device for Wi-Fi Direct testing (emulators lack Wi-Fi Direct)

### Installation

```bash
# Clone the repository
git clone <repo-url>
cd nearbyshare

# Install dependencies
flutter pub get

# Run on connected device
flutter run

# Build release APK (Android)
flutter build apk --release

# Build release IPA (iOS)
flutter build ios --release
```

### Permissions

The app requests these permissions at runtime:

| Permission | Purpose |
|-----------|---------|
| Nearby Wi-Fi Devices | Device discovery & P2P connection |
| Location | Required for Wi-Fi Direct on Android |
| Camera | QR code scanning |
| Storage | File access for sharing |

## Usage

### Discovering Devices
1. Open the **Discover** tab
2. Both devices must be on the same Wi-Fi network
3. Nearby devices appear automatically via UDP broadcast
4. Alternatively, tap the QR icon to pair via QR code scan

### Sharing Files
1. Tap a discovered device to open a chat
2. Tap the attachment icon to pick files
3. Select one or multiple files to send
4. Monitor progress in the **Transfers** tab

### Chat
- Conversations are listed in the **Chats** tab
- Messages show delivery status: clock (sending) → single check (sent) → double check (delivered) → blue double check (read)
- Long-press a chat to delete it

### File Management
- The **Files** tab shows received files organized by category
- Each category shows file count and total size
- Tap a category to browse individual files

### Settings
- **Theme**: System / Light / Dark
- **Accent Color**: 8 color options
- **Device Name**: Customize how you appear to other devices

## Extension Guide

### Adding a New Connection Provider

Implement the `ConnectionProvider` interface in `lib/services/networking/connection_manager.dart`:

```dart
class MyCustomProvider implements ConnectionProvider {
  @override
  Future<void> startAdvertising(String name, String id) async { ... }
  
  @override
  Future<void> startDiscovery() async { ... }
  
  @override
  Future<void> sendMessage(String peerId, ProtocolMessage msg) async { ... }
  
  // ... implement remaining methods
}
```

### Adding a New File Category

1. Add the category to `FileCategory` enum in `lib/core/constants/enums.dart`
2. Add file extensions to `FileUtils.categorize()` in `lib/core/utils/file_utils.dart`
3. Add category folder name in `FileUtils.categoryFolder()`
4. Add icon/color mappings in the file manager screen

### Adding a New Message Type

1. Add the type to `MessageType` enum in `lib/data/models/message.dart`
2. Handle rendering in `MessageBubble` widget (`lib/widgets/chat/message_bubble.dart`)
3. Handle sending/receiving in `ChatService` (`lib/services/chat/chat_service.dart`)

### Custom Encryption

The `EncryptionService` in `lib/core/encryption/encryption_service.dart` is stateless and modular. To swap encryption algorithms:

1. Replace `encryptMessage()` / `decryptMessage()` implementations
2. Update `encryptFile()` / `decryptFile()` for streaming encryption
3. Adjust `AppConstants.aesKeyLength` and `AppConstants.ivLength` as needed

## Database Schema

| Table | Purpose |
|-------|---------|
| `devices` | Known peer devices with trust status |
| `chats` | Chat metadata (name, type, members, encryption flag) |
| `messages` | Chat messages with delivery status tracking |
| `file_transfers` | Transfer records with progress and speed data |
| `encryption_keys` | Per-peer public and session keys |

## License

See [LICENSE](../LICENSE) for details.
