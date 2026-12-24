package id.jarwo.terminal

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileNotFoundException
import java.util.concurrent.Executors

/**
 * Documents for a session: picked by the owner and copied into the app's
 * cache to be sent, or fetched from the PC and kept in Downloads. No storage
 * permission: the system's picker and MediaStore give access to these alone.
 */
class PhoneFiles(private val activity: Activity) {
    private val pickRequest = 4210
    private val copying = Executors.newSingleThreadExecutor()
    private var pending: MethodChannel.Result? = null
    private var room = 1
    private var limit = 0L

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pick" -> pick(call, result)
            "save" -> inBackground(result) {
                save(File(call.argument<String>("path")!!), call.argument<String>("name")!!)
            }
            "open" -> show(call, result, Intent.ACTION_VIEW)
            "share" -> share(call, result)
            else -> result.notImplemented()
        }
    }

    private fun pick(call: MethodCall, result: MethodChannel.Result) {
        if (pending != null) {
            result.error("busy", "Pemilih file masih terbuka.", null)
            return
        }
        room = call.argument<Int>("max") ?: 1
        limit = call.argument<Number>("limit")?.toLong() ?: 0L
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            // Not narrowed by type: many providers call Markdown or CSV unknown.
            type = "*/*"
            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, room > 1)
        }
        pending = result
        try {
            activity.startActivityForResult(intent, pickRequest)
        } catch (error: ActivityNotFoundException) {
            pending = null
            result.error("missing", "Aplikasi file tidak ditemukan.", null)
        }
    }

    /** True when the answer was for this picker. */
    fun onResult(request: Int, code: Int, data: Intent?): Boolean {
        if (request != pickRequest) return false
        val result = pending ?: return true
        pending = null
        val clip = data?.clipData
        val uris = when {
            code != Activity.RESULT_OK -> emptyList()
            clip != null -> (0 until clip.itemCount).mapNotNull { clip.getItemAt(it).uri }
            else -> listOfNotNull(data?.data)
        }
        if (uris.isEmpty()) {
            result.error("cancelled", "Tidak ada file dipilih.", null)
            return true
        }
        inBackground(result) {
            // Copies of messages that were never sent.
            val old = System.currentTimeMillis() - 2 * 24 * 60 * 60 * 1000L
            File(activity.cacheDir, "send").listFiles()?.filter { it.lastModified() < old }?.forEach { it.delete() }
            mapOf("picked" to uris.size, "files" to uris.take(room).map { copy(it) })
        }
        return true
    }

    /** A copy in the cache; without `path` when it is over the limit. */
    private fun copy(uri: Uri): Map<String, Any> {
        val name = nameOf(uri)
        val folder = File(activity.cacheDir, "send").apply { mkdirs() }
        val target = File.createTempFile("file-", ".tmp", folder)
        var total = 0L
        try {
            val input = activity.contentResolver.openInputStream(uri)
                ?: throw FileNotFoundException()
            input.use { from ->
                target.outputStream().use { to ->
                    val buffer = ByteArray(64 * 1024)
                    while (true) {
                        val count = from.read(buffer)
                        if (count < 0) break
                        total += count
                        if (total > limit) break
                        to.write(buffer, 0, count)
                    }
                }
            }
        } catch (error: Exception) {
            target.delete()
            throw error
        }
        if (total > limit) {
            target.delete()
            return mapOf("name" to name, "size" to total)
        }
        return mapOf("name" to name, "size" to total, "path" to target.path)
    }

    private fun nameOf(uri: Uri): String {
        activity.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0)?.let { name -> return name } }
        return uri.lastPathSegment?.substringAfterLast('/') ?: "file"
    }

    private fun mimeOf(name: String): String? =
        MimeTypeMap.getSingleton().getMimeTypeFromExtension(name.substringAfterLast('.', "").lowercase())

    /** Moves a fetched file into Downloads and answers with its uri. */
    private fun save(file: File, name: String): String {
        val safe = cleanName(name)
        val uri = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = activity.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, safe)
                // An unknown kind keeps its name as it is only as plain bytes.
                put(MediaStore.Downloads.MIME_TYPE, mimeOf(safe) ?: "application/octet-stream")
                put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
            val made = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("Folder Unduhan tidak bisa ditulis.")
            try {
                resolver.openOutputStream(made).use { to ->
                    file.inputStream().use { it.copyTo(to ?: throw FileNotFoundException()) }
                }
                resolver.update(made, ContentValues().apply { put(MediaStore.Downloads.IS_PENDING, 0) }, null, null)
            } catch (error: Exception) {
                resolver.delete(made, null, null)
                throw error
            }
            made
        } else {
            // Before Android 10 Downloads needs a permission: the app's own folder does not.
            val folder = activity.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)
                ?: throw IllegalStateException("Penyimpanan HP tidak tersedia.")
            val stem = safe.substringBeforeLast('.')
            val ext = safe.substringAfterLast('.', "")
            val target = generateSequence(0) { it + 1 }
                .map { File(folder, if (it == 0) safe else "$stem ($it).$ext") }
                .first { !it.exists() }
            file.copyTo(target)
            FileProvider.getUriForFile(activity, "${activity.packageName}.images", target)
        }
        file.delete()
        return uri.toString()
    }

    /**
     * The share sheet shows a Downloads file as a bare number, so it gets a copy
     * under its own name. The copy before it is dropped.
     */
    private fun share(call: MethodCall, result: MethodChannel.Result) = copying.execute {
        val uri = Uri.parse(call.argument<String>("uri")!!)
        val named = try {
            val folder = File(activity.cacheDir, "share").apply { deleteRecursively(); mkdirs() }
            val copy = File(folder, cleanName(call.argument<String>("name") ?: "file"))
            activity.contentResolver.openInputStream(uri)!!.use { from -> copy.outputStream().use { from.copyTo(it) } }
            FileProvider.getUriForFile(activity, "${activity.packageName}.images", copy)
        } catch (error: Exception) {
            uri
        }
        activity.runOnUiThread { show(call, result, Intent.ACTION_SEND, named) }
    }

    private fun cleanName(name: String) = name.replace(Regex("[\\\\/:*?\"<>|\\u0000-\\u001f]"), "_")

    private fun show(
        call: MethodCall,
        result: MethodChannel.Result,
        action: String,
        uri: Uri = Uri.parse(call.argument<String>("uri")!!),
    ) {
        val name = call.argument<String>("name") ?: ""
        try {
            activity.contentResolver.openFileDescriptor(uri, "r")!!.close()
        } catch (error: Exception) {
            result.error("gone", "File sudah tidak ada di HP.", null)
            return
        }
        // Text kinds Android does not know still open in a text viewer.
        val mime = mimeOf(name) ?: if (call.argument<Boolean>("text") == true) "text/plain" else "application/octet-stream"
        val intent = Intent(action).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        if (action == Intent.ACTION_VIEW) {
            intent.setDataAndType(uri, mime)
        } else {
            intent.setType(mime).putExtra(Intent.EXTRA_STREAM, uri)
            intent.clipData = ClipData.newRawUri(name, uri)
        }
        try {
            activity.startActivity(if (action == Intent.ACTION_SEND) Intent.createChooser(intent, null) else intent)
            result.success(null)
        } catch (error: ActivityNotFoundException) {
            result.error("noapp", "Tidak ada aplikasi untuk membuka file ini.", null)
        }
    }

    private fun inBackground(result: MethodChannel.Result, work: () -> Any?) = copying.execute {
        try {
            val value = work()
            activity.runOnUiThread { result.success(value) }
        } catch (error: Exception) {
            activity.runOnUiThread { result.error("file", error.message ?: "File tidak bisa dibaca.", null) }
        }
    }
}
