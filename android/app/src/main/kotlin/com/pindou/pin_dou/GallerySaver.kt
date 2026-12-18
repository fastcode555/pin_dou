package com.pindou.pin_dou

import android.Manifest
import android.app.Activity
import android.content.ContentValues
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/**
 * Platform side of the `pindou/gallery` channel: `save` {name, mimeType, bytes} writes the image,
 * bytes as they are, to Pictures/拼豆图纸. Android 10+ goes through MediaStore and needs no
 * permission; older versions ask for storage access first.
 */
class GallerySaver(private val activity: Activity) {
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    /** A save waiting for the storage permission answer (Android 9 and older). */
    private var waiting: (() -> Unit)? = null
    private var denied: (() -> Unit)? = null

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method != "save") return@setMethodCallHandler result.notImplemented()
            val name = call.argument<String>("name")
            val mime = call.argument<String>("mimeType")
            val bytes = call.argument<ByteArray>("bytes")
            if (name == null || mime == null || bytes == null) {
                return@setMethodCallHandler result.error("bad_args", "name, mimeType and bytes are required", null)
            }
            val run = {
                io.execute {
                    try {
                        save(name, mime, bytes)
                        main.post { result.success(null) }
                    } catch (e: Exception) {
                        main.post { result.error("save_failed", e.message ?: e.toString(), null) }
                    }
                }
            }
            if (needsPermission()) {
                waiting = run
                denied = { result.error("permission_denied", "没有存储权限，无法保存到相册", null) }
                activity.requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), REQUEST)
            } else {
                run()
            }
        }
    }

    /** Forwarded from the activity. */
    fun onPermissionResult(requestCode: Int, grantResults: IntArray) {
        if (requestCode != REQUEST) return
        val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
        (if (granted) waiting else denied)?.invoke()
        waiting = null
        denied = null
    }

    fun close() = io.shutdown()

    private fun needsPermission() = Build.VERSION.SDK_INT < Build.VERSION_CODES.Q &&
        activity.checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED

    private fun save(name: String, mime: String, bytes: ByteArray) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = activity.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, name)
                put(MediaStore.Images.Media.MIME_TYPE, mime)
                put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/$FOLDER")
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
            val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("相册拒绝了新图片")
            try {
                resolver.openOutputStream(uri)?.use { it.write(bytes) } ?: throw IllegalStateException("无法写入相册")
                values.clear()
                values.put(MediaStore.Images.Media.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
            } catch (e: Exception) {
                resolver.delete(uri, null, null)
                throw e
            }
        } else {
            @Suppress("DEPRECATION")
            val dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES), FOLDER)
            if (!dir.exists() && !dir.mkdirs()) throw IllegalStateException("无法创建相册文件夹")
            val file = unique(dir, name)
            file.writeBytes(bytes)
            MediaScannerConnection.scanFile(activity, arrayOf(file.path), arrayOf(mime), null)
        }
    }

    /** `name`, or `stem (2).ext`, `stem (3).ext`… when it is taken. */
    private fun unique(dir: File, name: String): File {
        var file = File(dir, name)
        val dot = name.lastIndexOf('.')
        val stem = if (dot > 0) name.substring(0, dot) else name
        val ext = if (dot > 0) name.substring(dot) else ""
        var n = 2
        while (file.exists()) file = File(dir, "$stem ($n)$ext").also { n++ }
        return file
    }

    companion object {
        const val CHANNEL = "pindou/gallery"
        const val FOLDER = "拼豆图纸"
        private const val REQUEST = 0x6a11
    }
}
