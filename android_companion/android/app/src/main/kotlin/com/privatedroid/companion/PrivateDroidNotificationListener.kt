package com.privatedroid.companion

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class PrivateDroidNotificationListener : NotificationListenerService() {

    companion object {
        @Volatile
        var instance: PrivateDroidNotificationListener? = null
            private set

        @Volatile
        var onNotificationPostedCallback: ((Map<String, Any>) -> Unit)? = null

        private val sensitiveKeywords = listOf(
            "otp", "one-time", "verification code", "pin", "password",
            "cvv", "bank", "transaction", "debit", "credit"
        )
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        instance = this
    }

    override fun onListenerDisconnected() {
        instance = null
        super.onListenerDisconnected()
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        if (sbn.packageName == packageName) return

        val extras = sbn.notification.extras
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: ""
        val combined = "$title $text".lowercase()

        // Privacy filter: never forward OTPs, passwords, or banking alerts.
        if (sensitiveKeywords.any { combined.contains(it) }) {
            return
        }

        val appName = try {
            val appInfo = packageManager.getApplicationInfo(sbn.packageName, 0)
            packageManager.getApplicationLabel(appInfo).toString()
        } catch (_: Exception) {
            sbn.packageName
        }

        onNotificationPostedCallback?.invoke(
            mapOf(
                "type" to "notification",
                "id" to sbn.key,
                "packageName" to sbn.packageName,
                "appName" to appName,
                "title" to title,
                "preview" to text,
                "timestamp" to sbn.postTime
            )
        )
    }

    fun dismissByKey(key: String) {
        try {
            cancelNotification(key)
        } catch (_: Exception) {
        }
    }
}
