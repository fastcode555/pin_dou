package com.pindou.pin_dou

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var segmenter: SubjectSegmenter? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        segmenter = SubjectSegmenter(applicationContext).also { it.register(flutterEngine.dartExecutor.binaryMessenger) }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        segmenter?.close()
        segmenter = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
