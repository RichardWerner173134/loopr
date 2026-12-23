package app.loopr.loopr

import android.content.Intent
import io.flutter.plugin.common.EventChannel

class SharedTextStream : EventChannel.StreamHandler {
    private val undelivered = mutableListOf<String>()
    private var sink: EventChannel.EventSink? = null

    fun accept(intent: Intent?) {
        if (intent?.action != Intent.ACTION_SEND || intent.type != "text/plain") return
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        val text = intent.getStringExtra(Intent.EXTRA_TEXT) ?: return
        sink?.success(text) ?: undelivered.add(text)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        undelivered.forEach(events::success)
        undelivered.clear()
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }
}
