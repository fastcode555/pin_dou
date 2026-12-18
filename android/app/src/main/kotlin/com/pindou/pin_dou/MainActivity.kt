package com.pindou.pin_dou

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var segmenter: SubjectSegmenter? = null
    private var gallery: GallerySaver? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        segmenter = SubjectSegmenter(applicationContext).also { it.register(messenger) }
        gallery = GallerySaver(this).also { it.register(messenger) }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        segmenter?.close()
        segmenter = null
        gallery?.close()
        gallery = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        gallery?.onPermissionResult(requestCode, grantResults)
    }
}
