This project now includes a `SpeechPage` (lib/speech_page.dart) that shows a centered microphone button and transcribes speech using the `speech_to_text` plugin.

How to run and test

1. Ensure you have a connected device (Android/iOS) or an emulator with microphone support.
2. Run:

```bash
flutter run
```

3. Tap the microphone button to start/stop listening. Transcribed text appears above the button.

Platform notes

- Android: The plugin requests RECORD_AUDIO permission at runtime. If you target Android 13+ you may need to ensure the permission is declared in AndroidManifest.xml.
- iOS: You must add `NSMicrophoneUsageDescription` to `ios/Runner/Info.plist` with a user-facing reason.

If you want, I can add the AndroidManifest/iOS Info.plist entries automatically.