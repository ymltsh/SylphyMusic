import com.ymltsh.sylphymusic.playbackcore.AudioOutputPrecision

fun main() {
    val modes = AudioOutputPrecision.entries
    for (mode in modes) {
        check(AudioOutputPrecision.parse(mode.wire) == mode)
        check(mode.preferFloat(false) == (mode != AudioOutputPrecision.COMPATIBLE))
        check(mode.preferFloat(true) == (mode == AudioOutputPrecision.HIGH))
    }
    check(AudioOutputPrecision.parse(null) == AudioOutputPrecision.AUTO)
    check(AudioOutputPrecision.parse("invalid") == AudioOutputPrecision.AUTO)
    for (aoFailed in listOf(false, true))
        for (float in listOf(false, true))
            for (retried in listOf(false, true))
                check(AudioOutputPrecision.shouldFallback(aoFailed, float, retried) ==
                    (aoFailed && float && !retried))
    println("AudioOutputPrecisionTest PASS")
}
