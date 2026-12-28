package id.jarwo.terminal

import android.Manifest
import android.app.Activity
import android.content.ContentUris
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.provider.Settings
import android.util.Size
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.FileNotFoundException
import java.util.concurrent.Executors

/**
 * The phone's own pictures for the strip in the + sheet, newest first, read a
 * page at a time. Only here does the app ask to read photos; the gallery
 * button uses the system's picker and needs no permission.
 */
class PhonePhotos(private val activity: Activity) {
    private val permissionRequest = 4205
    private val reading = Executors.newFixedThreadPool(3)
    private val photos = MediaStore.Images.Media.EXTERNAL_CONTENT_URI
    private var pending: MethodChannel.Result? = null

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "access" -> result.success(access())
            "ask" -> ask(result)
            "settings" -> {
                activity.startActivity(
                    Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", activity.packageName, null)),
                )
                result.success(null)
            }
            "page" -> inBackground(result) {
                page(call.argument<Int>("offset") ?: 0, call.argument<Int>("count") ?: 1)
            }
            "thumbnail" -> inBackground(result) {
                thumbnail(uriOf(call.argument<Number>("id")!!), call.argument<Int>("size") ?: 256)
            }
            else -> result.notImplemented()
        }
    }

    fun uriOf(id: Number): Uri = ContentUris.withAppendedId(photos, id.toLong())

    /** Runs [work] off the main thread and answers on it. */
    fun inBackground(result: MethodChannel.Result, work: () -> Any?) = reading.execute {
        try {
            val value = work()
            activity.runOnUiThread { result.success(value) }
        } catch (error: Exception) {
            activity.runOnUiThread { result.error("read", error.message ?: "Gambar tidak bisa dibaca.", null) }
        }
    }

    private fun granted(permission: String) =
        activity.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

    /** Since Android 14 the owner may allow only the photos they chose: "some". */
    private fun access(): String = when {
        Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ->
            if (granted(Manifest.permission.READ_EXTERNAL_STORAGE)) "all" else "none"
        granted(Manifest.permission.READ_MEDIA_IMAGES) -> "all"
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE &&
            granted(Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED) -> "some"
        else -> "none"
    }

    private fun ask(result: MethodChannel.Result) {
        if (pending != null) {
            result.success(access())
            return
        }
        pending = result
        activity.requestPermissions(
            when {
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE -> arrayOf(
                    Manifest.permission.READ_MEDIA_IMAGES,
                    Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED,
                )
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU ->
                    arrayOf(Manifest.permission.READ_MEDIA_IMAGES)
                else -> arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE)
            },
            permissionRequest,
        )
    }

    /** True when the answer was for this permission. */
    fun onPermission(request: Int): Boolean {
        if (request != permissionRequest) return false
        val now = access()
        val permission = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            Manifest.permission.READ_MEDIA_IMAGES
        } else {
            Manifest.permission.READ_EXTERNAL_STORAGE
        }
        // Refused for good: Android shows no dialog any more, only its settings help.
        val blocked = now == "none" && !activity.shouldShowRequestPermissionRationale(permission)
        pending?.success(if (blocked) "blocked" else now)
        pending = null
        return true
    }

    private fun page(offset: Int, count: Int): List<Long> {
        val ids = mutableListOf<Long>()
        activity.contentResolver.query(
            photos,
            arrayOf(MediaStore.Images.Media._ID),
            null,
            null,
            "${MediaStore.Images.Media.DATE_ADDED} DESC, ${MediaStore.Images.Media._ID} DESC",
        )?.use { cursor ->
            if (cursor.moveToPosition(offset)) {
                do ids.add(cursor.getLong(0)) while (ids.size < count && cursor.moveToNext())
            }
        }
        return ids
    }

    private fun thumbnail(uri: Uri, size: Int): ByteArray {
        val small = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            activity.contentResolver.loadThumbnail(uri, Size(size, size), null)
        } else {
            decodeSmall(uri, size)
        }
        val out = ByteArrayOutputStream()
        small.compress(Bitmap.CompressFormat.JPEG, 85, out)
        small.recycle()
        return out.toByteArray()
    }

    /** Before Android 10 there is no thumbnail with the photo's rotation applied. */
    private fun decodeSmall(uri: Uri, size: Int): Bitmap {
        fun open() = activity.contentResolver.openInputStream(uri) ?: throw FileNotFoundException()
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        open().use { BitmapFactory.decodeStream(it, null, options) }
        var sample = 1
        while (minOf(options.outWidth, options.outHeight) / (sample * 2) >= size) sample *= 2
        val decoded = open().use {
            BitmapFactory.decodeStream(it, null, BitmapFactory.Options().apply { inSampleSize = sample })
        } ?: throw FileNotFoundException()
        val turn = try {
            open().use { rotationOf(ExifInterface(it)) }
        } catch (error: Exception) {
            0f
        }
        if (turn == 0f) return decoded
        val matrix = Matrix().apply { postRotate(turn) }
        return Bitmap.createBitmap(decoded, 0, 0, decoded.width, decoded.height, matrix, true)
            .also { decoded.recycle() }
    }
}

internal fun rotationOf(exif: ExifInterface): Float =
    when (exif.getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)) {
        ExifInterface.ORIENTATION_ROTATE_90 -> 90f
        ExifInterface.ORIENTATION_ROTATE_180 -> 180f
        ExifInterface.ORIENTATION_ROTATE_270 -> 270f
        else -> 0f
    }
