package id.jarwo.terminal

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.net.Uri
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

/**
 * Keeps the app's process, and with it the PC connection, alive while the
 * app is in the background, so an agent asking for permission still reaches
 * the phone. It stops with the app's task: swiping the app away ends it.
 */
class BackgroundService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val notification = Alerts.ongoing(this, intent?.getStringExtra("text") ?: Alerts.words(this, "Tersambung ke PC", "Connected to the PC"))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                Alerts.ONGOING_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_REMOTE_MESSAGING,
            )
        } else {
            startForeground(Alerts.ONGOING_ID, notification)
        }
        running = true
        // Restarted without the app, the service would hold no connection.
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        running = false
        super.onDestroy()
    }

    companion object {
        var running = false
            private set
    }
}

/** The connection notification and one "minta izin" notification per session. */
object Alerts {
    const val ONGOING_ID = 1
    const val EXTRA_SESSION = "session"
    const val EXTRA_PERMISSION = "permission_id"
    const val EXTRA_DECISION = "decision"
    const val EXTRA_NONCE = "action_nonce"
    private const val ASK_ID = 2
    private const val CONNECTION = "connection"
    private const val ASK = "ask"

    /** The language chosen in the app (`_languageKey` in lib/app.dart). */
    fun words(context: Context, indonesian: String, english: String): String {
        val saved = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        return if (saved.getString("flutter.jarwo_terminal.interface_language", null) == "en") english else indonesian
    }

    fun channels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(CONNECTION, words(context, "Koneksi ke PC", "Connection to the PC"), NotificationManager.IMPORTANCE_LOW).apply {
                description = words(context, "Tetap tersambung ke PC saat app di latar.", "Stays connected to the PC while the app is in the background.")
                setShowBadge(false)
            },
        )
        manager.createNotificationChannel(
            NotificationChannel(ASK, words(context, "Agen minta izin", "Agents asking for permission"), NotificationManager.IMPORTANCE_HIGH).apply {
                description = words(context, "Saat agen menunggu jawaban izin dari pemilik.", "When an agent waits for the owner to allow something.")
            },
        )
    }

    fun ongoing(context: Context, text: String) =
        NotificationCompat.Builder(context, CONNECTION)
            .setSmallIcon(android.R.drawable.stat_notify_sync_noanim)
            .setContentTitle("Jarwo Terminal")
            .setContentText(text)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setContentIntent(open(context, null))
            .build()

    /** Updates the connection notification; nothing while the service is off. */
    fun status(context: Context, text: String) {
        if (BackgroundService.running) post(context, null, ONGOING_ID, ongoing(context, text))
    }

    fun ask(context: Context, session: String, title: String, text: String) {
        notify(context, session, title, text, "question", null, emptyList())
    }

    fun notify(context: Context, session: String, title: String, text: String,
               kind: String, permission: String?, options: List<String>): Boolean {
        if (!NotificationManagerCompat.from(context).areNotificationsEnabled()) return false
        val builder = NotificationCompat.Builder(context, ASK)
            .setSmallIcon(android.R.drawable.stat_sys_warning)
            .setContentTitle(title)
            .setContentText(text)
            .setStyle(NotificationCompat.BigTextStyle().bigText(text))
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(open(context, session, permission))
        if (kind == "permission" && !permission.isNullOrEmpty()) {
            if (options.contains("allow")) builder.addAction(0, words(context, "Izinkan", "Allow"), open(context, session, permission, "allow"))
            if (options.contains("deny")) builder.addAction(0, words(context, "Tolak", "Deny"), open(context, session, permission, "deny"))
            builder.addAction(0, words(context, "Buka", "Open"), open(context, session, permission))
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = context.getSystemService(NotificationManager::class.java).getNotificationChannel(ASK)
            if (channel?.importance == NotificationManager.IMPORTANCE_NONE) return false
        }
        return post(context, if (permission.isNullOrEmpty()) session else "permission:$permission", ASK_ID, builder.build())
    }

    fun clear(context: Context, session: String) {
        if (session.startsWith("permission:")) NotificationActions.clear(session.removePrefix("permission:"))
        NotificationManagerCompat.from(context).cancel(session, ASK_ID)
    }

    private fun post(context: Context, tag: String?, id: Int, notification: android.app.Notification): Boolean {
        return try {
            NotificationManagerCompat.from(context).notify(tag, id, notification)
            true
        } catch (error: SecurityException) {
            // Notifications not allowed: the session list still shows the ask.
            false
        }
    }

    /** Opens the app, on [session] when given. */
    private fun open(context: Context, session: String?, permission: String? = null, decision: String? = null): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = if (session == null) Intent.ACTION_MAIN else "id.jarwo.terminal.OPEN_SESSION"
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            if (session != null) putExtra(EXTRA_SESSION, session)
            if (permission != null) putExtra(EXTRA_PERMISSION, permission)
            if (decision != null && session != null && permission != null) {
                putExtra(EXTRA_DECISION, decision)
                putExtra(EXTRA_NONCE, NotificationActions.issue(session, permission, decision))
            }
            data = Uri.Builder().scheme("jarwo").authority("session").appendPath(session ?: "")
                .appendPath(permission ?: "").appendPath(decision ?: "open").build()
        }
        return PendingIntent.getActivity(
            context,
            session?.hashCode() ?: 0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
