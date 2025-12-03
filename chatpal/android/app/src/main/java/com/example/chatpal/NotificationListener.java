package com.example.chatpal;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;  
import android.os.Build;
import android.os.Bundle;
import android.os.Parcelable;
import android.service.notification.NotificationListenerService;
import android.service.notification.StatusBarNotification;
import android.util.Log;
import androidx.core.app.NotificationCompat;
import io.flutter.plugin.common.EventChannel;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.util.HashSet;
import java.util.Set;

public class NotificationListener extends NotificationListenerService {
    public static EventChannel.EventSink eventSink;
    private static Set<String> scamKeywords;
    private static final String SCAM_NOTIFICATION_CHANNEL = "scam_alerts";
    private static final int SCAM_WARNING_NOTIFICATION_ID = 9999;
    private long lastScamAlertTime = 0;
    private static final long ALERT_COOLDOWN_MS = 1 * 60 * 1000; // 1 minutes cooldown for notifications

    @Override
    public void onCreate() {
        super.onCreate();
        loadScamKeywords();
        
    }

    /**
     * Load scam keywords from assets/scam_words.txt
     */
    private void loadScamKeywords() {
        scamKeywords = new HashSet<>();
        try {
            InputStream is = getApplicationContext()
                    .getAssets()
                    .open("scam_words.txt");
            BufferedReader reader = new BufferedReader(new InputStreamReader(is));
            String line;
            while ((line = reader.readLine()) != null) {
                line = line.trim();
                if (!line.isEmpty()) {
                    // Add the entire line as a phrase, not split by spaces
                    scamKeywords.add(line.toLowerCase());
                }
            }
            reader.close();
            is.close();
            Log.d("ChatPal", "Loaded " + scamKeywords.size() + " scam keywords/phrases");
        } catch (IOException e) {
            Log.e("ChatPal", "Error loading scam keywords from assets", e);
            // Fallback: use a minimal set of critical keywords
            scamKeywords.add("urgent");
            scamKeywords.add("verify");
            scamKeywords.add("claim");
            scamKeywords.add("winner");
        }
    }

    /**
     * Send a warning notification to the user
     */
    private void sendScamWarningNotification(String originalMessage) {
        try {
            // Create notification channel for Android 8+
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                NotificationChannel channel = new NotificationChannel(
                        SCAM_NOTIFICATION_CHANNEL,
                        "Scam Alerts",
                        NotificationManager.IMPORTANCE_HIGH);
                channel.setDescription("Warnings for suspicious notifications");
                channel.enableVibration(true);
                channel.setShowBadge(true);
                NotificationManager manager = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
                if (manager != null) {
                    manager.createNotificationChannel(channel);
                }
            }
            // Trusted contact phone number (from SharedPreferences or hardcoded for now)
            android.content.SharedPreferences prefs = getSharedPreferences(
                    "FlutterSharedPreferences",
                    Context.MODE_PRIVATE);
            String trustedPhone = prefs.getString("flutter.trusted_contact_1", null);
            Log.d("ChatPal", "🔥 Trusted contact read from SharedPreferences: " + trustedPhone);
            // Fallback to default if not set
            if (trustedPhone == null || trustedPhone.isEmpty()) {
                trustedPhone = "+60123456789"; // fallback
            }

            // Create intent for the action button
            Intent actionIntent = new Intent(this, NotifyContactReceiver.class);
            actionIntent.putExtra("message", originalMessage);
            actionIntent.putExtra("trustedPhone", trustedPhone);

            PendingIntent pendingAction = PendingIntent.getBroadcast(
                    this,
                    0,
                    actionIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

            // Build the warning notification
            NotificationCompat.Builder builder = new NotificationCompat.Builder(this, SCAM_NOTIFICATION_CHANNEL)
                    .setSmallIcon(android.R.drawable.ic_dialog_alert)
                    .setContentTitle("⚠️ Potential Scam Alert")
                    .setContentText("This notification contains suspicious content. Be careful!")
                    .setStyle(new NotificationCompat.BigTextStyle()
                            .bigText("⚠️ WARNING: This notification may contain a scam attempt.\n\n" +
                                    "Original message:\n" + originalMessage + "\n\n" +
                                    "Do NOT click links or provide personal information."))
                    .setPriority(NotificationCompat.PRIORITY_MAX)
                    .setCategory(NotificationCompat.CATEGORY_ALARM)
                    .setAutoCancel(true)
                    .setVibrate(new long[] { 0, 500, 250, 500 })
                    .setLights(0xFFFF0000, 500, 500)
                    .setSound(android.provider.Settings.System.DEFAULT_ALARM_ALERT_URI)
                    .addAction(android.R.drawable.ic_menu_send, "Notify Trusted Contact", pendingAction);

            // For Android 4.1+
            builder.setFullScreenIntent(null, true);

            NotificationManager notificationManager = (NotificationManager) getSystemService(
                    Context.NOTIFICATION_SERVICE);
            if (notificationManager != null) {
                notificationManager.notify(SCAM_WARNING_NOTIFICATION_ID, builder.build());
                Log.d("ChatPal", "✓ Scam warning notification sent successfully");
            } else {
                Log.e("ChatPal", "✗ NotificationManager is null");
            }
        } catch (Exception e) {
            Log.e("ChatPal", "✗ Error sending scam warning notification: " + e.getMessage());
            e.printStackTrace();
        }
    }

    @Override
    public void onNotificationPosted(StatusBarNotification sbn) {
        // Build a best-effort message string from several notification extras
        try {
            String pkg = sbn.getPackageName();
            if (pkg.equals(getPackageName())) {
                Log.d("ChatPal", "Ignoring own notification");
                return;
            }
            Notification n = sbn.getNotification();
            if (n == null)
                return;

            Bundle extras = n.extras;
            if (extras == null)
                return;

            CharSequence title = extras.getCharSequence(Notification.EXTRA_TITLE);

            StringBuilder messageBuilder = new StringBuilder();

            // Common text fields
            CharSequence text = extras.getCharSequence(Notification.EXTRA_TEXT);
            if (text != null)
                messageBuilder.append(text).append(' ');

            // Big text (expanded)
            CharSequence bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT);
            if (bigText != null)
                messageBuilder.append(bigText).append(' ');

            // Text lines (sometimes used by messaging style)
            CharSequence[] lines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES);
            if (lines != null) {
                for (CharSequence line : lines) {
                    if (line != null)
                        messageBuilder.append(line).append(' ');
                }
            }

            // Messaging style messages may be stored as Parcelable[] under EXTRA_MESSAGES
            Parcelable[] msgs = extras.getParcelableArray(Notification.EXTRA_MESSAGES);
            if (msgs != null) {
                for (Parcelable p : msgs) {
                    if (p instanceof Bundle) {
                        Bundle m = (Bundle) p;
                        CharSequence msgText = m.getCharSequence("text");
                        if (msgText != null)
                            messageBuilder.append(msgText).append(' ');
                    }
                }
            }

            String message = messageBuilder.toString().trim();

            Log.d("ChatPal", "Notification posted from=" + pkg + " title=" + title + " message=" + message);

            // Check for scam keywords
            String fullNotificationText = (title != null ? title.toString() : "") + " " + message;
            Log.d("ChatPal", " Full text to scan: " + fullNotificationText);
            Log.d("ChatPal", " Total keywords loaded: " + (scamKeywords != null ? scamKeywords.size() : 0));

            if (scamKeywords != null && containsScamKeywords(fullNotificationText)) {
                Log.w("ChatPal", " SCAM DETECTED in notification from " + pkg);

                if (shouldTriggerAlert()) {
                    sendScamWarningNotification(message);
                } else {
                    Log.d("ChatPal", " Alert suppressed (cooldown active)");
                }

            } else {
                Log.d("ChatPal", "✓ No scam keywords detected");
            }

        } catch (Exception e) {
            Log.e("ChatPal", "Error extracting notification text", e);
        }
    }

    @Override
    public void onListenerConnected() {
        Log.d("ChatPal", "Notification Listener connected!");
    }

    /**
     * Check if a notification should trigger an alert based on cooldown
     */
    private boolean shouldTriggerAlert() {
        long now = System.currentTimeMillis();
        if (now - lastScamAlertTime >= ALERT_COOLDOWN_MS) {
            lastScamAlertTime = now;
            return true;
        }
        return false;
    }

    /**
     * Exact word/phrase match using regex boundaries
     */

    /**
     * Check if text contains any scam keywords
     */
    private boolean containsScamKeywords(String text) {
        if (text == null || text.isEmpty())
            return false;

        String lower = text.toLowerCase();

        for (String keyword : scamKeywords) {
            // Escape regex special chars in keyword
            String safeKeyword = keyword.replaceAll("([\\\\.^$|?*+()\\[\\]{}])", "\\\\$1");

            // Word-boundary regex for whole words or whole phrases
            String regex = "\\b" + safeKeyword + "\\b";

            if (lower.matches(".*" + regex + ".*")) {
                Log.d("ChatPal", "Matched keyword: " + keyword);
                return true;
            }
        }
        return false;
    }

}
