package com.example.flutter_app

import android.content.Intent

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val channelName = "bosla/home_widget"

    private var channel: MethodChannel? = null

    override fun configureFlutterEngine(
        flutterEngine: FlutterEngine
    ) {

        super.configureFlutterEngine(flutterEngine)

        channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        )

        channel?.setMethodCallHandler { call, result ->

            try {

                when (call.method) {

                    "installed" -> {

                        result.success(
                            BoslaWidget.installed(this) ||
                                    WidgetAction.pending != null
                        )
                    }

                    "consume" -> {

                        val action = WidgetAction.pending

                        WidgetAction.pending = null

                        result.success(action)
                    }

                    "sync" -> {

                        val data = call.arguments as? Map<*, *>

                        if (data == null) {

                            result.error(
                                "INVALID_DATA",
                                "Widget data is required",
                                null
                            )

                        } else {

                            BoslaWidget.sync(this, data)

                            result.success(null)
                        }
                    }

                    "clear" -> {

                        BoslaWidget.clear(this)

                        result.success(null)
                    }

                    else -> result.notImplemented()
                }

            } catch (error: Exception) {

                result.error(
                    "WIDGET_ERROR",
                    error.message,
                    null
                )
            }
        }
    }

    override fun onNewIntent(intent: Intent) {

        super.onNewIntent(intent)

        setIntent(intent)

        notifyFlutter()
    }

    override fun onResume() {

        super.onResume()

        notifyFlutter()
    }

    private fun notifyFlutter() {

        if (WidgetAction.pending != null) {

            channel?.invokeMethod("wake", null)
        }
    }
}