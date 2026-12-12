package com.ymltsh.sylphymusic

import android.app.Service
import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.Message
import android.os.Messenger
import android.os.Process
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

/** Non-exported process boundary lets disable release all Go threads and drivers. */
class OpenListProcessService : Service() {
    private val main = Handler(Looper.getMainLooper())
    private var terminating = false
    private var stopRequested = false
    private val inbox = Messenger(Handler(Looper.getMainLooper()) { message ->
        if (terminating || stopRequested) {
            reply(message, null, "OpenList 正在停止，请重试")
            return@Handler true
        }
        // Android recycles the incoming Message when this handler returns.
        val request = Message.obtain(message)
        val data = request.data
        val method = data.getString("method") ?: return@Handler true
        val args = data.keySet().filter { it != "method" }.associateWith { data.get(it) }
        val stopping = method == "shutdown" || (method == "enabled" && args["value"] == false)
        if (stopping) stopRequested = true
        OpenListHost.dispatch(method, args, object : MethodChannel.Result {
            private fun finish(result: Any?, error: String?) {
                // Older requests must not kill the process while an explicit
                // stop is draining listeners and checkpointing SQLite.
                val terminate = method == "shutdown" ||
                    (!OpenListHost.isEnabled() && (stopping || !stopRequested))
                if (terminate) terminating = true
                if (stopping) stopRequested = false
                reply(request, result, error, terminate)
                if (terminate) {
                    stopSelf()
                    main.postDelayed({ Process.killProcess(Process.myPid()) }, 200L)
                }
            }
            override fun success(result: Any?) { finish(result, null) }
            override fun error(code: String, error: String?, details: Any?) {
                finish(null, error ?: "OpenList 操作失败")
            }
            override fun notImplemented() { finish(null, "不支持的操作") }
        })
        true
    })
    override fun onCreate() { super.onCreate(); OpenListHost.bind(applicationContext) }
    override fun onBind(intent: Intent?): IBinder = inbox.binder
    private fun reply(request: Message, result: Any?, error: String?, terminate: Boolean = false) {
        val data = Bundle().apply {
            putBoolean("enabled", OpenListHost.isEnabled())
            putBoolean("terminating", terminate)
        }
        if (error != null) data.putString("error", error)
        else if (result is Map<*, *>) data.putString("map", JSONObject(result).toString())
        else if (result != null) data.putString("value", result.toString())
        runCatching { request.replyTo.send(Message.obtain(null, 1).apply { arg1 = request.arg1; this.data = data }) }
    }
}
