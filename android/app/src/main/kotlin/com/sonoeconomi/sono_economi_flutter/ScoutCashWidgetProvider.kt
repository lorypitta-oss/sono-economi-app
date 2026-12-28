package com.sonoeconomi.sono_economi_flutter

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.graphics.Color
import android.net.Uri
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray

class ScoutCashWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
            renderWidget(context, appWidgetManager, appWidgetId, options)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        renderWidget(context, appWidgetManager, appWidgetId, newOptions)
    }

    private fun renderWidget(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        options: Bundle
    ) {
        val prefs = HomeWidgetPlugin.getData(context)
        val balanceText = prefs.getString("balance_text", "0,00 €") ?: "0,00 €"
        val recentJson = prefs.getString("recent_tx_json", "[]") ?: "[]"

        val minWidth = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 110)
        val minHeight = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 110)

        // Resta cassa in 2x2; passa al foglio lista solo quando viene allargato
        val isExpanded = minWidth >= 230 || minHeight >= 230
        val layoutId = if (isExpanded) R.layout.widget_scout_large else R.layout.widget_scout_small
        val views = RemoteViews(context.packageName, layoutId)

        views.setTextViewText(R.id.widget_balance, balanceText)

        // Tap sul corpo del widget -> apre normalmente l'app
        val openHomeIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("sonoeconomi://home")
        )
        views.setOnClickPendingIntent(R.id.widget_root, openHomeIntent)

        // Tap sul pulsante + -> apre direttamente Aggiungi Movimento
        val openAddIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("sonoeconomi://add")
        )
        views.setOnClickPendingIntent(R.id.widget_add_btn, openAddIntent)

        if (isExpanded) {
            views.removeAllViews(R.id.widget_tx_container)
            val maxRows = when {
                minHeight < 210 -> 3
                minHeight < 265 -> 4
                minHeight < 320 -> 5
                else -> 6
            }

            try {
                val arr = JSONArray(recentJson)
                val count = minOf(arr.length(), maxRows)

                if (count == 0) {
                    views.setViewVisibility(R.id.widget_empty, View.VISIBLE)
                } else {
                    views.setViewVisibility(R.id.widget_empty, View.GONE)
                    for (i in 0 until count) {
                        val item = arr.getJSONObject(i)
                        val isIncome = item.optString("type") == "entrata"
                        val title = item.optString("title", "Movimento")
                        val amount = item.optString("amount", "0,00 €")

                        val row = RemoteViews(context.packageName, R.layout.widget_tx_row)
                        val color = Color.parseColor(if (isIncome) "#2F6F4E" else "#D95D39")

                        row.setTextViewText(R.id.row_sign, if (isIncome) "+" else "-")
                        row.setTextColor(R.id.row_sign, color)
                        row.setTextViewText(R.id.row_title, title)
                        row.setTextViewText(R.id.row_amount, amount)
                        row.setTextColor(R.id.row_amount, color)

                        if (i == count - 1) {
                            row.setViewVisibility(R.id.row_divider, View.GONE)
                        }
                        views.addView(R.id.widget_tx_container, row)
                    }
                }
            } catch (_: Exception) {
                views.setViewVisibility(R.id.widget_empty, View.VISIBLE)
            }
        }

        appWidgetManager.updateAppWidget(appWidgetId, views)
    }
}
