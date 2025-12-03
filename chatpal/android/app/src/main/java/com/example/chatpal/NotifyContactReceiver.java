package com.example.chatpal;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.widget.Toast;

public class NotifyContactReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        // Get the data passed from NotificationListener
        String originalMessage = intent.getStringExtra("message");
        String trustedPhone = intent.getStringExtra("trustedPhone");
        
        if (trustedPhone == null || trustedPhone.isEmpty()) {
            Toast.makeText(context, "No trusted contact found", Toast.LENGTH_SHORT).show();
            return;
        }
        
        // Build alert message
        String alertMessage = "🚨 SCAM ALERT 🚨\n\n" +
                "I received a suspicious notification that may be a scam:\n\n" +
                originalMessage + "\n\n" +
                "Please help verify if this is legitimate.";
        
        // Launch WhatsApp
        try {
            String url = "https://wa.me/" + trustedPhone.replace("+", "") + 
                         "?text=" + Uri.encode(alertMessage);
            Intent whatsappIntent = new Intent(Intent.ACTION_VIEW);
            whatsappIntent.setData(Uri.parse(url));
            whatsappIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            context.startActivity(whatsappIntent);
        } catch (Exception e) {
            Toast.makeText(context, "Error opening WhatsApp: " + e.getMessage(), 
                          Toast.LENGTH_SHORT).show();
        }
    }
}