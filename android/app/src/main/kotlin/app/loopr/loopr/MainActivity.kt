package app.loopr.loopr

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val sharedText = SharedTextStream()
    private val worker = Executors.newSingleThreadExecutor()
    private val mediaAccess by lazy { MediaAccess(applicationContext.contentResolver) }
    private var pendingPick: MethodChannel.Result? = null
    private var handlePickedUri: (Uri) -> Any? = {}

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) sharedText.accept(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        sharedText.accept(intent)
    }

    override fun onDestroy() {
        worker.shutdown()
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "app.loopr/media").setMethodCallHandler(::handleMediaCall)
        EventChannel(messenger, "app.loopr/shared_text").setStreamHandler(sharedText)
    }

    private fun handleMediaCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pickFile" -> pickFile(result)
            "openText" -> openText(result)
            "saveText" -> saveText(call.argument<String>("name")!!, call.argument<String>("text")!!, result)
            "openFileDescriptor" -> respondFromWorker(result) {
                mediaAccess.openFileDescriptor(Uri.parse(call.argument<String>("uri")!!))
            }
            "closeFileDescriptor" -> respondFromWorker(result) {
                mediaAccess.closeFileDescriptor(call.argument<Int>("descriptor")!!)
                null
            }
            "setKeepScreenOn" -> {
                setKeepScreenOn(call.argument<Boolean>("enabled")!!)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun setKeepScreenOn(enabled: Boolean) {
        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (enabled) window.addFlags(flag) else window.clearFlags(flag)
    }

    private fun pickFile(result: MethodChannel.Result) {
        val request = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("*/*")
            .putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("audio/*", "video/*", "application/ogg"))
        askForUri(request, result, mediaAccess::describe)
    }

    private fun openText(result: MethodChannel.Result) {
        val request = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("*/*")
        askForUri(request, result, mediaAccess::readText)
    }

    private fun saveText(name: String, text: String, result: MethodChannel.Result) {
        val request = Intent(Intent.ACTION_CREATE_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("application/json")
            .putExtra(Intent.EXTRA_TITLE, name)
        askForUri(request, result) { uri -> mediaAccess.writeText(uri, text) }
    }

    private fun askForUri(request: Intent, result: MethodChannel.Result, handle: (Uri) -> Any?) {
        pendingPick?.success(null)
        pendingPick = result
        handlePickedUri = handle
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(request, PICK_FILE_REQUEST)
        } catch (error: ActivityNotFoundException) {
            pendingPick = null
            result.error("pickerUnavailable", error.message, null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != PICK_FILE_REQUEST) {
            @Suppress("DEPRECATION")
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = pendingPick ?: return
        pendingPick = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
        } else {
            respondFromWorker(result) { handlePickedUri(uri) }
        }
    }

    private fun respondFromWorker(result: MethodChannel.Result, work: () -> Any?) {
        worker.execute {
            try {
                val value = work()
                runOnUiThread { result.success(value) }
            } catch (error: MediaAccessException) {
                runOnUiThread { result.error(error.code, error.message, null) }
            } catch (error: Exception) {
                runOnUiThread { result.error("unknown", error.message, null) }
            }
        }
    }

    private companion object {
        const val PICK_FILE_REQUEST = 4201
    }
}
