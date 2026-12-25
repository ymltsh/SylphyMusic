package com.ymltsh.sylphymusic.playbackcore

/** PCM negotiation policy, not a promise about the Android mixer or DAC. */
enum class AudioOutputPrecision(val wire: String) {
    AUTO("auto"),
    HIGH("high"),
    COMPATIBLE("compatible");

    fun preferFloat(known16BitLossless: Boolean): Boolean = when (this) {
        AUTO -> !known16BitLossless
        HIGH -> true
        COMPATIBLE -> false
    }

    companion object {
        fun parse(value: String?) = entries.firstOrNull { it.wire == value } ?: AUTO

        // Only retry the exact audio output initialization failure, once.
        fun shouldFallback(aoInitFailed: Boolean, floatAttempt: Boolean, retried: Boolean) =
            aoInitFailed && floatAttempt && !retried
    }
}
