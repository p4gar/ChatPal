# Scam Notification Detection - Debug Guide

## What Was Updated

The `NotificationListener.java` now:
1. ✅ Loads all ~150 scam keywords from `assets/scam_words.txt` on startup
2. ✅ Scans incoming notifications for these keywords
3. ✅ Sends a high-priority warning notification when scam content is detected
4. ✅ Logs detailed debug info to help troubleshoot

## Testing the Feature

### Step 1: Rebuild the App
```bash
cd c:\github\ChatPal\chatpal
flutter clean
flutter run
```

### Step 2: Enable Notification Listener Permission
1. Open ChatPal app
2. Go to **Settings → Safety & Notifications**
3. Toggle **Enable Cyber Safety Alerts** to ON
4. App will open Android notification settings
5. Find "ChatPal Notification Listener" and toggle it ON

### Step 3: Send a Test Notification with Scam Keywords

Use ADB to send a fake notification:
```bash
adb shell am start -a android.intent.action.MAIN -n com.whatsapp/.Main
adb shell cmd notification post -t "Test Scam" 9999 "You won a prize! Claim now immediately"
```

Or simulate via WhatsApp/SMS with text like:
- "You won a prize Claim now"
- "Urgent - verify your account"
- "Bank security alert - reset password immediately"

### Step 4: Check Logcat for Debug Messages

```bash
adb logcat | grep ChatPal
```

You should see:
```
D/ChatPal: Notification posted from=com.whatsapp title=Okasan message=You won a prize Claim now Ok
D/ChatPal: 📋 Full text to scan: Okasan You won a prize Claim now Ok
D/ChatPal: 📊 Total keywords loaded: 150
D/ChatPal: 🔍 Scam keyword detected: 'prize' in text: Okasan You won a prize Claim now Ok
D/ChatPal: ⚠️ SCAM DETECTED in notification from com.whatsapp
D/ChatPal: ✓ Scam warning notification sent successfully
```

## Expected Behavior

**When scam keywords are detected:**
1. ⚠️ Red warning notification appears on device
2. Title: "⚠️ Potential Scam Alert"
3. Shows original message + warning text
4. Vibrates and makes sound
5. Log shows "SCAM DETECTED"

**When no scam keywords found:**
1. Notification passes through normally
2. Log shows "✓ No scam keywords detected"

## Troubleshooting

### "Nothing popped up" - Possible Causes

#### 1. **Notification Listener Not Enabled**
- Check: Settings → Apps → ChatPal → Permissions → Notification Access
- Should show "ChatPal Notification Listener" as ACTIVE

#### 2. **Do Not Disturb (DND) Mode On**
- Check Android Settings → Sound → Do Not Disturb
- Disable DND or add ChatPal to exceptions

#### 3. **Notification Blocking**
- Check: Settings → Apps → ChatPal → Notification Settings
- Ensure "Scam Alerts" channel is ENABLED

#### 4. **Keywords Not Loaded**
- Check logcat for: `"Loaded X scam keywords"`
- Should show `Loaded 150 scam keywords`
- If shows ~4 keywords, file didn't load → check assets path

#### 5. **Java Compilation Issue**
- Rebuild with: `flutter clean && flutter run`
- Check for Java compilation errors in build output

## Debug Checklist

- [ ] `flutter clean` run successfully
- [ ] App rebuilt and installed
- [ ] Notification Listener enabled in Android settings
- [ ] Logcat shows `Loaded 150 scam keywords`
- [ ] Test notification sent
- [ ] Logcat shows keyword detection
- [ ] Warning notification visible

## Logcat Output Meanings

| Log | Meaning |
|-----|---------|
| `Loaded 150 scam keywords` | ✅ Keywords file loaded successfully |
| `📋 Full text to scan: ...` | Checking this text for keywords |
| `📊 Total keywords loaded: 0` | ❌ Keywords failed to load! |
| `🔍 Scam keyword detected: 'X'` | ✅ Found keyword 'X' in message |
| `✓ No scam keywords detected` | Normal message (no warning) |
| `⚠️ SCAM DETECTED` | ✅ Warning about to be sent |
| `✓ Scam warning notification sent` | ✅ Warning notification displayed |
| `✗ NotificationManager is null` | ❌ System error |

## Manual Testing with ADB

Send test notification (requires device connected via ADB):

```bash
# Test 1: Scam notification
adb shell cmd notification post -t "Claim Prize" 100 "You won! Claim now"

# Test 2: Security alert
adb shell cmd notification post -t "Security" 101 "Verify your account immediately"

# Test 3: Bank alert
adb shell cmd notification post -t "Bank" 102 "Reset password - urgent"

# View logs
adb logcat -s ChatPal
```

## Next Steps

If warning notifications still don't show after these checks:

1. **Check Android version:**
   - Android 12+: May need runtime permission request in Flutter
   - Android 13+: `POST_NOTIFICATIONS` permission required (already added)

2. **Verify app is in foreground/background:**
   - Notification should show regardless

3. **Check device notification settings:**
   - Some manufacturers (Samsung, Xiaomi) have strict notification policies

Let me know the logcat output if issues persist!

