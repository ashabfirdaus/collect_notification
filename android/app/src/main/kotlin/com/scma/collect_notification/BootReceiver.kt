package com.scma.collect_notification

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class BootReceiver : BroadcastReceiver() {
    
    companion object {
        private const val TAG = "BootReceiver"
    }
    
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED || 
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            intent.action == Intent.ACTION_PACKAGE_REPLACED) {
            
            Log.d(TAG, "Boot completed or package replaced, attempting to restart notification service")
            
            try {
                // Start the notification listener service if enabled
                val serviceIntent = Intent(context, im.zoe.labs.flutter_notification_listener.NotificationsHandlerService::class.java)
                context.startService(serviceIntent)
                
                Log.d(TAG, "Notification service restart attempted")
            } catch (e: Exception) {
                Log.e(TAG, "Failed to restart notification service: ${e.message}")
            }
        }
    }
}