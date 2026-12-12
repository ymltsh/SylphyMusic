package com.ymltsh.sylphymusic

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.Message
import android.os.Messenger
import android.os.RemoteException
import android.os.SystemClock
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

/** IPC client only: Go is loaded exclusively in the :openlist service process. */
internal object OpenListRuntime {
    const val BASE = "http://127.0.0.1:10486"
    const val CHANNEL = "music.sylphy/openlist_lite"
    private val main = Handler(Looper.getMainLooper())
    private var app: Context? = null
    private var remote: Messenger? = null
    private var remoteBinder: IBinder? = null
    private var connection: ServiceConnection? = null
    private var retiringBinder: IBinder? = null
    private var closingId: Int? = null
    private var nextId = 0
    private var disabled = false
    private var lastMode = "smart"
    private data class Request(val method: String, val args: Map<String, Any?>, val callback: MethodChannel.Result)
    private val pending = mutableMapOf<Int, Request>()
    private val outgoing = mutableListOf<Int>()
    private val replies = Messenger(Handler(Looper.getMainLooper()) { message ->
        val request = pending.remove(message.arg1) ?: return@Handler true
        if (closingId == message.arg1) closingId = null
        val data = message.data
        val terminating = data.getBoolean("terminating")
        if (data.containsKey("enabled")) disabled = !data.getBoolean("enabled")
        val error = data.getString("error")
        if (error != null) {
            if (terminating) {
                retireBinder()
                fail("OpenList 服务已停止")
            }
            request.callback.error("openlist_error", error, null)
        } else {
            val result: Any? = if (data.containsKey("map")) {
                val json = JSONObject(data.getString("map")!!)
                json.keys().asSequence().associateWith { json.get(it) }
            } else data.getString("value")
            if (result is Map<*, *>) {
                if (result.containsKey("enabled")) disabled = result["enabled"] == false
                if (result["mode"] is String) lastMode = result["mode"] as String
            }
            if (request.method == "mode") lastMode = request.args["value"] as String
            if (request.method == "enabled") disabled = request.args["value"] == false
            if (request.method == "openUi") {
                app!!.startActivity(Intent(app, OpenListWebActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            }
            if (terminating) {
                retireBinder()
                fail("OpenList 服务已停止")
            }
            request.callback.success(result)
        }
        true
    })
    private fun newConnection() = object : ServiceConnection {
        override fun onServiceConnected(name: ComponentName, binder: IBinder) {
            if (connection !== this) return
            remoteBinder = binder
            remote = Messenger(binder)
            val ids = outgoing.toList()
            outgoing.clear()
            ids.forEach { send(it) }
        }
        override fun onServiceDisconnected(name: ComponentName) {
            if (connection === this) fail("OpenList 服务已停止")
        }
        override fun onBindingDied(name: ComponentName) {
            if (connection === this) fail("OpenList 服务进程已退出")
        }
        override fun onNullBinding(name: ComponentName) {
            if (connection === this) fail("无法连接 OpenList 服务")
        }
    }
    fun bind(context: Context) { app = context.applicationContext }

    // Keep the old Binder after unbinding until its process really dies.
    private fun retireBinder() {
        val binder = remoteBinder ?: return
        retiringBinder = binder
        try {
            binder.linkToDeath({
                main.post {
                    if (retiringBinder === binder) retiringBinder = null
                }
            }, 0)
        } catch (_: RemoteException) {
            retiringBinder = null
        }
    }

    private fun disconnect() {
        remote = null
        remoteBinder = null
        val old = connection
        connection = null
        if (old != null) runCatching { app!!.unbindService(old) }
    }
    private fun fail(message: String) {
        disconnect()
        closingId = null
        val callbacks = pending.values.toList()
        pending.clear()
        outgoing.clear()
        callbacks.forEach { it.callback.error("openlist_error", message, null) }
    }
    private fun send(id: Int) {
        val request = pending[id] ?: return
        try {
            val data = Bundle().apply {
                putString("method", if (request.method == "openUi") "ensure" else request.method)
                request.args.forEach { (key, value) ->
                    when (value) {
                        is String -> putString(key, value)
                        is Boolean -> putBoolean(key, value)
                    }
                }
            }
            remote!!.send(Message.obtain(null, 1).apply { arg1 = id; this.data = data; replyTo = replies })
        } catch (_: Exception) { fail("无法连接 OpenList 服务，请重试") }
    }
    fun dispatch(method: String, args: Map<String, Any?>, callback: MethodChannel.Result) {
        dispatchUntil(method, args, callback, SystemClock.uptimeMillis() + 60_000L)
    }

    private fun dispatchUntil(
        method: String,
        args: Map<String, Any?>,
        callback: MethodChannel.Result,
        deadline: Long,
    ) {
        main.post {
            if (retiringBinder?.isBinderAlive == false) retiringBinder = null
            if (closingId != null || retiringBinder != null) {
                if (SystemClock.uptimeMillis() >= deadline) {
                    callback.error("openlist_error", "OpenList 停止超时，请重试", null)
                } else {
                    main.postDelayed({ dispatchUntil(method, args, callback, deadline) }, 100L)
                }
                return@post
            }
            if (disabled && method == "status") {
                callback.success(mapOf("enabled" to false, "running" to false, "mode" to lastMode, "url" to BASE, "leaseCount" to 0))
                return@post
            }
            if (disabled && method in setOf("ensure", "acquire", "openUi", "mode")) {
                callback.error("openlist_error", "OpenList 已关闭，请在网盘设置中启用", null)
                return@post
            }
            if (remote == null && method == "release") {
                callback.success(null)
                return@post
            }
            val id = ++nextId
            pending[id] = Request(method, args, callback)
            if (method == "shutdown" || (method == "enabled" && args["value"] == false) ||
                (disabled && method != "enabled")
            ) closingId = id
            main.postDelayed({
                val request = pending[id]
                if (request != null) {
                    if (closingId == id && remoteBinder != null) {
                        // Still consume the eventual stop acknowledgement or death.
                        pending[id] = request.copy(callback = ignored)
                    } else {
                        pending.remove(id)
                        outgoing.remove(id)
                        if (closingId == id) closingId = null
                        if (pending.isEmpty()) disconnect()
                    }
                    callback.error("openlist_error", "OpenList 请求超时，请重试", null)
                }
            }, (deadline - SystemClock.uptimeMillis()).coerceAtLeast(1L))
            if (remote != null) send(id) else {
                outgoing.add(id)
                if (connection == null) {
                    val current = newConnection()
                    connection = current
                    try {
                        check(app!!.bindService(Intent(app, OpenListProcessService::class.java), current, Context.BIND_AUTO_CREATE))
                    } catch (_: Exception) { fail("无法启动 OpenList 服务") }
                }
            }
        }
    }
    private val ignored = object : MethodChannel.Result {
        override fun success(result: Any?) {}
        override fun error(code: String, message: String?, details: Any?) {}
        override fun notImplemented() {}
    }
    fun onAppForeground() { if (!disabled) dispatch("restore", emptyMap(), ignored) }
    fun retainUi() { dispatch("acquire", mapOf("key" to "webui"), ignored) }
    fun releaseUi() { dispatch("release", mapOf("key" to "webui"), ignored) }
}
