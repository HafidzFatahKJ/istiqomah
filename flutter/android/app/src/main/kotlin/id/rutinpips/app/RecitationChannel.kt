package id.rutinpips.app

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** Pemutar murottal dari internet. Urutan ayatnya diatur di murottal.dart. */
class RecitationChannel(private val activity: Activity) {
    /** Satu ayat. ready: siap diputar. wanted: diputar begitu siap. */
    private class Track(val url: String, val player: MediaPlayer) {
        var ready = false
        var wanted = false
        var failed = false
    }

    private val audio by lazy { activity.getSystemService(AudioManager::class.java) }
    private val style = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build()
    private val focus by lazy {
        // Telepon atau aplikasi lain yang bersuara membuat murottal berhenti sementara.
        AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN).setAudioAttributes(style).setWillPauseWhenDucked(true).setOnAudioFocusChangeListener { if (it < 0) pause() }.build()
    }
    private val unplugged = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) = pause()
    }
    private var channel: MethodChannel? = null
    private var current: Track? = null
    private var ahead: Track? = null
    private var active = false

    fun attach(messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, "istiqomah/murottal").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "play" -> play(call.argument("url")!!, call.argument("next"))
                    "pause" -> pause()
                    "resume" -> resume()
                    "stop" -> stop()
                    else -> return@setMethodCallHandler result.notImplemented()
                }
                result.success(null)
            }
        }
    }

    private fun tell(event: String, track: Track) {
        if (track === current) channel?.invokeMethod(event, track.url)
    }

    private fun prepare(url: String): Track {
        val track = Track(url, MediaPlayer())
        track.player.setAudioAttributes(style)
        track.player.setOnPreparedListener {
            track.ready = true
            if (track.wanted) it.start()
        }
        track.player.setOnCompletionListener { if (!track.failed) tell("ended", track) }
        track.player.setOnErrorListener { _, _, _ ->
            track.failed = true
            tell("error", track)
            true
        }
        try {
            track.player.setDataSource(url)
            track.player.prepareAsync()
        } catch (error: Exception) {
            track.failed = true
        }
        return track
    }

    private fun play(url: String, next: String?) {
        val before = current
        val waiting = ahead
        ahead = null
        // Ayat yang gagal disiapkan dicoba sekali lagi saat gilirannya tiba.
        val track = if (waiting?.url == url && !waiting.failed) waiting else prepare(url).also { waiting?.player?.release() }
        current = track
        before?.player?.release()
        open()
        track.wanted = true
        if (track.failed) return tell("error", track)
        if (track.ready) track.player.start()
        if (next != null) ahead = prepare(next)
    }

    private fun open() {
        if (active) return
        active = true
        audio.requestAudioFocus(focus)
        ContextCompat.registerReceiver(activity, unplugged, IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY), ContextCompat.RECEIVER_NOT_EXPORTED)
    }

    private fun pause() {
        val track = current ?: return
        track.wanted = false
        if (track.ready && track.player.isPlaying) track.player.pause()
        tell("paused", track)
    }

    private fun resume() {
        val track = current ?: return
        audio.requestAudioFocus(focus)
        track.wanted = true
        if (track.ready) track.player.start()
        tell("playing", track)
    }

    private fun stop() {
        current?.player?.release()
        ahead?.player?.release()
        current = null
        ahead = null
        if (!active) return
        active = false
        audio.abandonAudioFocusRequest(focus)
        activity.unregisterReceiver(unplugged)
    }

    fun close() = stop()
}
