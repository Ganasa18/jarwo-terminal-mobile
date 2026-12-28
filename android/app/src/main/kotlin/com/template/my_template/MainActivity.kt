package id.jarwo.terminal

import android.Manifest
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import android.os.ext.SdkExtensions
import android.provider.MediaStore
import android.provider.OpenableColumns
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File

class MainActivity : FlutterActivity() {
    private val imageChannel = "id.jarwo.terminal/images"
    private val pickImageRequest = 4201
    private val photoRequest = 4202
    private val cameraPermissionRequest = 4203
    private val maxImageBytes = 10 * 1024 * 1024

    /** Larger photos are scaled down: the agent reads them fine and cellular stays cheap. */
    private val maxSide = 2048
    private val reencodeAbove = 1536 * 1024
    private var pending: MethodChannel.Result? = null
    private var photoFile: File? = null

    private val backgroundChannel = "id.jarwo.terminal/background"
    private val notificationPermissionRequest = 4204
    private var background: MethodChannel? = null
    private val files = PhoneFiles(this)
    private val photos = PhonePhotos(this)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, imageChannel)
            .setMethodCallHandler { call, result -> handleImageCall(call, result) }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "id.jarwo.terminal/files")
            .setMethodCallHandler { call, result -> files.handle(call, result) }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "id.jarwo.terminal/photos")
            .setMethodCallHandler { call, result -> photos.handle(call, result) }
        Alerts.channels(this)
        background = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, backgroundChannel)
            .apply { setMethodCallHandler { call, result -> handleBackgroundCall(call, result) } }
    }

    /** A tapped "minta izin" notification while the app was already open. */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val action = takeNotificationAction(intent) ?: return
        background?.invokeMethod("action", action)
    }

    private fun takeNotificationAction(source: Intent?): Map<String, String>? {
        val session = source?.getStringExtra(Alerts.EXTRA_SESSION) ?: return null
        val action = mutableMapOf("id" to session)
        val permission = source.getStringExtra(Alerts.EXTRA_PERMISSION)
        val decision = source.getStringExtra(Alerts.EXTRA_DECISION)
        if (permission != null) action["permission_id"] = permission
        if (permission != null && decision != null &&
            NotificationActions.consume(session, permission, decision, source.getStringExtra(Alerts.EXTRA_NONCE))) {
            action["decision"] = decision
        }
        source.removeExtra(Alerts.EXTRA_SESSION)
        source.removeExtra(Alerts.EXTRA_PERMISSION)
        source.removeExtra(Alerts.EXTRA_DECISION)
        source.removeExtra(Alerts.EXTRA_NONCE)
        return action
    }

    private fun handleBackgroundCall(call: MethodCall, result: MethodChannel.Result) {
        val text = call.argument<String>("text") ?: ""
        val session = call.argument<String>("id") ?: ""
        when (call.method) {
            "start" -> try {
                ContextCompat.startForegroundService(
                    this,
                    Intent(this, BackgroundService::class.java).putExtra("text", text),
                )
                result.success(true)
            } catch (error: Exception) {
                // Android refuses a start from the background; the next resume retries.
                result.success(false)
            }
            "status" -> {
                Alerts.status(this, text)
                result.success(null)
            }
            "stop" -> result.success(stopService(Intent(this, BackgroundService::class.java)))
            "ask" -> {
                Alerts.ask(this, session, call.argument<String>("title") ?: "", text)
                result.success(null)
            }
            "notify" -> result.success(Alerts.notify(this, session,
                call.argument<String>("title") ?: "", text,
                call.argument<String>("kind") ?: "question",
                call.argument<String>("permission_id"),
                call.argument<List<String>>("options") ?: emptyList()))
            "initialAction" -> result.success(takeNotificationAction(intent))
            "clear" -> {
                Alerts.clear(this, session)
                result.success(null)
            }
            "requestPermission" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                    checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
                ) {
                    requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), notificationPermissionRequest)
                }
                result.success(null)
            }
            // The app was started by tapping a notification.
            "initialSession" -> {
                result.success(intent?.getStringExtra(Alerts.EXTRA_SESSION))
                intent?.removeExtra(Alerts.EXTRA_SESSION)
            }
            else -> result.notImplemented()
        }
    }

    private fun handleImageCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "pasteImage") {
            pasteImage(result)
            return
        }
        // Chosen in the app's own strip of photos.
        if (call.method == "readPhotos") {
            val ids = call.argument<List<Number>>("ids") ?: emptyList()
            photos.inBackground(result) { ids.map { readImage(photos.uriOf(it)) } }
            return
        }
        if (call.method != "pickImages" && call.method != "takePhoto") {
            result.notImplemented()
            return
        }
        if (pending != null) {
            result.error("busy", "Pemilih gambar masih terbuka.", null)
            return
        }
        pending = result
        if (call.method == "pickImages") {
            pickImages(call.argument<Int>("max") ?: 1)
        } else if (checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) {
            takePhoto()
        } else {
            requestPermissions(arrayOf(Manifest.permission.CAMERA), cameraPermissionRequest)
        }
    }

    private fun photoPickerAvailable(): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU ||
            (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
                SdkExtensions.getExtensionVersion(Build.VERSION_CODES.R) >= 2)

    private fun pickImages(max: Int) {
        val intent = if (photoPickerAvailable()) {
            Intent(MediaStore.ACTION_PICK_IMAGES).apply {
                type = "image/*"
                if (max > 1) putExtra(MediaStore.EXTRA_PICK_IMAGES_MAX, max)
            }
        } else {
            Intent(Intent.ACTION_GET_CONTENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "image/*"
                putExtra(Intent.EXTRA_ALLOW_MULTIPLE, max > 1)
            }
        }
        launch(intent, pickImageRequest)
    }

    private fun takePhoto() {
        val file = File(cacheDir, "camera").apply { mkdirs() }
            .let { File(it, "foto-${System.currentTimeMillis()}.jpg") }
        photoFile = file
        val uri = FileProvider.getUriForFile(this, "$packageName.images", file)
        val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
            putExtra(MediaStore.EXTRA_OUTPUT, uri)
            addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        launch(intent, photoRequest)
    }

    private fun launch(intent: Intent, request: Int) {
        try {
            startActivityForResult(intent, request)
        } catch (error: ActivityNotFoundException) {
            finish("missing", "Aplikasi kamera/galeri tidak ditemukan.")
        }
    }

    private fun finish(code: String, message: String) {
        pending?.error(code, message, null)
        pending = null
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (photos.onPermission(requestCode) || requestCode != cameraPermissionRequest) return
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            takePhoto()
        } else {
            finish("permission", "Izin kamera ditolak.")
        }
    }

    private fun pasteImage(result: MethodChannel.Result) {
        try {
            val clipboard = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
            val clip = clipboard.primaryClip
                ?: throw IllegalArgumentException("Clipboard tidak berisi gambar.")
            val item = (0 until clip.itemCount)
                .asSequence()
                .map { clip.getItemAt(it) }
                .firstOrNull { it.uri != null || it.intent?.data != null }
                ?: throw IllegalArgumentException("Clipboard tidak berisi gambar.")
            val uri = item.uri ?: item.intent?.data
                ?: throw IllegalArgumentException("Clipboard tidak berisi gambar.")
            result.success(listOf(readImage(uri)))
        } catch (error: Exception) {
            result.error("clipboard", error.message ?: "Gambar clipboard tidak bisa dibaca.", null)
        }
    }

    @Deprecated("Deprecated in Android SDK, retained for FlutterActivity compatibility")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (files.onResult(requestCode, resultCode, data)) return
        if (requestCode != pickImageRequest && requestCode != photoRequest) return
        val result = pending ?: return
        pending = null
        if (resultCode != Activity.RESULT_OK) {
            photoFile?.delete()
            result.error("cancelled", "Pemilihan gambar dibatalkan.", null)
            return
        }
        try {
            val images = if (requestCode == photoRequest) {
                val file = photoFile ?: throw IllegalArgumentException("Foto tidak tersimpan.")
                photoFile = null
                listOf(readImage(Uri.fromFile(file), file.name)).also { file.delete() }
            } else {
                val clip = data?.clipData
                val uris = if (clip != null) {
                    (0 until clip.itemCount).mapNotNull { clip.getItemAt(it).uri }
                } else {
                    listOfNotNull(data?.data)
                }
                uris.map { readImage(it) }
            }
            if (images.isEmpty()) {
                result.error("cancelled", "Tidak ada gambar dipilih.", null)
            } else {
                result.success(images)
            }
        } catch (error: Exception) {
            result.error("read", error.message ?: "Gambar tidak bisa dibaca.", null)
        }
    }

    private fun readImage(uri: Uri, name: String? = null): Map<String, Any> {
        val mime = if (uri.scheme == "file") "image/jpeg" else contentResolver.getType(uri) ?: "image/jpeg"
        if (!mime.startsWith("image/")) {
            throw IllegalArgumentException("File yang dipilih bukan gambar.")
        }
        val bytes = readBytes(uri)
        val label = name ?: displayName(uri)
        val smaller = if (mime == "image/gif") null else shrink(bytes)
        if (smaller != null) {
            return mapOf("name" to label.substringBeforeLast('.') + ".jpg", "mime" to "image/jpeg", "bytes" to smaller)
        }
        if (bytes.size > maxImageBytes) {
            throw IllegalArgumentException("Ukuran gambar maksimal 10 MB.")
        }
        return mapOf("name" to label, "mime" to mime, "bytes" to bytes)
    }

    private fun readBytes(uri: Uri): ByteArray {
        val output = ByteArrayOutputStream()
        contentResolver.openInputStream(uri).use { input ->
            if (input == null) throw IllegalArgumentException("Gambar tidak bisa dibuka.")
            val buffer = ByteArray(8192)
            var total = 0
            while (true) {
                val count = input.read(buffer)
                if (count < 0) break
                total += count
                // Room for a large camera photo that is scaled down below.
                if (total > maxImageBytes * 4) {
                    throw IllegalArgumentException("Ukuran gambar terlalu besar.")
                }
                output.write(buffer, 0, count)
            }
        }
        return output.toByteArray()
    }

    /** A JPEG at most maxSide wide/high, upright, or null when the original is already small. */
    private fun shrink(bytes: ByteArray): ByteArray? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
        val side = maxOf(bounds.outWidth, bounds.outHeight)
        if (side <= 0 || (side <= maxSide && bytes.size <= reencodeAbove)) return null
        var sample = 1
        while (side / (sample * 2) >= maxSide) sample *= 2
        val decoded = BitmapFactory.decodeByteArray(
            bytes, 0, bytes.size, BitmapFactory.Options().apply { inSampleSize = sample },
        ) ?: return null
        val scale = minOf(1f, maxSide.toFloat() / maxOf(decoded.width, decoded.height))
        val matrix = Matrix().apply {
            postScale(scale, scale)
            postRotate(rotation(bytes))
        }
        val upright = Bitmap.createBitmap(decoded, 0, 0, decoded.width, decoded.height, matrix, true)
        val out = ByteArrayOutputStream()
        upright.compress(Bitmap.CompressFormat.JPEG, 85, out)
        if (upright !== decoded) upright.recycle()
        decoded.recycle()
        return out.toByteArray()
    }

    private fun rotation(bytes: ByteArray): Float = try {
        rotationOf(ExifInterface(bytes.inputStream()))
    } catch (error: Exception) {
        0f
    }

    private fun displayName(uri: Uri): String {
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val index = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (index >= 0) return cursor.getString(index)
                }
            }
        return uri.lastPathSegment?.substringAfterLast('/') ?: "gambar-hp.jpg"
    }
}
