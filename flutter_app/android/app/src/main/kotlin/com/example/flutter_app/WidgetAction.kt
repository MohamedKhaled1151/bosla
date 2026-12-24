package com.example.flutter_app

import android.app.Activity
import android.content.Intent
import android.os.Bundle

class WidgetAction : Activity() {

    companion object {

        @Volatile
        var pending: Map<String, String>? = null
    }

    override fun onCreate(savedInstanceState: Bundle?) {

        super.onCreate(savedInstanceState)

        val action = intent.action ?: "open"

        pending = mapOf(
            "action" to action,

            "owner" to (
                    intent.getStringExtra("owner") ?: ""
                    ),

            "taskId" to (
                    intent.getStringExtra("taskId") ?: ""
                    )
        )

        val launch = Intent(
            this,
            MainActivity::class.java
        )

        launch.addFlags(
            Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
        )

        startActivity(launch)

        finish()
    }
}