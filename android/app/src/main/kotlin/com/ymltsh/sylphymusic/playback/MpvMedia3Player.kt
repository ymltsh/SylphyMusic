package com.ymltsh.sylphymusic.playback

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.Looper
import android.os.Handler
import android.os.SystemClock
import android.os.PowerManager
import androidx.media3.common.*
import androidx.media3.common.util.UnstableApi
import com.google.common.util.concurrent.Futures
import com.google.common.util.concurrent.ListenableFuture
import com.google.common.util.concurrent.SettableFuture
import com.ymltsh.sylphymusic.SylphyApplication
import com.ymltsh.sylphymusic.playbackcore.*
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.UUID

/** The service is the sole queue, focus and mpv owner. Flutter only resolves sources. */
@UnstableApi
class MpvMedia3Player(private val app: SylphyApplication) : SimpleBasePlayer(Looper.getMainLooper()) {
    private val main = Handler(Looper.getMainLooper())
    private var core = PlaybackSnapshot()
    private var queue = mutableListOf<JSONObject>()
    private var playlist = listOf<MediaItemData>()
    private var index = 0
    private var repeat = Player.REPEAT_MODE_ALL
    private var shuffled = false
    private var order = mutableListOf<Int>()
    private var history = mutableListOf<Int>()
    private var revision = 0L
    private var sequence = 0L
    private val sessionId = UUID.randomUUID().toString()
    private var transition = 0L
    private var boundary = "replaced"
    private var discontinuity: Int? = null
    private var nativeEpoch = 0L
    private var sourceEpoch = 0L
    private var rate = 1f
    private var level = 1f
    private var ducked = false
    private var gain = "no"
    private var loaded = false
    private var openPending = false
    private var pendingSeek: Long? = null
    private var seekCompletion: SettableFuture<Void?>? = null
    private var seekTimeout: Runnable? = null
    private var seekObserved = false
    private var notificationAwake = false
    private var seekRequestedAt = 0L
    var onFocusPending: ((Long) -> Unit)? = null
    private var closed = false
    private var lastProgress = SystemClock.elapsedRealtime()
    private var lastCheckpoint = 0L
    private var lastPosition = -1L
    private var lastPlaybackHeartbeat = 0L
    private var progressedSinceOpen = false
    private var lastNativeBuffering = false
    private var stallReported = false
    // One automatic same-item reopen per user intent/item. Never auto-skip or loop retries.
    private var stallReopens = 0
    private var precisionRetried = false
    private var pausedAt = SystemClock.elapsedRealtime()
    private var currentLease: File? = null
    private var currentLeaseKey: String? = null
    private val checkpoint = File(app.noBackupFilesDir, "media3-queue.json")
    private val stream = NativeStreamAdapter()
    private val audio = app.getSystemService(AudioManager::class.java)
    private val audioPreferences = app.getSharedPreferences("sylphy_audio", Context.MODE_PRIVATE)
    private data class EqProfile(val preset: String, val customGains: List<Int>)

    private val flatEqGains = List(10) { 0 }
    private val eqPresets = mapOf(
        "flat" to flatEqGains,
        "bass" to listOf(3, 4, 4, 2, 0, -1, -1, 0, 0, 0),
        "vocal" to listOf(-2, -1, 0, 0, 1, 2, 3, 2, 0, -1),
        "treble" to listOf(0, 0, 0, -1, -1, 0, 1, 3, 4, 2),
    )
    private var mixWithOthers = audioPreferences.getBoolean("mix_with_others", false)
    private var outputPrecision = AudioOutputPrecision.parse(audioPreferences.getString("output_precision", null))
    private var eqEnabled = audioPreferences.getBoolean("eq_enabled", false)
    private var eqProfile = EqProfile(
        audioPreferences.getString("eq_preset", "flat")
            ?.takeIf { it == "custom" || it in eqPresets } ?: "flat",
        try {
            val values = JSONArray(audioPreferences.getString("eq_gains", "[]"))
            if (values.length() == flatEqGains.size) {
                List(values.length()) { values.getInt(it).coerceIn(-12, 12) }
            } else flatEqGains
        } catch (_: Exception) { flatEqGains },
    )
    private var previousEqProfile: EqProfile? = null
    private val currentEqGains: List<Int>
        get() = eqPresets[eqProfile.preset] ?: eqProfile.customGains

    private fun applyEq() {
        val config = if (eqEnabled) currentEqGains.joinToString(",") else "off"
        engine.execute(nativeEpoch) { property("sylphy-eq", config) }
    }

    private fun updateEq(next: EqProfile, remember: Boolean = true) {
        if (next == eqProfile) return
        val oldGains = currentEqGains
        previousEqProfile = if (remember) eqProfile else null
        eqProfile = next
        audioPreferences.edit()
            .putString("eq_preset", next.preset)
            .putString("eq_gains", JSONArray(next.customGains).toString())
            .apply()
        if (eqEnabled && oldGains != currentEqGains) applyEq()
        notifyState()
    }
    // Detection only. libmpv AudioTrack/OpenSL ES follows Android audio routing;
    // this is NOT a USB-exclusive or hardware DSP driver.
    private fun usbOutputConnected() = audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS).any {
        it.type == AudioDeviceInfo.TYPE_USB_DEVICE ||
            it.type == AudioDeviceInfo.TYPE_USB_HEADSET ||
            it.type == AudioDeviceInfo.TYPE_USB_ACCESSORY
    }
    private val usbCallback = object : AudioDeviceCallback() {
        override fun onAudioDevicesAdded(addedDevices: Array<AudioDeviceInfo>) {
            if (!closed) { trace("audio_outputs_changed"); notifyState() }
        }
        override fun onAudioDevicesRemoved(removedDevices: Array<AudioDeviceInfo>) {
            if (!closed) { trace("audio_outputs_changed"); notifyState() }
        }
    }
    // Independent of the JNI polling executor and the application Looper.
    // A blocked native sample must not silently expire the playback WakeLock.
    private val wakeLease = PlaybackWakeLease(app) { event ->
        app.backupPlaybackDiagnostics(JSONArray().put(JSONObject()
            .put("event", event)
            .put("native_uptime_ms", SystemClock.uptimeMillis())
            .put("elapsed_ms", SystemClock.elapsedRealtime())).toString())
        main.post {
            if (closed) return@post
            trace(event)
            if (event == "native_poll_timeout" && core.desiredPlay && core.focus == FocusPhase.HELD) {
                fail("native_poll_timeout")
            } else if (event == "wake_start_timeout" && core.desiredPlay && core.focus == FocusPhase.REQUESTED) {
                fail("foreground_timeout")
            }
        }
    }
    private var lastLeaseMode = PlaybackWakeLease.Mode.OFF
    private var focusGeneration = 0L
    private var focusRequest: AudioFocusRequest? = null
    private var focusListener: AudioManager.OnAudioFocusChangeListener? = null
    private val noisy = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) { setIntent(false, "device_noisy") }
    }
    private val engine = NativeMpvEngine(::sample, { epoch -> if (epoch == nativeEpoch && !closed) fail("native_audio") },
        app::playbackDiagnostics, { wakeLease.polled() })
    init {
        audio.registerAudioDeviceCallback(usbCallback, main)
        applyEq()
        if (Build.VERSION.SDK_INT >= 33) app.registerReceiver(noisy, IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY), Context.RECEIVER_NOT_EXPORTED)
        else @Suppress("DEPRECATION") app.registerReceiver(noisy, IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY))
        // A service recreation restores metadata and position, never autoplay or credentials.
        try {
            if (checkpoint.exists()) {
                val saved = JSONObject(checkpoint.readText())
                queue = (0 until saved.getJSONArray("items").length()).map { saved.getJSONArray("items").getJSONObject(it) }.toMutableList()
                index = saved.optInt("index").coerceIn(0, (queue.size - 1).coerceAtLeast(0))
                repeat = saved.optInt("repeat", Player.REPEAT_MODE_ALL)
                shuffled = saved.optBoolean("shuffle")
                rate = saved.optDouble("rate", 1.0).toFloat().coerceIn(0.5f, 2f)
                level = saved.optDouble("volume", 1.0).toFloat().coerceIn(0f, 1f)
                gain = saved.optString("gain", "no")
                order = (queue.indices).toMutableList()
                if (shuffled && order.isNotEmpty()) { order.remove(index); order.shuffle(); order.add(0, index) }
                if (queue.isNotEmpty()) core = PlaybackReducer.reduce(core, PlaybackEvent.SetMedia(queue[index].getString("key"), saved.optLong("position").coerceAtLeast(0), false)).copy(phase = PlaybackPhase.IDLE)
                rebuildPlaylist()
            }
        } catch (_: Exception) { queue.clear(); core = PlaybackSnapshot(); rebuildPlaylist() }
    }
    private fun event(event: PlaybackEvent) { core = PlaybackReducer.reduce(core, event) }
    private fun releaseLease(file: File?, key: String?) {
        file?.delete()
        if (key != null) app.playbackLeaseReleased(key)
    }
    private fun rememberBeforeMovingTo(target: Int) {
        // Only shuffle retraces listening history. Ordered playback follows queue neighbors even after a jump.
        if (!shuffled || target == index) return
        history.add(index)
        if (history.size > 300) history.removeAt(0)
    }
    /** Emits only allowlisted field names and enum tokens. No media identity/URI/headers. */
    fun trace(name: String, extra: JSONObject = JSONObject()) {
        if (!app.nativeDiagnosticsEnabled()) return
        val record = JSONObject().put("event", name)
            .put("native_uptime_ms", SystemClock.uptimeMillis())
            .put("elapsed_ms", SystemClock.elapsedRealtime())
            .put("intent", core.desiredPlay)
            .put("focus_epoch", focusGeneration)
            .put("load", core.loadEpoch)
            .put("state", core.focus.name.lowercase())
            .put("session_state", core.phase.name.lowercase())
            .put("output_state", core.output.name.lowercase())
            .put("wake_lock", wakeLease.isHeld())
            .put("position_ms", core.positionMs.coerceAtLeast(0L))
            .put("progress_gap_ms", (SystemClock.elapsedRealtime() - lastProgress).coerceAtLeast(0L))
            .put("source_kind", if (queue.getOrNull(index)?.optJSONObject("local") != null) "local" else "remote")
            .put("attempt", stallReopens)
            .put("interactive", app.getSystemService(PowerManager::class.java).isInteractive)
            .put("device_idle", if (Build.VERSION.SDK_INT >= 23) app.getSystemService(PowerManager::class.java).isDeviceIdleMode else false)
            .put("music_active", audio.isMusicActive)
        for (key in extra.keys()) record.put(key, extra.get(key))
        app.playbackDiagnostics(JSONArray().put(record).toString())
        android.util.Log.i("SylphyPlayback", "event=$name focus=${core.focus} playing=${core.desiredPlay} wake=${wakeLease.isHeld()}")
    }
    private fun notifyState() {
        if (closed) return
        val mode = if (!core.desiredPlay || core.phase == PlaybackPhase.FAILED || core.phase == PlaybackPhase.ENDED) {
            PlaybackWakeLease.Mode.OFF
        } else when (core.focus) {
            FocusPhase.HELD -> PlaybackWakeLease.Mode.PLAYING
            FocusPhase.REQUESTED -> PlaybackWakeLease.Mode.STARTING
            FocusPhase.TRANSIENT_LOSS -> PlaybackWakeLease.Mode.TRANSIENT
            else -> PlaybackWakeLease.Mode.OFF
        }
        if (mode != lastLeaseMode) {
            wakeLease.update(mode)
            lastLeaseMode = mode
            trace("wake_lease_state", JSONObject().put("reason", mode.name.lowercase()))
        }
        invalidateState(); discontinuity = null
        app.playbackStateChanged(core.desiredPlay)
        pendingFocusIntent?.let { onFocusPending?.invoke(it) }
    }
    private fun rebuildPlaylist() {
        playlist = queue.map { entry ->
            val metadata = MediaMetadata.Builder().setTitle(entry.optString("title"))
                .setArtist(entry.optString("artist")).setAlbumTitle(entry.optString("album"))
                .setIsPlayable(true).setIsBrowsable(false)
            entry.optString("art").takeIf { it.startsWith("content://") }?.let { metadata.setArtworkUri(Uri.parse(it)) }
            MediaItemData.Builder(entry.getString("entryId"))
                .setMediaItem(MediaItem.Builder().setMediaId(entry.getString("key")).setMediaMetadata(metadata.build()).build())
                .setDurationUs(entry.optLong("duration").let { if (it > 0) it * 1000 else C.TIME_UNSET })
                .setIsSeekable(true).build()
        }
    }
    override fun getState(): State {
        val view = PlaybackReducer.project(core)
        val commands = Player.Commands.Builder().addAll(
            Player.COMMAND_PLAY_PAUSE, Player.COMMAND_PREPARE, Player.COMMAND_STOP,
            Player.COMMAND_SET_MEDIA_ITEM,
            Player.COMMAND_RELEASE, Player.COMMAND_GET_CURRENT_MEDIA_ITEM, Player.COMMAND_GET_TIMELINE,
            Player.COMMAND_GET_METADATA, Player.COMMAND_GET_VOLUME, Player.COMMAND_SET_VOLUME,
            Player.COMMAND_SET_SPEED_AND_PITCH, Player.COMMAND_SET_REPEAT_MODE, Player.COMMAND_SET_SHUFFLE_MODE)
        if (queue.isNotEmpty()) commands.addAll(Player.COMMAND_SEEK_IN_CURRENT_MEDIA_ITEM,
            Player.COMMAND_SEEK_TO_MEDIA_ITEM, Player.COMMAND_SEEK_TO_NEXT_MEDIA_ITEM,
            Player.COMMAND_SEEK_TO_PREVIOUS_MEDIA_ITEM, Player.COMMAND_SEEK_TO_NEXT, Player.COMMAND_SEEK_TO_PREVIOUS)
        return State.Builder().setAvailableCommands(commands.build())
            .setPlaylist(playlist).setCurrentMediaItemIndex(if (queue.isEmpty()) C.INDEX_UNSET else index)
            .setContentPositionMs(core.positionMs)
            .setPlaybackState(if (!core.desiredPlay && !loaded) {
                if (notificationAwake && queue.isNotEmpty() && core.errorCode == null) Player.STATE_READY else Player.STATE_IDLE
            } else when (view.phase) {
                MediaPlaybackPhase.IDLE -> Player.STATE_IDLE
                MediaPlaybackPhase.BUFFERING -> if (!core.desiredPlay && loaded) Player.STATE_READY else Player.STATE_BUFFERING
                MediaPlaybackPhase.READY -> Player.STATE_READY
                MediaPlaybackPhase.ENDED -> Player.STATE_ENDED
            })
            .setPlayWhenReady(core.desiredPlay, Player.PLAY_WHEN_READY_CHANGE_REASON_USER_REQUEST)
            .setPlaybackSuppressionReason(if (view.suppression == MediaSuppression.AUDIO_FOCUS) Player.PLAYBACK_SUPPRESSION_REASON_TRANSIENT_AUDIO_FOCUS_LOSS else Player.PLAYBACK_SUPPRESSION_REASON_NONE)
            .setPlayerError(core.errorCode?.let { PlaybackException("音频播放失败，请重试", null, PlaybackException.ERROR_CODE_IO_UNSPECIFIED) })
            .setRepeatMode(repeat).setShuffleModeEnabled(shuffled)
            .setPlaybackParameters(PlaybackParameters(rate)).setVolume(level).apply {
                discontinuity?.let { setPositionDiscontinuity(it, core.positionMs) }
            }.build()
    }
    fun wakeNotification() {
        // Metadata-only READY while paused: never open audio, request focus or
        // manufacture a play intent just to restore the system media card.
        notificationAwake = true
        notifyState()
    }
    fun awaitSeek(): ListenableFuture<Void?> = seekCompletion ?: Futures.immediateVoidFuture()
    private fun cancelSeek() {
        seekTimeout?.let { main.removeCallbacks(it) }; seekTimeout = null
        val completion = seekCompletion; seekCompletion = null
        pendingSeek = null; seekObserved = false
        completion?.setException(IllegalStateException("Seek interrupted"))
    }
    private fun beginSeek(position: Long, opening: Boolean) {
        cancelSeek()
        pendingSeek = position; seekObserved = opening
        seekRequestedAt = SystemClock.elapsedRealtime()
        val completion = SettableFuture.create<Void?>()
        seekCompletion = completion
        val timeout = Runnable { if (seekCompletion === completion) fail("seek_timeout") }
        seekTimeout = timeout
        main.postDelayed(timeout, 8000)
    }
    fun libraryItems(): List<MediaItem> = playlist.map { it.mediaItem }
    fun snapshotJson(knownRevision: Long = -1): String = JSONObject().put("revision", revision).apply {
        if (knownRevision != revision) {
            put("items", JSONArray(queue)); put("order", JSONArray(order)); put("history", JSONArray(history))
        }
    }.put("sessionId", sessionId).put("sequence", ++sequence).put("transition", transition).put("boundary", boundary)
        .put("index", index).put("position", core.positionMs).put("repeat", repeat).put("shuffle", shuffled)
        .put("playWhenReady", core.desiredPlay).put("playing", core.desiredPlay && core.focus == FocusPhase.HELD && core.output == OutputPhase.ADVANCING)
        .put("buffering", core.desiredPlay && (core.phase == PlaybackPhase.OPENING || core.phase == PlaybackPhase.BUFFERING || core.output != OutputPhase.ADVANCING))
        .put("loaded", loaded).put("duration", queue.getOrNull(index)?.optLong("duration") ?: 0)
        .put("error", core.errorCode ?: JSONObject.NULL).put("rate", rate).put("volume", level * 100).put("gain", gain)
        .put("mixWithOthers", mixWithOthers).put("eqEnabled", eqEnabled)
        .put("outputPrecision", outputPrecision.wire)
        .put("eqPreset", eqProfile.preset).put("eqGains", JSONArray(currentEqGains))
        .put("eqCanUndo", previousEqProfile != null)
        .put("usbAudioConnected", usbOutputConnected()).toString()

    private fun queueItems(data: JSONObject): List<JSONObject> {
        val array = data.getJSONArray("items")
        val items = (0 until array.length()).map { array.getJSONObject(it) }
        require(items.all { it.optString("entryId").isNotEmpty() && it.optString("key").isNotEmpty() })
        require(items.map { it.getString("entryId") }.toSet().size == items.size)
        return items
    }

    // These edits run on the MediaSession application looper. No Dart
    // snapshot, asynchronous source resolution or decoder command is needed
    // when the currently playing entry survives the edit.
    private fun insertQueueItems(additions: List<JSONObject>, next: Boolean) {
        if (additions.isEmpty()) return
        val existingIds = queue.map { it.getString("entryId") }.toHashSet()
        require(additions.none { it.getString("entryId") in existingIds })
        if (queue.isEmpty()) {
            // Adding to an empty Android queue prepares a paused first item.
            custom("queue", JSONObject().put("items", JSONArray(additions)).put("play", false))
            return
        }

        val previousSize = queue.size
        if (next && !shuffled) {
            val insertion = index + 1
            queue.addAll(insertion, additions)
            history = history.map { if (it >= insertion) it + additions.size else it }.toMutableList()
            order = queue.indices.toMutableList()
        } else {
            queue.addAll(additions)
            val added = (previousSize until queue.size).toList()
            if (next) {
                // The physical queue is stable in shuffle mode. Insert the
                // requested batch into the actual play order immediately next.
                order.addAll(order.indexOf(index) + 1, added)
            } else {
                order.addAll(added)
            }
        }
        revision++
        rebuildPlaylist()
        notifyState()
        saveCheckpoint()
    }

    private fun removeQueueItem(entryId: String) {
        val removed = queue.indexOfFirst { it.optString("entryId") == entryId }
        if (removed < 0) return // Already removed or replaced by another controller.
        val wasCurrent = removed == index
        val wasPlaying = core.desiredPlay
        if (queue.size == 1) {
            clearQueueItems()
            return
        }

        queue.removeAt(removed)
        fun remap(indices: List<Int>) =
            indices.filter { it != removed }.map { if (it > removed) it - 1 else it }.toMutableList()
        order = remap(order)
        history = remap(history)
        index = (if (removed < index) index - 1 else index).coerceIn(queue.indices)
        revision++
        rebuildPlaylist()
        // Match the existing removal behavior: the following physical entry,
        // or the previous one at the end, becomes current only if needed.
        if (wasCurrent) {
            boundary = "replaced"
            open(index, 0, wasPlaying)
        }
        notifyState()
        saveCheckpoint()
    }

    private fun clearQueueItems() {
        queue.clear()
        index = 0
        order.clear()
        history.clear()
        revision++
        rebuildPlaylist()
        boundary = "stopped"
        stopOutput(clear = true)
        saveCheckpoint()
    }

    fun custom(action: String, data: JSONObject) {
        when (action) {
            "mixWithOthers" -> {
                val enabled = data.getBoolean("value")
                if (enabled != mixWithOthers) {
                    mixWithOthers = enabled
                    audioPreferences.edit().putBoolean("mix_with_others", enabled).apply()
                    // A pending start applies the new policy once Media3 enters foreground.
                    if (core.desiredPlay && core.focus != FocusPhase.REQUESTED) {
                        if (requestFocus()) {
                            lastProgress = SystemClock.elapsedRealtime()
                            lastPosition = -1
                            val epoch = ++nativeEpoch
                            engine.execute(epoch) {
                                property("volume", (level * 100).toString())
                                property("pause", "no")
                            }
                        } else fail("focus_denied")
                    }
                    notifyState()
                }
            }
            "eqEnabled" -> {
                val enabled = data.getBoolean("value")
                if (enabled == eqEnabled) return
                eqEnabled = enabled
                audioPreferences.edit().putBoolean("eq_enabled", enabled).apply()
                applyEq()
                notifyState()
            }
            "eqPreset" -> {
                val preset = data.getString("value")
                require(preset == "custom" || preset in eqPresets)
                updateEq(eqProfile.copy(preset = preset))
            }
            "eqBand" -> {
                val band = data.getInt("index")
                val gain = data.getInt("gain")
                val gains = currentEqGains
                require(band in gains.indices && gain in -12..12)
                if (gains[band] == gain) return
                val edited = gains.toMutableList()
                edited[band] = gain
                updateEq(EqProfile("custom", edited))
            }
            "eqUndo" -> previousEqProfile?.let { updateEq(it, remember = false) }
            "outputPrecision" -> {
                val value = data.getString("value")
                val next = AudioOutputPrecision.parse(value)
                require(next.wire == value)
                if (next == outputPrecision) return
                outputPrecision = next
                audioPreferences.edit().putString("output_precision", next.wire).apply()
                trace("audio_precision_changed", JSONObject().put("precision_mode", next.wire))
                // A saved, metadata-only paused queue must remain unopened.
                // Live/starting playback uses the existing lease-safe reopen path.
                if (queue.isNotEmpty() && (loaded || openPending)) {
                    open(index, pendingSeek ?: core.positionMs, core.desiredPlay,
                        outputReconfigure = true)
                } else notifyState()
            }
            "audioDiagnostics" -> {
                val enabled = data.getBoolean("value")
                app.setNativeDiagnosticsEnabled(enabled)
                engine.execute(nativeEpoch) { property("sylphy-diagnostics", if (enabled) "yes" else "no") }
                if (enabled) trace("native_diagnostics_enabled")
            }
            "queue" -> {
                val next = queueItems(data).toMutableList()
                if (next.isEmpty()) {
                    clearQueueItems()
                } else {
                    val target = data.optInt("index").coerceIn(next.indices)
                    queue = next; index = target; revision++
                    order = queue.indices.toMutableList()
                    if (shuffled) { order.remove(index); order.shuffle(); order.add(0, index) }
                    history.clear(); rebuildPlaylist()
                    boundary = "replaced"
                    open(index, data.optLong("position").coerceAtLeast(0), data.optBoolean("play"))
                    notifyState(); saveCheckpoint()
                }
            }
            "queue.append" -> insertQueueItems(queueItems(data), next = false)
            "queue.insertNext" -> insertQueueItems(queueItems(data), next = true)
            "queue.remove" -> removeQueueItem(data.getString("entryId"))
            "queue.clear" -> clearQueueItems()
            "gain" -> { gain = data.getString("value").takeIf { it in listOf("no", "track", "album") } ?: "no"; engine.execute(nativeEpoch) { property("replaygain", gain) } }
            "art" -> {
                val key = data.getString("key"); val uri = data.optString("uri")
                if (uri.isEmpty() || uri.startsWith("content://${app.packageName}.mediaartwork/")) {
                    queue.filter { it.optString("key") == key }.forEach { it.put("art", uri) }
                    revision++; rebuildPlaylist(); notifyState()
                }
            }
            "invalidate" -> {
                val id = data.getString("sourceId")
                queue.filter { it.optString("sourceId") == id }.forEach { it.remove("local") }
                if (queue.getOrNull(index)?.optString("sourceId") == id) { stopOutput(); saveCheckpoint() }
            }
            "retry" -> if (queue.isNotEmpty()) open(index, core.positionMs, true)
            else -> error("Unsupported playback command")
        }
    }
    private fun requestFocus(): Boolean {
        abandonFocus()
        if (mixWithOthers) {
            // A policy grant; no AudioManager lease is held. Do not steal focus.
            event(PlaybackEvent.FocusGranted(core.intentEpoch))
            trace("audio_focus_bypassed")
            return true
        }
        val generation = focusGeneration
        val listener = AudioManager.OnAudioFocusChangeListener { change ->
            main.post {
                if (closed || generation != focusGeneration || !core.desiredPlay) return@post
                when (change) {
                    AudioManager.AUDIOFOCUS_GAIN -> {
                        trace("audio_focus_gain")
                        ducked = false
                        event(PlaybackEvent.FocusGranted(core.intentEpoch)); lastProgress = SystemClock.elapsedRealtime()
                        val epoch = ++nativeEpoch
                        engine.execute(epoch) { property("volume", (level * 100).toString()); property("pause", "no") }
                    }
                    AudioManager.AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK -> {
                        trace("audio_focus_duck")
                        ducked = true
                        engine.execute(nativeEpoch) { property("volume", (level * 25).toString()) }
                    }
                    AudioManager.AUDIOFOCUS_LOSS_TRANSIENT -> {
                        trace("audio_focus_transient")
                        // The focus lease may outlive several song intent epochs.
                        core = core.copy(focus = FocusPhase.TRANSIENT_LOSS, output = OutputPhase.UNVERIFIED, nativePositionBaselineMs = null)
                        val epoch = ++nativeEpoch; engine.execute(epoch) { property("pause", "yes") }
                        main.postDelayed({
                            if (!closed && generation == focusGeneration && core.focus == FocusPhase.TRANSIENT_LOSS)
                                setIntent(false, "focus_transient_timeout")
                        }, 5 * 60 * 1000L)
                    }
                    AudioManager.AUDIOFOCUS_LOSS -> {
                        trace("audio_focus_permanent")
                        setIntent(false, "focus_permanent")
                    }
                }
                notifyState()
            }
        }
        focusListener = listener
        val result = if (Build.VERSION.SDK_INT >= 26) {
            focusRequest = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                .setAudioAttributes(android.media.AudioAttributes.Builder().setUsage(android.media.AudioAttributes.USAGE_MEDIA).setContentType(android.media.AudioAttributes.CONTENT_TYPE_MUSIC).build())
                .setWillPauseWhenDucked(false).setAcceptsDelayedFocusGain(false).setOnAudioFocusChangeListener(listener, main).build()
            audio.requestAudioFocus(focusRequest!!)
        } else @Suppress("DEPRECATION") audio.requestAudioFocus(listener, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN)
        event(if (result == AudioManager.AUDIOFOCUS_REQUEST_GRANTED) PlaybackEvent.FocusGranted(core.intentEpoch) else PlaybackEvent.FocusDenied(core.intentEpoch))
        trace("audio_focus_request", JSONObject().put("granted", result == AudioManager.AUDIOFOCUS_REQUEST_GRANTED))
        return result == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
    }
    private fun abandonFocus() {
        // Invalidate in-flight callbacks from an abandoned request.
        ++focusGeneration
        if (Build.VERSION.SDK_INT >= 26) focusRequest?.let { audio.abandonAudioFocusRequest(it) }
        else @Suppress("DEPRECATION") focusListener?.let { audio.abandonAudioFocus(it) }
        focusRequest = null; focusListener = null; ducked = false
    }
    val pendingFocusIntent: Long? get() = if (core.desiredPlay && core.focus == FocusPhase.REQUESTED) core.intentEpoch else null
    fun foregroundReady(intent: Long) {
        if (closed || pendingFocusIntent != intent) return
        trace("media3_foreground_ready")
        if (requestFocus()) {
            lastProgress = SystemClock.elapsedRealtime(); lastPosition = -1
            val epoch = ++nativeEpoch
            engine.execute(epoch) { property("pause", "no") }
        } else fail("focus_denied")
        notifyState()
    }
    fun foregroundFailed(intent: Long) {
        if (!closed && pendingFocusIntent == intent) {
            trace("media3_foreground_failed")
            fail("foreground_unavailable")
        }
    }
    private fun setIntent(play: Boolean, reason: String = "controller") {
        if (queue.isEmpty()) return
        if (play && core.desiredPlay && core.focus == FocusPhase.HELD && core.output == OutputPhase.ADVANCING) return
        val reopen = play && ((!core.desiredPlay && queue[index].optJSONObject("local") == null) ||
            SystemClock.elapsedRealtime() - pausedAt > 15 * 60 * 1000L)
        if (!play) pausedAt = SystemClock.elapsedRealtime()
        stallReopens = 0
        event(if (play) PlaybackEvent.Play else PlaybackEvent.Pause)
        trace("playback_intent_changed", JSONObject().put("reason", reason).put("playing", play))
        abandonFocus()
        lastProgress = SystemClock.elapsedRealtime(); lastPosition = -1
        if (play && !openPending && (reopen || !loaded || core.phase == PlaybackPhase.ENDED || core.phase == PlaybackPhase.FAILED)) {
            open(index, core.positionMs, core.desiredPlay)
        } else {
            val epoch = ++nativeEpoch
            val paused = !core.desiredPlay || core.focus != FocusPhase.HELD
            engine.execute(epoch) { property("pause", if (paused) "yes" else "no") }
        }
        notifyState(); saveCheckpoint()
    }
    private fun open(target: Int, position: Long, play: Boolean, stallRecovery: Boolean = false,
                     outputReconfigure: Boolean = false, precisionRetry: Boolean = false) {
        if (target !in queue.indices) return
        if (!stallRecovery && !precisionRetry) {
            stallReopens = 0
            precisionRetried = false
        }
        if (precisionRetry) precisionRetried = true
        val switching = loaded || openPending
        cancelSeek()
        // Reconfiguring the same item is not a manual skip or listening boundary.
        if (!outputReconfigure) { transition++; revision++ }
        index = target; loaded = false; openPending = true; pendingSeek = null
        progressedSinceOpen = false
        lastNativeBuffering = false
        stallReported = false
        val startedAt = SystemClock.elapsedRealtime()
        lastPosition = -1; lastProgress = SystemClock.elapsedRealtime()
        val retainTransient = outputReconfigure && play && core.desiredPlay &&
            core.focus == FocusPhase.TRANSIENT_LOSS && focusListener != null
        val retainFocus = play && core.desiredPlay && core.focus == FocusPhase.HELD &&
            (mixWithOthers || focusListener != null)
        event(PlaybackEvent.SetMedia(queue[index].getString("key"), position, play))
        if (retainTransient) core = core.copy(focus = FocusPhase.TRANSIENT_LOSS)
        if (!retainFocus && !retainTransient) {
            abandonFocus()
            if (play && core.focus == FocusPhase.HELD) {
                core = core.copy(focus = FocusPhase.REQUESTED, output = OutputPhase.UNVERIFIED)
            }
        }
        trace("track_open_requested", JSONObject().put("reason", if (retainFocus) "focus_retained" else "focus_needed"))
        val load = ++sourceEpoch
        val epoch = ++nativeEpoch
        // Stop the previous decoder before releasing its native cache lease.
        val retired = currentLease; val retiredKey = currentLeaseKey
        currentLease = null; currentLeaseKey = null
        stream.cancel()
        val entry = queue[index]
        val key = entry.getString("key")
        val openResolved: (JSONObject?) -> Unit = resolved@ { descriptor ->
            val lease = descriptor?.optString("lease")?.takeIf { it.isNotEmpty() }?.let(::File)
            if (closed || load != sourceEpoch) { releaseLease(lease, key); return@resolved }
            if (descriptor == null) {
                trace("source_resolved", JSONObject().put("reason", "unavailable")
                    .put("elapsed_ms", SystemClock.elapsedRealtime() - startedAt))
                fail("source_unavailable"); return@resolved
            }
            try {
                val path = descriptor.optString("file")
                trace("source_resolved", JSONObject()
                    .put("reason", if (path.isNotEmpty()) "local" else "remote")
                    .put("elapsed_ms", SystemClock.elapsedRealtime() - startedAt))
                val uri = if (path.isNotEmpty()) {
                    val file = File(path)
                    require(file.isFile && file.canRead() && file.length() == descriptor.getLong("bytes"))
                    entry.put("local", JSONObject().put("file", path).put("bytes", file.length()).put("modified", file.lastModified())
                        .put("leaseRoot", descriptor.optString("leaseRoot")).put("leaseKey", descriptor.optString("leaseKey"))
                        .put("known16BitLossless", descriptor.optBoolean("known16BitLossless")))
                    file.absolutePath
                } else {
                    entry.remove("local")
                    val headers = descriptor.optJSONObject("headers") ?: JSONObject()
                    stream.open(descriptor.getString("uri"), headers.keys().asSequence().associateWith { headers.getString(it) })
                }
                currentLease = lease; currentLeaseKey = key
                val start = core.positionMs
                val paused = !core.desiredPlay || core.focus != FocusPhase.HELD
                val precision = outputPrecision
                val retry = precisionRetried
                // Known 16-bit lossless audio with no DSP can use s16 in Auto.
                // Unknown/lossy/high-depth audio or DSP prefers Float PCM.
                val unprocessed16 = descriptor.optBoolean("known16BitLossless") &&
                    !eqEnabled && !ducked && level == 1f && rate == 1f && gain == "no"
                val preferFloat = precision.preferFloat(unprocessed16)
                val commandEpoch = ++nativeEpoch
                engine.execute(commandEpoch) {
                    property("pause", "yes")
                    configureOutput(precision.wire, preferFloat, retry)
                    property("speed", rate.toString()); property("volume", (level * if (ducked) 25 else 100).toString())
                    property("replaygain", gain)
                    // Bundled mpv 0.35 predates loadfile's playlist-index argument.
                    property("start", (start / 1000.0).toString())
                    command("loadfile", uri, "replace")
                    property("pause", if (paused) "yes" else "no")
                }
                saveCheckpoint()
            } catch (_: Exception) { releaseLease(lease, key); fail("source_unavailable") }
            notifyState()
        }
        // Resolve the next item during the quiet interval. Opening still waits
        // for the interval to end and rechecks that the request is current.
        engine.execute(epoch) {
            stopAndDrain()
            val openAfter = SystemClock.uptimeMillis() + if (switching) 300L else 0L
            main.post {
                releaseLease(retired, retiredKey)
                if (closed || load != sourceEpoch) return@post
                val resolved: (JSONObject?) -> Unit = { descriptor ->
                    if (descriptor != null && !closed && load == sourceEpoch &&
                        SystemClock.uptimeMillis() < openAfter) {
                        main.postAtTime({ openResolved(descriptor) }, openAfter)
                    } else openResolved(descriptor)
                }
                val local = entry.optJSONObject("local")
                val localFile = local?.optString("file")?.let(::File)
                if (local != null && localFile != null && localFile.isFile && localFile.length() == local.optLong("bytes") && localFile.lastModified() == local.optLong("modified") && local.optString("leaseRoot").isNotEmpty()) {
                    val directory = File(local.getString("leaseRoot"), "${android.os.Process.myPid()}/${local.getString("leaseKey")}")
                    directory.mkdirs()
                    val marker = File(directory, UUID.randomUUID().toString())
                    try {
                        marker.writeText("")
                        resolved(JSONObject(local.toString()).put("lease", marker.absolutePath))
                    } catch (_: Exception) { marker.delete(); app.resolvePlaybackSource(key, resolved) }
                } else app.resolvePlaybackSource(key, resolved)
            }
        }
        notifyState()
    }
    private fun sample(epoch: Long, values: DoubleArray) {
        if (closed || epoch != nativeEpoch || queue.isEmpty()) return
        lastNativeBuffering = values[3] != 0.0
        val now = SystemClock.elapsedRealtime()
        if (pendingSeek != null) seekObserved = seekObserved || values[7] != 0.0 || values.getOrElse(8) { 0.0 } != 0.0
        if (values[5] != 0.0) {
            if ((loaded || openPending) && AudioOutputPrecision.shouldFallback(
                    values.getOrElse(9) { 0.0 } != 0.0,
                    values.getOrElse(10) { 0.0 } != 0.0, precisionRetried)) {
                trace("audio_precision_fallback", JSONObject().put("precision_mode", outputPrecision.wire)
                    .put("fallback_reason", "float_ao_init_failed"))
                open(index, pendingSeek ?: core.positionMs, core.desiredPlay,
                    outputReconfigure = true, precisionRetry = true)
            } else fail("native_stream")
            return
        }
        if (values[4] != 0.0) {
            trace("native_eof")
            if (repeat == Player.REPEAT_MODE_ONE) {
                boundary = "repeatOne"
                discontinuity = Player.DISCONTINUITY_REASON_AUTO_TRANSITION
                open(index, 0, core.desiredPlay)
            } else {
                val next = nextIndex(1)
                if (next == null) { event(PlaybackEvent.NativeEnded(core.loadEpoch, core.intentEpoch)); abandonFocus(); notifyState(); saveCheckpoint() }
                else { boundary = "completed"; rememberBeforeMovingTo(next); open(next, 0, core.desiredPlay) }
            }
            return
        }
        if (values[6] != 0.0 && !loaded) {
            loaded = true; openPending = false
            event(PlaybackEvent.NativeReady(core.loadEpoch))
            trace("native_ready")
        }
        val duration = values[1].toLong()
        if (duration > 0 && kotlin.math.abs(queue[index].optLong("duration") - duration) > 500) {
            queue[index].put("duration", duration); revision++; rebuildPlaylist()
        }
        if (loaded && values[0] >= 0) {
            val pos = values[0].toLong()
            val target = pendingSeek
            if (target != null) {
                seekObserved = seekObserved || values[7] != 0.0 || values.getOrElse(8) { 0.0 } != 0.0
                val tolerance = maxOf(350L, (rate * 400).toLong())
                if (!seekObserved || pos - target !in -100L..tolerance) {
                    if (now - seekRequestedAt > 8000) fail("seek_timeout")
                    else notifyState()
                    return
                }
                pendingSeek = null
                event(PlaybackEvent.NativeSeekCompleted(core.loadEpoch, core.intentEpoch, pos))
            }
            if (values[7] != 0.0) event(PlaybackEvent.NativeSeekCompleted(core.loadEpoch, core.intentEpoch, pos))
            if (values[3] != 0.0) event(PlaybackEvent.NativeBuffering(core.loadEpoch, core.intentEpoch))
            else if (values[2] == 0.0) {
                event(PlaybackEvent.NativePosition(core.loadEpoch, core.intentEpoch, pos))
                if (lastPosition >= 0 && pos - lastPosition in 50..5000) {
                    lastProgress = now
                    progressedSinceOpen = true
                    stallReported = false
                }
            } else core = core.copy(positionMs = pos)
            lastPosition = pos
        }
        if (core.desiredPlay && core.focus == FocusPhase.HELD) {
            val gap = now - lastProgress
            if (gap > 3000 && !stallReported) {
                stallReported = true
                event(PlaybackEvent.NativeStalled(core.loadEpoch, core.intentEpoch))
                trace("progress_stalled", JSONObject().put("progress_gap_ms", gap))
            }
            if (PlaybackRecoveryPolicy.shouldReopen(gap, loaded, openPending,
                    pendingSeek != null, lastNativeBuffering, progressedSinceOpen, stallReopens)) {
                reopenAfterStall("position_stalled")
                return
            }
            if (gap > 30000) { fail("progress_timeout"); return }
            if (now - lastPlaybackHeartbeat >= 60000) {
                lastPlaybackHeartbeat = now
                trace("playback_heartbeat", JSONObject()
                    .put("native_playing", values[2] == 0.0)
                    .put("buffering", values[3] != 0.0))
            }
        }
        if (now - lastCheckpoint > 5000) { lastCheckpoint = now; saveCheckpoint() }
        notifyState()
        // The UI's seek Future resolves only after the confirmed position is
        // reflected in the session snapshot, not when mpv accepts the command.
        if (pendingSeek == null && seekCompletion != null) {
            seekTimeout?.let { main.removeCallbacks(it) }; seekTimeout = null
            val completion = seekCompletion; seekCompletion = null
            completion?.set(null)
        }
    }
    private fun reopenAfterStall(reason: String) {
        if (closed || !core.desiredPlay || core.focus != FocusPhase.HELD || queue.isEmpty() ||
            !loaded || openPending || pendingSeek != null || lastNativeBuffering ||
            !progressedSinceOpen || stallReopens != 0) return
        stallReopens = 1
        trace("stall_reopen_requested", JSONObject().put("reason", reason))
        open(index, core.positionMs, true, stallRecovery = true)
    }
    private fun fail(code: String) {
        trace("native_playback_failed", JSONObject().put("reason", code))
        cancelSeek()
        event(PlaybackEvent.NativeFailure(core.loadEpoch, core.intentEpoch, code))
        val epoch = ++nativeEpoch
        stream.cancel(); abandonFocus()
        engine.execute(epoch) { stopAndDrain() }
        loaded = false; openPending = false; pendingSeek = null; notifyState(); saveCheckpoint()
    }
    private fun nextIndex(direction: Int): Int? {
        if (queue.isEmpty()) return null
        if (direction < 0 && history.isNotEmpty()) return history.removeAt(history.lastIndex)
        val at = order.indexOf(index).coerceAtLeast(0)
        val next = at + direction
        return if (next in order.indices) order[next] else if (repeat == Player.REPEAT_MODE_OFF) null else order[(next + order.size) % order.size]
    }
    override fun handleSetPlayWhenReady(playWhenReady: Boolean): ListenableFuture<*> { setIntent(playWhenReady); return Futures.immediateVoidFuture() }
    override fun handleSetMediaItems(mediaItems: List<MediaItem>, startIndex: Int, startPositionMs: Long): ListenableFuture<*> {
        // External browsers can select an existing, exact media identity. They
        // cannot introduce URLs, credentials or arbitrary local files.
        val selected = mediaItems.map { item ->
            JSONObject((queue.firstOrNull { it.optString("key") == item.mediaId }
                ?: throw IllegalArgumentException("Unknown media identity")).toString())
                .put("entryId", UUID.randomUUID().toString())
        }
        custom("queue", JSONObject().put("items", JSONArray(selected))
            .put("index", if (startIndex == C.INDEX_UNSET) 0 else startIndex)
            .put("position", if (startPositionMs == C.TIME_UNSET) 0 else startPositionMs).put("play", core.desiredPlay))
        return Futures.immediateVoidFuture()
    }
    override fun handlePrepare(): ListenableFuture<*> { if (queue.isNotEmpty() && !loaded && !openPending) open(index, core.positionMs, core.desiredPlay); return Futures.immediateVoidFuture() }
    override fun handleSeek(mediaItemIndex: Int, positionMs: Long, seekCommand: Int): ListenableFuture<*> {
        if (queue.isEmpty()) return Futures.immediateVoidFuture()
        val target = when (seekCommand) {
            Player.COMMAND_SEEK_TO_NEXT, Player.COMMAND_SEEK_TO_NEXT_MEDIA_ITEM -> nextIndex(1)
            Player.COMMAND_SEEK_TO_PREVIOUS, Player.COMMAND_SEEK_TO_PREVIOUS_MEDIA_ITEM -> nextIndex(-1)
            else -> mediaItemIndex
        }
        if (target != null && target in queue.indices) {
            val position = if (positionMs == C.TIME_UNSET) 0 else positionMs.coerceAtLeast(0)
            if (target != index || !loaded) {
                boundary = "manualSkip"
                if (seekCommand != Player.COMMAND_SEEK_TO_PREVIOUS && seekCommand != Player.COMMAND_SEEK_TO_PREVIOUS_MEDIA_ITEM) {
                    rememberBeforeMovingTo(target)
                }
                open(target, position, core.desiredPlay)
                if (seekCommand == Player.COMMAND_SEEK_IN_CURRENT_MEDIA_ITEM) beginSeek(position, opening = true)
            }
            else {
                event(PlaybackEvent.NativeSeekCompleted(core.loadEpoch, core.intentEpoch, position))
                beginSeek(position, opening = false)
                lastProgress = SystemClock.elapsedRealtime(); lastPosition = -1
                val epoch = ++nativeEpoch
                engine.execute(epoch) { command("seek", (position / 1000.0).toString(), "absolute+exact") }
                notifyState(); saveCheckpoint()
            }
        }
        return Futures.immediateVoidFuture()
    }
    override fun handleSetRepeatMode(repeatMode: Int): ListenableFuture<*> { repeat = repeatMode; revision++; notifyState(); saveCheckpoint(); return Futures.immediateVoidFuture() }
    override fun handleSetShuffleModeEnabled(shuffleModeEnabled: Boolean): ListenableFuture<*> {
        if (shuffled == shuffleModeEnabled) return Futures.immediateVoidFuture()
        history.clear()
        shuffled = shuffleModeEnabled; revision++; order = queue.indices.toMutableList()
        if (shuffled && order.isNotEmpty()) { order.remove(index); order.shuffle(); order.add(0, index) }
        notifyState(); saveCheckpoint(); return Futures.immediateVoidFuture()
    }
    override fun handleSetPlaybackParameters(playbackParameters: PlaybackParameters): ListenableFuture<*> {
        rate = playbackParameters.speed.coerceIn(0.5f, 2f)
        engine.execute(nativeEpoch) { property("speed", rate.toString()) }; notifyState(); return Futures.immediateVoidFuture()
    }
    override fun handleSetVolume(volume: Float): ListenableFuture<*> {
        level = volume.coerceIn(0f, 1f); engine.execute(nativeEpoch) { property("volume", (level * if (ducked) 25 else 100).toString()) }
        notifyState(); return Futures.immediateVoidFuture()
    }
    private fun stopOutput(clear: Boolean = false) {
        cancelSeek()
        ++sourceEpoch; val epoch = ++nativeEpoch; event(PlaybackEvent.Pause)
        core = if (clear) PlaybackSnapshot() else core.copy(phase = PlaybackPhase.IDLE)
        loaded = false; openPending = false; pendingSeek = null; stream.cancel(); abandonFocus()
        val lease = currentLease; val key = currentLeaseKey
        currentLease = null; currentLeaseKey = null
        engine.execute(epoch) { stopAndDrain(); main.post { releaseLease(lease, key) } }
        notifyState()
    }
    override fun handleStop(): ListenableFuture<*> { stopOutput(); saveCheckpoint(); return Futures.immediateVoidFuture() }
    override fun handleRelease(): ListenableFuture<*> {
        cancelSeek()
        saveCheckpoint(); closed = true; ++sourceEpoch; abandonFocus(); app.unregisterReceiver(noisy); stream.close()
        audio.unregisterAudioDeviceCallback(usbCallback)
        trace("media_player_released")
        wakeLease.close()
        val lease = currentLease; val key = currentLeaseKey
        currentLease = null; currentLeaseKey = null
        engine.close { releaseLease(lease, key) }
        return Futures.immediateVoidFuture()
    }
    private fun saveCheckpoint() {
        // Metadata and verified local paths only. Never persist remote URLs or headers.
        val copy = queue.map { JSONObject(it.toString()) }
        val json = JSONObject().put("items", JSONArray(copy)).put("index", index).put("position", core.positionMs).put("repeat", repeat).put("shuffle", shuffled)
            .put("rate", rate).put("volume", level).put("gain", gain)
        val value = json.toString()
        // The queue file is small; I/O stays off the MediaSession application thread.
        app.savePlaybackCheckpoint(checkpoint, value)
    }
}
