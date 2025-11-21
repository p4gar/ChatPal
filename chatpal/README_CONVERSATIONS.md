# Speech Page Conversation Feature

The Speech Page now supports **persistent conversations** that are saved to Firestore and automatically loaded when the user returns.

## How It Works

### Conversation Flow

1. **User opens Speech Page** → `initState()` calls `_loadConversationHistory()`
2. **Page loads all previous messages** from Firestore (user sees conversation history)
3. **User speaks or types a message** → message added to UI and saved to Firestore
4. **ChatPal AI responds** → response added to UI, saved to Firestore, and read aloud
5. **User leaves and returns** → conversation is still there (persisted in Firestore)

### Key Methods

#### `_loadConversationHistory()`
Runs when the page initializes. Fetches all messages from Firestore for the current user, ordered by timestamp (oldest first). Auto-scrolls to the latest message.

```dart
// Loads from: users/<phone>/conversations/main/messages
```

#### `_addMessage(message)`
When a new message is displayed:
1. Adds message to local `_messages` list
2. Calls `_saveMessageToFirestore(message)` to persist it
3. Auto-scrolls to show the new message

#### `_saveMessageToFirestore(message)`
Saves individual message to Firestore with timestamp. Called automatically by `_addMessage()`.

```dart
// Saves to: users/<phone>/conversations/main/messages
// Fields: text, isUser, timestamp (server-generated)
```

#### `_clearConversation()`
Deletes all messages in the current conversation. Triggered via the 🗑️ button in the AppBar.

## Firestore Structure

```
users/
  {phone}/
    conversations/
      main/                          # Main conversation
        messages/
          {auto-generated-doc}/
            text: "Hello"
            isUser: true
            timestamp: 2025-11-17T10:30:00Z
          {auto-generated-doc}/
            text: "Hi! How can I help?"
            isUser: false
            timestamp: 2025-11-17T10:30:05Z
```

You can create multiple conversations by using different doc IDs (e.g., `conversation_2025`, `conversation_tech_support`, etc.).

## UI Changes

### AppBar Actions
- **🗑️ Clear Conversation** — Delete all messages with confirmation dialog
- **👤 Profile Icon** — Access settings (existing)

### Message Display
Messages are shown with:
- **User messages** (green bubbles, right-aligned)
- **AI responses** (white bubbles, left-aligned with robot icon)
- **Timestamps** (auto-managed by Firestore)

## Features

✅ **Persistent Storage** — Messages saved to Firestore  
✅ **History Loading** — Previous conversations load automatically  
✅ **Voice + Text** — Send via speech-to-text or manual typing  
✅ **Auto-Response** — AI responses auto-saved and spoken aloud  
✅ **Clear Option** — User can delete conversation history  
✅ **Auto-Scroll** — UI scrolls to latest message  
✅ **Timestamp Tracking** — Each message has server timestamp  

## Permissions & Setup

**No new permissions needed.** Uses existing Firestore and user authentication.

**Firestore Rules Requirement:**
Users must have read/write access to their own conversations collection:
```javascript
match /users/{uid}/conversations/{document=**} {
  allow read, write: if request.auth.uid == uid
}
```

Or if using permissive rules (development):
```javascript
match /{document=**} {
  allow read, write: if true;
}
```

## Future Enhancements

- **Multiple Conversations** — Save separate conversations by topic or date
- **Search** — Find old messages
- **Export** — Download conversation as PDF/text
- **Pinned Messages** — Mark important Q&A pairs
- **Conversation Summaries** — Auto-generate summaries of each conversation
- **Sharing** — Share conversation excerpts with caregiver

