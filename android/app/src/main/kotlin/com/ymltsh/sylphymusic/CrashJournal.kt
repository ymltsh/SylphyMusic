package com.ymltsh.sylphymusic

import android.app.ActivityManager
import android.content.Context
import android.os.Build
import android.os.Process
import java.io.File
import java.io.FileOutputStream
import java.io.PrintWriter
import java.util.concurrent.Executor
import java.util.concurrent.atomic.AtomicBoolean

/** Best effort local raw crash capture; no work on the normal rendering path. */
internal class CrashJournal(private val context: Context) {
    private val prefs = context.getSharedPreferences("sylphy_native_diagnostics", Context.MODE_PRIVATE)
    private val javaFile = File(context.filesDir, "raw-java-crashes.txt")
    private val exitFile = File(context.filesDir, "raw-process-exits.txt")
    private val capturing = AtomicBoolean(false)

    fun install(recoveryExecutor: Executor) {
        val previous = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { thread, error ->
            try {
                if (prefs.getBoolean("enabled", false) && capturing.compareAndSet(false, true)) {
                    rotate(javaFile)
                    FileOutputStream(javaFile, true).use { stream ->
                        val writer = PrintWriter(stream)
                        writer.println("\n=== ${System.currentTimeMillis()} pid=${Process.myPid()} Java/Kotlin thread=${thread.name} ===")
                        error.printStackTrace(writer)
                        writer.flush()
                        stream.fd.sync()
                    }
                }
            } catch (_: Throwable) {
                // Preserve the original fatal exception and Android's handler.
            } finally {
                if (previous != null) previous.uncaughtException(thread, error)
                else {
                    Process.killProcess(Process.myPid())
                    kotlin.system.exitProcess(10)
                }
            }
        }

        if (prefs.getBoolean("enabled", false)) {
            val oldPid = prefs.getInt("crash_pid", 0)
            val started = prefs.getLong("crash_started", 0L)
            markEnabled(true)
            if (oldPid > 0 && oldPid != Process.myPid()) {
                recoveryExecutor.execute { recover(oldPid, started) }
            }
        }
    }

    fun markEnabled(enabled: Boolean) {
        val edit = prefs.edit()
        if (enabled) {
            edit.putInt("crash_pid", Process.myPid())
                .putLong("crash_started", System.currentTimeMillis())
        } else {
            edit.remove("crash_pid").remove("crash_started")
        }
        edit.apply()
    }

    private fun rotate(file: File) {
        if (file.length() >= 1024 * 1024) {
            val old = File(file.path + ".1")
            old.delete()
            file.renameTo(old)
        }
    }

    private fun recover(oldPid: Int, started: Long) {
        try {
            rotate(exitFile)
            exitFile.appendText("\n=== ${System.currentTimeMillis()} previous_pid=$oldPid previous_start_ms=$started ===\n")
            if (Build.VERSION.SDK_INT >= 30) {
                val manager = context.getSystemService(ActivityManager::class.java)
                manager.getHistoricalProcessExitReasons(context.packageName, oldPid, 8)
                    .filter { it.timestamp >= started }
                    .forEach { exitFile.appendText(it.toString() + "\n") }
            }
            // Android only exposes logs permitted to this application UID.
            // On API 29 this may contain the fatal signal or Java stack;
            // debuggerd tombstones and system kill reasons are not guaranteed.
            val format = java.text.SimpleDateFormat("MM-dd HH:mm:ss.SSS", java.util.Locale.US)
            val since = format.format(java.util.Date(started))
            val command = mutableListOf("logcat", "-b", "crash", "-d", "-v", "threadtime", "--pid=$oldPid")
            if (started > 0) command.addAll(listOf("-T", since))
            val process = ProcessBuilder(command).redirectErrorStream(true).start()
            try {
                val raw = process.inputStream.bufferedReader().use { it.readText() }
                exitFile.appendText(raw)
                if (raw.isBlank()) exitFile.appendText("No accessible crash-buffer records.\n")
            } finally {
                process.destroy()
            }
        } catch (error: Exception) {
            try { exitFile.appendText("Crash recovery unavailable: ${error}\n") } catch (_: Exception) {}
        }
    }

    fun export(): String = listOf(javaFile, exitFile).joinToString("") { file ->
        listOf(File(file.path + ".1"), file).joinToString("") {
            if (it.exists()) it.readText() else ""
        }
    }

    fun clear() {
        listOf(javaFile, exitFile).forEach {
            it.delete()
            File(it.path + ".1").delete()
        }
    }
}
