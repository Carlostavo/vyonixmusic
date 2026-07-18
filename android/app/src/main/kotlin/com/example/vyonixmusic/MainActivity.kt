package com.example.vyonixmusic

import android.app.PictureInPictureParams
import android.media.audiofx.Equalizer
import android.os.Build
import android.util.Rational
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private val channelName = "com.example.vyonixmusic/equalizer"
    private val pipChannelName = "com.example.vyonixmusic/video_pip"
    private var equalizer: Equalizer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "attachEqualizer" -> {
                        val sessionId = call.argument<Int>("sessionId") ?: 0
                        try {
                            equalizer?.release()
                            equalizer = Equalizer(0, sessionId).apply {
                                enabled = true
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("EQ_ERROR", e.message, null)
                        }
                    }

                    "setBandLevels" -> {
                        val levels = call.argument<List<Int>>("levels")
                        if (levels == null) {
                            result.error("INVALID", "levels required", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val eq = equalizer ?: run {
                                result.error("NO_EQ", "Equalizer not attached", null)
                                return@setMethodCallHandler
                            }
                            val bands = eq.numberOfBands.toInt()
                            val range = eq.bandLevelRange
                            val minLevel = range[0]
                            val maxLevel = range[1]
                            for (i in 0 until minOf(bands, levels.size)) {
                                val normalized = levels[i].coerceIn(0, 100)
                                val level =
                                    minLevel + ((maxLevel - minLevel) * normalized / 100f).toInt()
                                eq.setBandLevel(i.toShort(), level.toShort())
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("EQ_ERROR", e.message, null)
                        }
                    }

                    "releaseEqualizer" -> {
                        equalizer?.release()
                        equalizer = null
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, pipChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "enter" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val width = call.argument<Int>("width") ?: 16
                        val height = call.argument<Int>("height") ?: 9
                        val params = PictureInPictureParams.Builder()
                            .setAspectRatio(Rational(width.coerceAtLeast(1), height.coerceAtLeast(1)))
                            .build()
                        result.success(enterPictureInPictureMode(params))
                    }

                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        equalizer?.release()
        equalizer = null
        super.onDestroy()
    }
}
