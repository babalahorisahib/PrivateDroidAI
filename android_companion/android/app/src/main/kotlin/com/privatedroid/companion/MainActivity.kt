package com.privatedroid.companion

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.res.Configuration
import android.media.projection.MediaProjectionManager
import android.net.Uri
import android.net.wifi.WifiManager
import android.os.BatteryManager
import android.os.Build
import android.provider.DocumentsContract
import android.provider.Settings
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.net.Inet4Address
import java.net.NetworkInterface

class MainActivity : FlutterActivity() {
    companion object {
        private const val METHOD_CHANNEL = "com.privatedroid.companion/native"
        private const val EVENT_CHANNEL = "com.privatedroid.companion/events"
        private const val REQ_MEDIA_PROJECTION = 5001
        private const val REQ_SAF_TREE = 5002
    }

    private var pendingCaptureResult: MethodChannel.Result? = null
    private var pendingSafResult: MethodChannel.Result? = null
    private var authorizedTreeUri: Uri? = null
    private var eventSink: EventChannel.EventSink? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    MediaProjectionCaptureService.onFrameCaptured = { bytes ->
                        runOnUiThread {
                            eventSink?.success(
                                mapOf("type" to "frame", "bytes" to bytes)
                            )
                        }
                    }
                    PrivateDroidNotificationListener.onNotificationPostedCallback = { payload ->
                        runOnUiThread { eventSink?.success(payload) }
                    }
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                    MediaProjectionCaptureService.onFrameCaptured = null
                    PrivateDroidNotificationListener.onNotificationPostedCallback = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getDeviceStatus" -> result.success(collectDeviceStatus())
                    "requestScreenCapture" -> {
                        val mgr = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
                        pendingCaptureResult = result
                        startActivityForResult(mgr.createScreenCaptureIntent(), REQ_MEDIA_PROJECTION)
                    }
                    "stopScreenCapture" -> {
                        stopService(Intent(this, MediaProjectionCaptureService::class.java))
                        result.success(true)
                    }
                    "setMirrorControl" -> {
                        val action = call.argument<String>("action") ?: ""
                        val quality = call.argument<String>("quality") ?: "medium"
                        MediaProjectionCaptureService.qualityLevel = quality
                        if (action == "pause") MediaProjectionCaptureService.isPaused = true
                        if (action == "resume") MediaProjectionCaptureService.isPaused = false
                        if (action == "stop") {
                            stopService(Intent(this, MediaProjectionCaptureService::class.java))
                        }
                        result.success(true)
                    }
                    "getInstalledApps" -> result.success(listLaunchableApps())
                    "launchApp" -> {
                        val pkg = call.argument<String>("packageName") ?: ""
                        val launchIntent = packageManager.getLaunchIntentForPackage(pkg)
                        if (launchIntent != null) {
                            launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(launchIntent)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    }
                    "performTap" -> {
                        val x = call.argument<Double>("x") ?: 0.5
                        val y = call.argument<Double>("y") ?: 0.5
                        PrivateDroidAccessibilityService.instance?.performTap(x, y)
                        result.success(PrivateDroidAccessibilityService.isEnabled())
                    }
                    "performSwipe" -> {
                        val x1 = call.argument<Double>("x1") ?: 0.5
                        val y1 = call.argument<Double>("y1") ?: 0.5
                        val x2 = call.argument<Double>("x2") ?: 0.5
                        val y2 = call.argument<Double>("y2") ?: 0.5
                        val duration = (call.argument<Int>("durationMs") ?: 250).toLong()
                        PrivateDroidAccessibilityService.instance?.performSwipe(x1, y1, x2, y2, duration)
                        result.success(PrivateDroidAccessibilityService.isEnabled())
                    }
                    "performSystemKey" -> {
                        val action = call.argument<String>("action") ?: ""
                        PrivateDroidAccessibilityService.instance?.performSystemAction(action)
                        result.success(PrivateDroidAccessibilityService.isEnabled())
                    }
                    "performTextInput" -> {
                        val text = call.argument<String>("text") ?: ""
                        PrivateDroidAccessibilityService.instance?.performTextInput(text)
                        result.success(PrivateDroidAccessibilityService.isEnabled())
                    }
                    "dismissNotification" -> {
                        val id = call.argument<String>("id") ?: ""
                        PrivateDroidNotificationListener.instance?.dismissByKey(id)
                        result.success(true)
                    }
                    "openAccessibilitySettings" -> {
                        startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                        result.success(true)
                    }
                    "openNotificationSettings" -> {
                        startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                        result.success(true)
                    }
                    "openSafFolderPicker" -> {
                        pendingSafResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                            addFlags(
                                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
                            )
                        }
                        startActivityForResult(intent, REQ_SAF_TREE)
                    }
                    "listSafFiles" -> result.success(listSafEntries())
                    "readSafFileBase64" -> {
                        val uriStr = call.argument<String>("uri") ?: ""
                        result.success(readSafFileAsBase64(uriStr))
                    }
                    "writeSafFileBase64" -> {
                        val name = call.argument<String>("fileName") ?: "file.bin"
                        val data = call.argument<String>("base64Data") ?: ""
                        result.success(writeSafFileFromBase64(name, data))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_MEDIA_PROJECTION) {
            if (resultCode == Activity.RESULT_OK && data != null) {
                val serviceIntent = Intent(this, MediaProjectionCaptureService::class.java).apply {
                    putExtra(MediaProjectionCaptureService.EXTRA_RESULT_CODE, resultCode)
                    putExtra(MediaProjectionCaptureService.EXTRA_RESULT_DATA, data)
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    startForegroundService(serviceIntent)
                } else {
                    startService(serviceIntent)
                }
                pendingCaptureResult?.success(true)
            } else {
                pendingCaptureResult?.success(false)
            }
            pendingCaptureResult = null
        } else if (requestCode == REQ_SAF_TREE) {
            if (resultCode == Activity.RESULT_OK && data?.data != null) {
                val uri = data.data!!
                contentResolver.takePersistableUriPermission(
                    uri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                )
                authorizedTreeUri = uri
                pendingSafResult?.success(uri.toString())
            } else {
                pendingSafResult?.success(null)
            }
            pendingSafResult = null
        }
    }

    private fun collectDeviceStatus(): Map<String, Any> {
        val batteryIntent = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val level = batteryIntent?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = batteryIntent?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        val status = batteryIntent?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
        val isCharging = status == BatteryManager.BATTERY_STATUS_CHARGING ||
            status == BatteryManager.BATTERY_STATUS_FULL
        val pct = if (level >= 0 && scale > 0) (level * 100) / scale else 0

        val orientation = if (resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE) {
            "landscape"
        } else {
            "portrait"
        }

        return mapOf(
            "deviceName" to "${Build.MANUFACTURER} ${Build.MODEL}",
            "manufacturer" to Build.MANUFACTURER,
            "model" to Build.MODEL,
            "androidVersion" to "Android ${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})",
            "battery" to pct,
            "isCharging" to isCharging,
            "wifiName" to "Local Wi-Fi",
            "ipAddress" to getLocalIpAddress(),
            "orientation" to orientation,
            "screenWidth" to resources.displayMetrics.widthPixels,
            "screenHeight" to resources.displayMetrics.heightPixels,
            "permissions" to mapOf(
                "screen" to MediaProjectionCaptureService.isRunning,
                "accessibility" to PrivateDroidAccessibilityService.isEnabled(),
                "notifications" to (PrivateDroidNotificationListener.instance != null),
                "storage" to (authorizedTreeUri != null)
            )
        )
    }

    private fun getLocalIpAddress(): String {
        return try {
            NetworkInterface.getNetworkInterfaces().toList()
                .flatMap { it.inetAddresses.toList() }
                .firstOrNull { !it.isLoopbackAddress && it is Inet4Address }
                ?.hostAddress ?: "0.0.0.0"
        } catch (_: Exception) {
            "0.0.0.0"
        }
    }

    private fun listLaunchableApps(): List<Map<String, String>> {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val resolved = packageManager.queryIntentActivities(intent, 0)
        return resolved.mapNotNull { info ->
            val pkg = info.activityInfo.packageName
            if (pkg == packageName) return@mapNotNull null
            val label = info.loadLabel(packageManager).toString()
            mapOf("packageName" to pkg, "appName" to label)
        }.sortedBy { it["appName"]?.lowercase() }
    }

    private fun listSafEntries(): List<Map<String, Any>> {
        val treeUri = authorizedTreeUri ?: return emptyList()
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(
            treeUri,
            DocumentsContract.getTreeDocumentId(treeUri)
        )
        val entries = mutableListOf<Map<String, Any>>()
        contentResolver.query(
            childrenUri,
            arrayOf(
                DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                DocumentsContract.Document.COLUMN_DISPLAY_NAME,
                DocumentsContract.Document.COLUMN_MIME_TYPE,
                DocumentsContract.Document.COLUMN_SIZE
            ),
            null,
            null,
            null
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                val docId = cursor.getString(0)
                val name = cursor.getString(1) ?: "File"
                val mime = cursor.getString(2) ?: ""
                val size = cursor.getLong(3)
                val docUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, docId)
                entries.add(
                    mapOf(
                        "name" to name,
                        "uri" to docUri.toString(),
                        "isDirectory" to (mime == DocumentsContract.Document.MIME_TYPE_DIR),
                        "sizeBytes" to size
                    )
                )
            }
        }
        return entries
    }

    private fun readSafFileAsBase64(uriStr: String): String? {
        return try {
            val uri = Uri.parse(uriStr)
            contentResolver.openInputStream(uri)?.use { input ->
                Base64.encodeToString(input.readBytes(), Base64.NO_WRAP)
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun writeSafFileFromBase64(fileName: String, base64Data: String): Boolean {
        val treeUri = authorizedTreeUri ?: return false
        return try {
            val docId = DocumentsContract.getTreeDocumentId(treeUri)
            val parentDocUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, docId)
            val createdUri = DocumentsContract.createDocument(
                contentResolver,
                parentDocUri,
                "application/octet-stream",
                fileName
            ) ?: return false
            contentResolver.openOutputStream(createdUri)?.use { out ->
                out.write(Base64.decode(base64Data, Base64.DEFAULT))
            }
            true
        } catch (_: Exception) {
            false
        }
    }
}
