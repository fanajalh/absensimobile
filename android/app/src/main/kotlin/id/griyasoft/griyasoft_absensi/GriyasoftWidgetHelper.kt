package id.griyasoft.griyasoft_absensi

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import java.io.File
import kotlin.math.sqrt

object GriyasoftWidgetHelper {
    // Keep uncompressed ARGB_8888 bitmap strictly below Android Binder's 1 MB IPC cap.
    private const val MAX_BITMAP_BYTES = 850_000

    fun updateImageWidget(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
        layoutResId: Int,
        rootViewId: Int,
        imageViewId: Int,
        fallbackViewId: Int,
        dataKey: String,
        launchUri: String,
    ) {
        val pendingIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse(launchUri),
        )
        val bitmap = decodeSafeBitmap(widgetData.getString(dataKey, null))

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, layoutResId).apply {
                setOnClickPendingIntent(rootViewId, pendingIntent)
                if (bitmap != null) {
                    setImageViewBitmap(imageViewId, bitmap)
                    setViewVisibility(imageViewId, View.VISIBLE)
                    setViewVisibility(fallbackViewId, View.GONE)
                } else {
                    setViewVisibility(imageViewId, View.GONE)
                    setViewVisibility(fallbackViewId, View.VISIBLE)
                }
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private fun decodeSafeBitmap(imagePath: String?): Bitmap? {
        if (imagePath.isNullOrEmpty()) return null
        val file = File(imagePath)
        if (!file.exists() || !file.isFile || file.length() == 0L) return null

        return try {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(file.absolutePath, bounds)
            if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null

            var sampleSize = 1
            while ((bounds.outWidth / sampleSize) * (bounds.outHeight / sampleSize) * 4L > MAX_BITMAP_BYTES * 4L) {
                sampleSize *= 2
            }

            val options = BitmapFactory.Options().apply {
                inScaled = false
                inPreferredConfig = Bitmap.Config.ARGB_8888
                inSampleSize = sampleSize
            }
            var bitmap = BitmapFactory.decodeFile(file.absolutePath, options) ?: return null

            if (bitmap.byteCount > MAX_BITMAP_BYTES) {
                val scale = sqrt(MAX_BITMAP_BYTES.toDouble() / bitmap.byteCount.toDouble())
                val targetW = (bitmap.width * scale).toInt().coerceAtLeast(1)
                val targetH = (bitmap.height * scale).toInt().coerceAtLeast(1)
                val scaled = Bitmap.createScaledBitmap(bitmap, targetW, targetH, true)
                if (scaled != bitmap) {
                    bitmap.recycle()
                    bitmap = scaled
                }
            }
            bitmap
        } catch (_: Throwable) {
            null
        }
    }
}
