package com.player.ui.layout

import android.content.Context
import android.util.Log
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.widget.LinearLayout
import com.player.ui.base.NativeThemeSystem
import com.player.ui.controls.NativeButton
import com.player.ui.controls.NativeButtonSize
import com.player.ui.controls.NativeButtonStyle
import com.player.ui.controls.NativeCenterCluster
import com.player.ui.controls.NativeColumn
import com.player.ui.controls.NativeRow
import com.player.ui.controls.NativeScrubber
import com.player.ui.controls.NativeSpacer
import com.player.ui.controls.NativeTimeLabel
import com.player.ui.controls.NativeTimeLabelMode
import org.json.JSONObject

/**
 * Result object returned after declarative layout inflation.
 * Contains the top-level view tree and typed, fast O(1) indexed lookups
 * for controls, buttons, scrubbers, and time labels.
 */
data class NativeLayoutResult(
    val rootView: View,
    val controlsById: Map<String, View>,
    val buttons: List<NativeButton>,
    val scrubbers: List<NativeScrubber>,
    val timeLabels: List<NativeTimeLabel>
) {
    @Suppress("UNCHECKED_CAST")
    fun <T : View> getControl(id: String): T? = controlsById[id] as? T
}

/**
 * Universal Native Layout Engine for inflating declarative JSON schemas into
 * pure native view hierarchies on Android with zero JSX overlay overhead.
 */
object NativeLayoutInflater {

    private const val TAG = "NativeLayoutInflater"

    /**
     * Inflates a layout hierarchy from a parsed JSONObject.
     * Ingests design tokens into NativeThemeSystem, instantiates native components,
     * and attaches action dispatch handlers.
     */
    fun inflate(
        context: Context,
        json: JSONObject,
        actionHandler: ((action: String, params: Map<String, Any>?) -> Unit)? = null
    ): NativeLayoutResult? {
        try {
            // 1. Ingest Design Tokens into NativeThemeSystem
            if (json.has("theme")) {
                NativeThemeSystem.updateFromJsonObject(json.optJSONObject("theme"))
            }

            // 2. Identify Root Node
            val rootNode = json.optJSONObject("root") ?: json

            // 3. Traversal registries
            val controlsById = mutableMapOf<String, View>()
            val buttons = mutableListOf<NativeButton>()
            val scrubbers = mutableListOf<NativeScrubber>()
            val timeLabels = mutableListOf<NativeTimeLabel>()

            val rootView = inflateNode(
                context,
                rootNode,
                controlsById,
                buttons,
                scrubbers,
                timeLabels,
                actionHandler
            ) ?: run {
                Log.e(TAG, "Failed to inflate root view node")
                return null
            }

            return NativeLayoutResult(
                rootView = rootView,
                controlsById = controlsById,
                buttons = buttons,
                scrubbers = scrubbers,
                timeLabels = timeLabels
            )
        } catch (e: Exception) {
            Log.e(TAG, "Error inflating layout: ${e.message}", e)
            return null
        }
    }

    /**
     * Inflates a layout hierarchy from a raw JSON string.
     */
    fun inflateFromJSONString(
        context: Context,
        jsonString: String,
        actionHandler: ((action: String, params: Map<String, Any>?) -> Unit)? = null
    ): NativeLayoutResult? {
        return try {
            val json = JSONObject(jsonString)
            inflate(context, json, actionHandler)
        } catch (e: Exception) {
            Log.e(TAG, "Error parsing JSON string: ${e.message}", e)
            null
        }
    }

    /**
     * Inflates a layout hierarchy from a bundled asset file.
     */
    fun inflateFromAsset(
        context: Context,
        assetPath: String,
        actionHandler: ((action: String, params: Map<String, Any>?) -> Unit)? = null
    ): NativeLayoutResult? {
        return try {
            val jsonString = context.assets.open(assetPath).bufferedReader().use { it.readText() }
            inflateFromJSONString(context, jsonString, actionHandler)
        } catch (e: Exception) {
            Log.e(TAG, "Error reading asset $assetPath: ${e.message}", e)
            null
        }
    }

    private fun inflateNode(
        context: Context,
        node: JSONObject,
        controlsById: MutableMap<String, View>,
        buttons: MutableList<NativeButton>,
        scrubbers: MutableList<NativeScrubber>,
        timeLabels: MutableList<NativeTimeLabel>,
        actionHandler: ((action: String, params: Map<String, Any>?) -> Unit)?
    ): View? {
        val type = node.optString("type", "").lowercase()
        val nodeId = node.optString("id", "").takeIf { it.isNotEmpty() }
        val style = node.optJSONObject("style") ?: JSONObject()
        var createdView: View? = null

        when (type) {
            "column" -> {
                val column = NativeColumn(context)

                // Padding
                val padArr = style.optJSONArray("padding")
                if (padArr != null && padArr.length() == 4) {
                    column.setPaddingDp(
                        padArr.optInt(3, 0), // left
                        padArr.optInt(0, 0), // top
                        padArr.optInt(1, 0), // right
                        padArr.optInt(2, 0)  // bottom
                    )
                } else if (style.has("padding")) {
                    val p = style.optInt("padding", 0)
                    column.setPaddingDp(p, p, p, p)
                }

                val spacingDp = style.optInt("spacing", 0)

                // Alignment
                when (style.optString("alignment", "").lowercase()) {
                    "center" -> column.gravity = Gravity.CENTER_HORIZONTAL
                    "leading", "left" -> column.gravity = Gravity.START
                    "trailing", "right" -> column.gravity = Gravity.END
                }

                // Children
                val childrenArr = node.optJSONArray("children")
                if (childrenArr != null) {
                    for (i in 0 until childrenArr.length()) {
                        val childObj = childrenArr.optJSONObject(i) ?: continue
                        val childView = inflateNode(
                            context,
                            childObj,
                            controlsById,
                            buttons,
                            scrubbers,
                            timeLabels,
                            actionHandler
                        ) ?: continue

                        val lp = if (childView is NativeSpacer) {
                            LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1.0f)
                        } else {
                            LinearLayout.LayoutParams(
                                LinearLayout.LayoutParams.MATCH_PARENT,
                                LinearLayout.LayoutParams.WRAP_CONTENT
                            ).apply {
                                if (spacingDp > 0 && i > 0) {
                                    topMargin = dpToPx(context, spacingDp)
                                }
                            }
                        }
                        column.addView(childView, lp)
                    }
                }
                createdView = column
            }

            "row" -> {
                val row = NativeRow(context)

                // Padding
                val padArr = style.optJSONArray("padding")
                if (padArr != null && padArr.length() == 4) {
                    row.setPaddingDp(
                        padArr.optInt(3, 0), // left
                        padArr.optInt(0, 0), // top
                        padArr.optInt(1, 0), // right
                        padArr.optInt(2, 0)  // bottom
                    )
                } else if (style.has("padding")) {
                    val p = style.optInt("padding", 0)
                    row.setPaddingDp(p, p, p, p)
                }

                val spacingDp = style.optInt("spacing", 0)

                // Alignment
                when (style.optString("alignment", "").lowercase()) {
                    "center" -> row.gravity = Gravity.CENTER_VERTICAL
                    "top" -> row.gravity = Gravity.TOP
                    "bottom" -> row.gravity = Gravity.BOTTOM
                }

                // Children
                val childrenArr = node.optJSONArray("children")
                if (childrenArr != null) {
                    for (i in 0 until childrenArr.length()) {
                        val childObj = childrenArr.optJSONObject(i) ?: continue
                        val childView = inflateNode(
                            context,
                            childObj,
                            controlsById,
                            buttons,
                            scrubbers,
                            timeLabels,
                            actionHandler
                        ) ?: continue

                        val lp = when (childView) {
                            is NativeSpacer -> LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.0f)
                            is NativeScrubber -> LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.0f).apply {
                                if (spacingDp > 0 && i > 0) {
                                    leftMargin = dpToPx(context, spacingDp)
                                }
                            }
                            else -> LinearLayout.LayoutParams(
                                LinearLayout.LayoutParams.WRAP_CONTENT,
                                LinearLayout.LayoutParams.WRAP_CONTENT
                            ).apply {
                                if (spacingDp > 0 && i > 0) {
                                    leftMargin = dpToPx(context, spacingDp)
                                }
                            }
                        }
                        row.addView(childView, lp)
                    }
                }
                createdView = row
            }

            "center_cluster" -> {
                val cluster = NativeCenterCluster(context)
                val spacingDp = style.optInt("spacing", 24)

                val childrenArr = node.optJSONArray("children")
                if (childrenArr != null) {
                    for (i in 0 until childrenArr.length()) {
                        val childObj = childrenArr.optJSONObject(i) ?: continue
                        val childView = inflateNode(
                            context,
                            childObj,
                            controlsById,
                            buttons,
                            scrubbers,
                            timeLabels,
                            actionHandler
                        ) ?: continue

                        val lp = LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.WRAP_CONTENT,
                            LinearLayout.LayoutParams.WRAP_CONTENT
                        ).apply {
                            if (spacingDp > 0 && i > 0) {
                                leftMargin = dpToPx(context, spacingDp)
                            }
                        }
                        cluster.addView(childView, lp)
                    }
                }
                createdView = cluster
            }

            "spacer" -> {
                createdView = NativeSpacer(context)
            }

            "button" -> {
                val button = NativeButton(context)

                // Sizing
                when (node.optString("size", "").lowercase()) {
                    "small" -> button.buttonSize = NativeButtonSize.SMALL
                    "large" -> button.buttonSize = NativeButtonSize.LARGE
                    "custom" -> {
                        button.buttonSize = NativeButtonSize.CUSTOM
                        if (node.has("customDimension")) {
                            button.customDimensionDp = node.optInt("customDimension", 48)
                        }
                    }
                    else -> button.buttonSize = NativeButtonSize.MEDIUM
                }

                // Styling
                when (node.optString("style", "").lowercase()) {
                    "clear" -> button.buttonStyle = NativeButtonStyle.CLEAR
                    "solid" -> button.buttonStyle = NativeButtonStyle.SOLID
                    else -> button.buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
                }

                // Icon & Fallback
                val icon = node.optString("icon", "").takeIf { it.isNotEmpty() }
                val fallbackRes = node.optString("fallbackRes", "ic_replay")
                val resId = context.resources.getIdentifier(fallbackRes, "drawable", context.packageName).takeIf { it != 0 }
                    ?: com.player.R.drawable.ic_replay
                button.setIconSource(icon, resId)

                // Badge
                if (node.has("badge")) {
                    button.setBadgeText(node.optString("badge"))
                }

                // Accessibility
                val a11y = node.optJSONObject("accessibility")
                if (a11y != null) {
                    val label = a11y.optString("label", "")
                    val hint = a11y.optString("hint", "").takeIf { it.isNotEmpty() }
                    button.configureAccessibility(label, hint)
                }

                // Action Dispatch
                val action = node.optString("action", "").takeIf { it.isNotEmpty() }
                button.actionIdentifier = action
                if (actionHandler != null && action != null) {
                    button.setOnClickListener {
                        actionHandler(action, mapOf("id" to (nodeId ?: "")))
                    }
                }

                buttons.add(button)
                createdView = button
            }

            "scrubber" -> {
                val scrubber = NativeScrubber(context)
                scrubbers.add(scrubber)
                createdView = scrubber
            }

            "time_label" -> {
                val timeLabel = NativeTimeLabel(context)

                // Mode
                when (node.optString("mode", "").lowercase()) {
                    "duration" -> timeLabel.mode = NativeTimeLabelMode.DURATION
                    "remaining" -> timeLabel.mode = NativeTimeLabelMode.REMAINING
                    "combined" -> timeLabel.mode = NativeTimeLabelMode.COMBINED
                    "live" -> timeLabel.mode = NativeTimeLabelMode.LIVE
                    else -> timeLabel.mode = NativeTimeLabelMode.ELAPSED
                }

                // Tap to toggle
                if (node.has("tapToToggle")) {
                    timeLabel.tapToToggle = node.optBoolean("tapToToggle", false)
                }

                timeLabels.add(timeLabel)
                createdView = timeLabel
            }
        }

        // Registry indexing by id
        if (createdView != null && !nodeId.isNullOrEmpty()) {
            controlsById[nodeId] = createdView
        }

        return createdView
    }

    private fun dpToPx(context: Context, dp: Int): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            dp.toFloat(),
            context.resources.displayMetrics
        ).toInt()
    }
}
