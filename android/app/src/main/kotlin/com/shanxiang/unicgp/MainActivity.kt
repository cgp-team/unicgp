package com.shanxiang.buspost

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.Locale

class MainActivity : FlutterActivity() {
    private val speechChannelName = "com.shanxiang.buspost/speech"
    private val evidenceChannelName = "com.shanxiang.buspost/evidence"
    private val audioPermissionRequest = 7301
    private val imageRequest = 7302
    private var recognizer: SpeechRecognizer? = null
    private var pendingResult: MethodChannel.Result? = null
    private var pendingImageResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, speechChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isAvailable" -> result.success(
                        SpeechRecognizer.isRecognitionAvailable(this)
                    )
                    "listen" -> requestListening(result)
                    "cancel" -> {
                        pendingResult?.success(null)
                        pendingResult = null
                        recognizer?.cancel()
                        recognizer?.destroy()
                        recognizer = null
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, evidenceChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickImage" -> pickImage(result)
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.shanxiang.buspost/share")
            .setMethodCallHandler { call, result ->
                if (call.method != "shareText") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val text = call.argument<String>("text")?.trim().orEmpty()
                if (text.isEmpty()) {
                    result.error("empty_content", "Nothing to share", null)
                    return@setMethodCallHandler
                }
                val sendIntent = Intent(Intent.ACTION_SEND).apply {
                    type = "text/plain"
                    putExtra(Intent.EXTRA_TEXT, text)
                }
                try {
                    startActivity(Intent.createChooser(sendIntent, "分享掌上客货邮"))
                    result.success(true)
                } catch (_: ActivityNotFoundException) {
                    result.error("unavailable", "No share target is available", null)
                }
            }
    }

    private fun requestListening(result: MethodChannel.Result) {
        if (pendingResult != null) {
            result.error("in_progress", "Speech recognition is already running", null)
            return
        }
        if (!SpeechRecognizer.isRecognitionAvailable(this)) {
            result.error("unavailable", "No speech recognition service", null)
            return
        }
        if (
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            checkSelfPermission(Manifest.permission.RECORD_AUDIO) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            pendingResult = result
            requestPermissions(
                arrayOf(Manifest.permission.RECORD_AUDIO),
                audioPermissionRequest
            )
            return
        }
        pendingResult = result
        startListening()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != audioPermissionRequest) return
        if (
            grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        ) {
            startListening()
        } else {
            pendingResult?.error("permission_denied", "Microphone permission denied", null)
            pendingResult = null
        }
    }

    private fun startListening() {
        val callback = pendingResult ?: return
        try {
            recognizer?.destroy()
            recognizer = SpeechRecognizer.createSpeechRecognizer(this).apply {
                setRecognitionListener(object : RecognitionListener {
                    override fun onReadyForSpeech(params: Bundle?) = Unit
                    override fun onBeginningOfSpeech() = Unit
                    override fun onRmsChanged(rmsdB: Float) = Unit
                    override fun onBufferReceived(buffer: ByteArray?) = Unit
                    override fun onEndOfSpeech() = Unit
                    override fun onPartialResults(partialResults: Bundle?) = Unit
                    override fun onEvent(eventType: Int, params: Bundle?) = Unit

                    override fun onResults(results: Bundle?) {
                        val text = results
                            ?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                            ?.firstOrNull()
                        pendingResult?.success(text)
                        pendingResult = null
                        recognizer?.destroy()
                        recognizer = null
                    }

                    override fun onError(error: Int) {
                        pendingResult?.error(
                            "recognition_$error",
                            "Speech recognition failed",
                            null
                        )
                        pendingResult = null
                        recognizer?.destroy()
                        recognizer = null
                    }
                })
                startListening(
                    Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                        putExtra(
                            RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                            RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
                        )
                        putExtra(
                            RecognizerIntent.EXTRA_LANGUAGE,
                            Locale.SIMPLIFIED_CHINESE.toLanguageTag()
                        )
                        putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, false)
                        putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
                    }
                )
            }
        } catch (_: SecurityException) {
            callback.error("permission_denied", "Microphone permission denied", null)
            pendingResult = null
        } catch (_: RuntimeException) {
            callback.error("unavailable", "Speech recognition could not start", null)
            pendingResult = null
        }
    }

    private fun pickImage(result: MethodChannel.Result) {
        if (pendingImageResult != null) {
            result.error("in_progress", "An image picker is already open", null)
            return
        }
        pendingImageResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            type = "image/*"
            addCategory(Intent.CATEGORY_OPENABLE)
        }
        try {
            startActivityForResult(intent, imageRequest)
        } catch (_: ActivityNotFoundException) {
            pendingImageResult = null
            result.error("unavailable", "No image picker is available", null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != imageRequest) return
        val callback = pendingImageResult ?: return
        pendingImageResult = null
        if (resultCode != RESULT_OK || data?.data == null) {
            callback.success(null)
            return
        }
        try {
            val input = contentResolver.openInputStream(data.data!!)
            if (input == null) {
                callback.error("read_failed", "The selected image cannot be opened", null)
                return
            }
            val target = File(cacheDir, "image-${System.currentTimeMillis()}.jpg")
            input.use { source ->
                target.outputStream().use { output -> source.copyTo(output) }
            }
            callback.success(target.absolutePath)
        } catch (_: Exception) {
            callback.error("read_failed", "The selected image cannot be copied", null)
        }
    }

    override fun onDestroy() {
        pendingResult?.success(null)
        pendingResult = null
        pendingImageResult?.success(null)
        pendingImageResult = null
        recognizer?.destroy()
        super.onDestroy()
    }
}
