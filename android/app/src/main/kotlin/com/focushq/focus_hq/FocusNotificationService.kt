package com.focushq.focus_hq

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/**
 * On-device NotificationListenerService for priority triage during focus sessions.
 * Preserves emergency/call notifications and never transmits notification content.
 */
class FocusNotificationService : NotificationListenerService() {
    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        // In-memory priority classification hook; emergency & phone notifications are never suppressed.
        if (sbn == null) return
        val category = sbn.notification.category
        if (category == android.app.Notification.CATEGORY_CALL ||
            category == android.app.Notification.CATEGORY_ALARM
        ) {
            return
        }
    }
}
