package com.example.flutter_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.net.Uri
import android.widget.RemoteViews

import org.json.JSONArray
import org.json.JSONObject

class BoslaWidget : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        manager: AppWidgetManager,
        ids: IntArray
    ) {
        render(context)
    }

    override fun onReceive(
        context: Context,
        intent: Intent
    ) {
        super.onReceive(context, intent)

        if (intent.action == ACTION_NEXT) {
            nextTask(context)
        }
    }

    companion object {

        private const val PREFS = "bosla_widget_v1"

        private const val ACTION_NEXT =
            "com.example.flutter_app.BOSLA_NEXT_TASK"

        private fun prefs(context: Context) =
            context.getSharedPreferences(
                PREFS,
                Context.MODE_PRIVATE
            )

        fun installed(context: Context): Boolean {

            val manager =
                AppWidgetManager.getInstance(context)

            val component = ComponentName(
                context,
                BoslaWidget::class.java
            )

            return manager
                .getAppWidgetIds(component)
                .isNotEmpty()
        }

        private fun rows(context: Context): JSONArray {

            val raw = prefs(context)
                .getString("tasks", "[]")

            return try {
                JSONArray(raw ?: "[]")
            } catch (_: Exception) {
                JSONArray()
            }
        }

        fun clear(context: Context) {

            prefs(context)
                .edit()
                .clear()
                .apply()

            WidgetAction.pending = null

            render(context)
        }

        fun sync(
            context: Context,
            data: Map<*, *>
        ) {

            val preferences = prefs(context)

            val owner = data["owner"] as? String ?: ""

            if (owner.isBlank()) {
                clear(context)
                return
            }

            val previousOwner =
                preferences.getString("owner", "")

            val selectedId =
                if (owner == previousOwner) {
                    preferences.getString("selected", "")
                } else {
                    ""
                }

            val tasks = JSONArray()

            val received =
                data["tasks"] as? List<*> ?: emptyList<Any>()

            for (item in received) {

                val task = item as? Map<*, *> ?: continue

                val id = task["id"] as? String ?: continue

                val title =
                    task["title"] as? String ?: continue

                if (id.isBlank()) continue

                val row = JSONObject()

                row.put("id", id)
                row.put("title", title)

                tasks.put(row)
            }

            var selected = ""

            for (index in 0 until tasks.length()) {

                val row = tasks.optJSONObject(index)
                    ?: continue

                if (row.optString("id") == selectedId) {

                    selected = selectedId ?: ""

                    break
                }
            }

            if (selected.isBlank() && tasks.length() > 0) {

                selected = tasks
                    .optJSONObject(0)
                    ?.optString("id") ?: ""
            }

            preferences.edit()
                .putString("owner", owner)
                .putString("tasks", tasks.toString())
                .putString("selected", selected)
                .putBoolean(
                    "ar",
                    data["ar"] as? Boolean ?: false
                )
                .putString(
                    "status",
                    data["status"] as? String ?: ""
                )
                .putString(
                    "sessionTitle",
                    data["sessionTitle"] as? String ?: ""
                )
                .apply()

            render(context)
        }

        private fun nextTask(context: Context) {

            val preferences = prefs(context)

            val tasks = rows(context)

            if (tasks.length() == 0) return

            val selected =
                preferences.getString("selected", "")

            var current = -1

            for (index in 0 until tasks.length()) {

                if (
                    tasks.optJSONObject(index)
                        ?.optString("id") == selected
                ) {
                    current = index
                    break
                }
            }

            val next = (current + 1) % tasks.length()

            val nextId = tasks
                .optJSONObject(next)
                ?.optString("id") ?: return

            preferences.edit()
                .putString("selected", nextId)
                .apply()

            render(context)
        }

        private fun openIntent(
            context: Context,
            action: String,
            owner: String,
            taskId: String
        ): PendingIntent {

            val intent = Intent(
                context,
                WidgetAction::class.java
            )

            intent.action = action

            intent.data = Uri.Builder()
                .scheme("bosla-widget")
                .authority("action")
                .appendPath(action)
                .appendPath(taskId)
                .build()

            intent.putExtra("owner", owner)
            intent.putExtra("taskId", taskId)

            return PendingIntent.getActivity(
                context,
                if (action == "start") 101 else 102,
                intent,

                PendingIntent.FLAG_UPDATE_CURRENT or
                        PendingIntent.FLAG_IMMUTABLE
            )
        }

        fun render(context: Context) {

            val preferences = prefs(context)

            val ar = preferences.getBoolean("ar", false)

            val owner =
                preferences.getString("owner", "") ?: ""

            val selected =
                preferences.getString("selected", "") ?: ""

            val status =
                preferences.getString("status", "") ?: ""

            val sessionTitle =
                preferences.getString("sessionTitle", "") ?: ""

            val active =
                status == "running" || status == "paused"

            val tasks = rows(context)

            var taskTitle = ""
            var position = 0

            for (index in 0 until tasks.length()) {

                val row = tasks.optJSONObject(index)
                    ?: continue

                if (row.optString("id") == selected) {

                    taskTitle = row.optString("title")

                    position = index + 1

                    break
                }
            }

            val views = RemoteViews(
                context.packageName,
                R.layout.bosla_home_widget
            )

            views.setTextViewText(
                R.id.bosla_widget_brand,
                if (ar) "بوصلة" else "Bosla"
            )

            val statusText = when {

                owner.isBlank() ->
                    if (ar) "افتح التطبيق" else "Open app"

                status == "running" ->
                    if (ar) "جلسة نشطة" else "Running"

                status == "paused" ->
                    if (ar) "متوقفة مؤقتًا" else "Paused"

                else ->
                    if (ar) "جاهز" else "Ready"
            }

            views.setTextViewText(
                R.id.bosla_widget_status,
                statusText
            )

            views.setTextColor(
                R.id.bosla_widget_status,

                Color.parseColor(
                    if (status == "paused") {
                        "#F59E0B"
                    } else {
                        "#10B981"
                    }
                )
            )

            val title = when {

                active && sessionTitle.isNotBlank() ->
                    sessionTitle

                active ->
                    if (ar) "جلسة عمل" else "Work session"

                taskTitle.isNotBlank() ->
                    taskTitle

                else ->
                    if (ar) "اختار مهمة" else "Choose a task"
            }

            views.setTextViewText(
                R.id.bosla_widget_task,
                title
            )

            val subtitle = when {

                active ->
                    if (ar) {
                        "اضغط للعودة إلى الجلسة"
                    } else {
                        "Tap to return to your session"
                    }

                tasks.length() > 0 ->
                    if (ar) {
                        "المهمة $position من ${tasks.length()}"
                    } else {
                        "Task $position of ${tasks.length()}"
                    }

                else ->
                    if (ar) {
                        "افتح بوصلة لمزامنة المهام"
                    } else {
                        "Open Bosla to sync tasks"
                    }
            }

            views.setTextViewText(
                R.id.bosla_widget_subtitle,
                subtitle
            )

            val canCycle =
                !active && tasks.length() > 1

            views.setTextViewText(
                R.id.bosla_widget_next,

                if (canCycle) {
                    if (ar) "التالية" else "Next"
                } else {
                    if (ar) "فتح" else "Open"
                }
            )

            views.setTextViewText(
                R.id.bosla_widget_start,

                when {
                    active ->
                        if (ar) "الجلسة الحالية" else "Current session"

                    taskTitle.isBlank() ->
                        if (ar) "اختار مهمة" else "Choose task"

                    else ->
                        if (ar) "ابدأ" else "Start"
                }
            )

            val open = openIntent(
                context,
                "open",
                owner,
                ""
            )

            val start = if (
                !active &&
                selected.isNotBlank() &&
                taskTitle.isNotBlank()
            ) {
                openIntent(
                    context,
                    "start",
                    owner,
                    selected
                )
            } else {
                open
            }

            val next = PendingIntent.getBroadcast(
                context,
                103,

                Intent(
                    context,
                    BoslaWidget::class.java
                ).setAction(ACTION_NEXT),

                PendingIntent.FLAG_UPDATE_CURRENT or
                        PendingIntent.FLAG_IMMUTABLE
            )

            views.setOnClickPendingIntent(
                R.id.bosla_widget_next,

                if (canCycle) next else open
            )

            views.setOnClickPendingIntent(
                R.id.bosla_widget_start,
                start
            )

            views.setOnClickPendingIntent(
                R.id.bosla_widget_brand,
                open
            )

            val manager =
                AppWidgetManager.getInstance(context)

            manager.updateAppWidget(
                ComponentName(
                    context,
                    BoslaWidget::class.java
                ),

                views
            )
        }
    }
}