package com.privatedroid.companion

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.graphics.Path
import android.os.Bundle
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

class PrivateDroidAccessibilityService : AccessibilityService() {

    companion object {
        @Volatile
        var instance: PrivateDroidAccessibilityService? = null
            private set

        fun isEnabled(): Boolean = instance != null
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
    }

    override fun onDestroy() {
        instance = null
        super.onDestroy()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // No background event logging; only responds to explicit user remote actions.
    }

    override fun onInterrupt() {}

    fun performTap(normX: Double, normY: Double) {
        val metrics = resources.displayMetrics
        val x = (normX.coerceIn(0.0, 1.0) * metrics.widthPixels).toFloat()
        val y = (normY.coerceIn(0.0, 1.0) * metrics.heightPixels).toFloat()

        val path = Path().apply { moveTo(x, y) }
        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, 50))
            .build()
        dispatchGesture(gesture, null, null)
    }

    fun performSwipe(x1: Double, y1: Double, x2: Double, y2: Double, durationMs: Long) {
        val metrics = resources.displayMetrics
        val sx = (x1.coerceIn(0.0, 1.0) * metrics.widthPixels).toFloat()
        val sy = (y1.coerceIn(0.0, 1.0) * metrics.heightPixels).toFloat()
        val ex = (x2.coerceIn(0.0, 1.0) * metrics.widthPixels).toFloat()
        val ey = (y2.coerceIn(0.0, 1.0) * metrics.heightPixels).toFloat()

        val path = Path().apply {
            moveTo(sx, sy)
            lineTo(ex, ey)
        }
        val gesture = GestureDescription.Builder()
            .addStroke(GestureDescription.StrokeDescription(path, 0, durationMs.coerceIn(80, 1200)))
            .build()
        dispatchGesture(gesture, null, null)
    }

    fun performSystemAction(action: String) {
        when (action) {
            "back" -> performGlobalAction(GLOBAL_ACTION_BACK)
            "home" -> performGlobalAction(GLOBAL_ACTION_HOME)
            "recents" -> performGlobalAction(GLOBAL_ACTION_RECENTS)
        }
    }

    fun performTextInput(text: String) {
        val focused = rootInActiveWindow?.findFocus(AccessibilityNodeInfo.FOCUS_INPUT) ?: return
        // Respect password fields — never inject or read password fields remotely.
        if (focused.isPassword) {
            focused.recycle()
            return
        }
        val args = Bundle().apply {
            putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, text)
        }
        focused.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)
        focused.recycle()
    }
}
