# Chirpy

Chirpy is a real-time chat app built with Flutter and Firebase. It supports one-to-one conversations and group chats, with live presence, photo sharing, replies and emoji reactions.

## Features

**Accounts and profiles**
- Register and log in with email and password
- Edit your name, bio and profile photo
- See other users' profiles, with online status and "last seen" time
- Block and unblock users

**One-to-one chat**
- Live text messaging, updated in real time through Cloud Firestore
- Send photos from the gallery or camera
- Swipe a message to reply, with a quoted preview
- React to messages with emoji (tap the same emoji again to remove it)
- Delete a message for everyone
- Seen indicators for read messages
- Chat wallpaper

**Group chat**
- Create groups with a name, photo and chosen members
- Rename a group, change its photo, add or remove members, or leave
- Replies, reactions, photos and seen tracking, as in one-to-one chats

## App layout

The home screen has four tabs:

| Tab | What it shows |
|-----|---------------|
| Users | Everyone registered on Chirpy; tap a user to start a chat |
| Chats | Your one-to-one conversations |
| Groups | Your group chats, and creating new groups |
| Profile | Your profile and settings |

## Tech stack

- **Flutter** (Dart SDK ^3.13)
- **Cloud Firestore**: users, chat rooms, groups and messages
- **Firebase Storage**: profile photos, group photos and chat images
- **Provider**: state management
- **image_picker**: choosing photos from the gallery or camera
- **intl**: date and time formatting
- **crypto**: password hashing

## Project structure

```
lib/
├── main.dart            # App entry point, Firebase setup, auth wrapper
├── firebase_options.dart
├── models/              # User, chat, group and message models
├── providers/           # Auth, user, chat, group and message state
├── screens/             # Login, register, home tabs, chat and group screens
├── services/            # Firestore and Firebase Storage access
├── utils/               # Avatar colors, last-seen formatting
└── widgets/             # Chat bubble, input bar, reactions, reply preview, avatars
```

## Getting started

### Requirements

- Flutter SDK (Dart ^3.13)
- A Firebase project with **Cloud Firestore** and **Firebase Storage** enabled
- Android Studio or Xcode, for running on a device or emulator

### Setup

1. Clone the repository:
   ```bash
   git clone https://github.com/Fahrin01/Chirpy.git
   cd Chirpy
   ```
2. Install dependencies:
   ```bash
   flutter pub get
   ```
3. Connect your own Firebase project (optional; the repo already includes a configuration):
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   This regenerates `lib/firebase_options.dart` and `android/app/google-services.json`.
4. Run the app:
   ```bash
   flutter run
   ```

Firebase is configured for **Android**, **iOS** and **Web**.
