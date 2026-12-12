package com.player.ui

import android.content.Context
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Handler
import android.os.Looper
import android.util.AttributeSet
import android.view.Gravity
import android.view.View
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView
import androidx.media3.exoplayer.ExoPlayer
import com.player.core.PlayerStateCoordinator
import com.player.ui.base.NativeBaseControl
import com.player.ui.base.NativeImmunityMode
import com.player.ui.base.NativeThemeSystem
import com.player.ui.common.menu.MenuOverlayView
import com.player.ui.generated.GeneratedPlayerLayout
import com.player.ui.layers.ChromeControlsBinder
import com.player.ui.layers.ControlLayerState
import com.player.ui.layers.PlaybackControlsBinder
import com.player.ui.layers.SettingsMenuCoordinator
import com.player.ui.layers.TimelineBinder
import com.player.ui.layout.NativeLayoutResult

class ControlLayer @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : FrameLayout(context, attrs, defStyleAttr) {

    var player: ExoPlayer? = null
    var coordinator: PlayerStateCoordinator? = null

    private val state = ControlLayerState()
    private val playbackBinder = PlaybackControlsBinder()
    private val chromeBinder = ChromeControlsBinder()
    private val timelineBinder = TimelineBinder()
    private val menuCoordinator: SettingsMenuCoordinator

    val isPlaying: Boolean
        get() = state.isPlaying
    val isEnded: Boolean
        get() = state.isEnded
    val isMuted: Boolean
        get() = state.isMuted
    val isFullscreen: Boolean
        get() = state.isFullscreen
    val isCustomLayoutEnabled: Boolean
        get() = state.isCustomLayoutEnabled

    var autoHideTimeoutMs: Long
        get() = state.autoHideTimeoutMs
        set(value) {
            state.autoHideTimeoutMs = value
        }

    var currentPlaybackRate: Float
        get() = state.currentPlaybackRate
        set(value) {
            state.currentPlaybackRate = value
        }

    var currentResizeMode: String
        get() = state.currentResizeMode
        set(value) {
            state.currentResizeMode = value
        }

    var onFullscreenToggleRequested: ((Boolean) -> Unit)? = null
    var onCaptionsToggleRequested: (() -> Unit)? = null
    var onPlaybackRateSelected: ((Float) -> Unit)? = null
    var onResizeModeSelected: ((String) -> Unit)? = null
    var onCustomActionRequested: ((action: String, controlId: String) -> Unit)? = null

    val topGradientView: View
    val bottomGradientView: View
    val bufferingSpinner: ProgressBar
    val settingsMenu: MenuOverlayView
    val unsupportedVideoCard: LinearLayout

    var defaultLayoutResult: NativeLayoutResult? = null
        private set
    var customLayoutResult: NativeLayoutResult? = null
        private set
    var activeLayoutResult: NativeLayoutResult? = null
        private set

    private var lastReportedBuffer: Double = -1.0
    private var safeAreaTopInset: Int = 0
    private var safeAreaBottomInset: Int = 0

    private val mainHandler = Handler(Looper.getMainLooper())
    private var isRelayoutScheduled: Boolean = false
    private var isPerformingRelayout: Boolean = false
    private val relayoutRunnable = Runnable {
        isRelayoutScheduled = false
        if (isLayoutRequested && isAttachedToWindow && width > 0 && height > 0) {
            isPerformingRelayout = true
            try {
                measure(
                    MeasureSpec.makeMeasureSpec(width, MeasureSpec.EXACTLY),
                    MeasureSpec.makeMeasureSpec(height, MeasureSpec.EXACTLY)
                )
                layout(left, top, right, bottom)
            } finally {
                isPerformingRelayout = false
            }
        }
    }
    private val autoHideRunnable = Runnable {
        if (settingsMenu.isPresented) return@Runnable
        if (state.isPlaying) {
            hideControls(animated = true)
        }
    }

    private val timeUpdateRunnable = object : Runnable {
        override fun run() {
            player?.let { p ->
                val current = p.currentPosition.toDouble() / 1000.0
                val duration = p.duration.coerceAtLeast(0L).toDouble() / 1000.0
                val buffered = p.bufferedPosition.coerceAtLeast(0L).toDouble() / 1000.0
                val pct = if (duration > 0.0) Math.min(100.0, (buffered / duration) * 100.0) else 0.0

                coordinator?.let {
                    it.notifyEngineTime(current)
                    if (Math.abs(buffered - lastReportedBuffer) >= 0.5 || (duration > 0.0 && buffered >= duration)) {
                        lastReportedBuffer = buffered
                        it.notifyEngineBuffer(buffered)
                    }
                } ?: run {
                    if (!isAnyScrubberActive()) {
                        updateTime(current, duration)
                    }
                    updateBuffer(buffered, pct)
                }
            }
            if (state.isPlaying) {
                mainHandler.postDelayed(this, 250L)
            }
        }
    }

    init {
        layoutParams = LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT)

        // 1. Contrast Gradient Scrims (Top & Bottom)
        topGradientView = View(context).apply {
            isClickable = false
            isFocusable = false
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(Color.argb(165, 0, 0, 0), Color.TRANSPARENT)
            )
        }
        addView(topGradientView, LayoutParams(LayoutParams.MATCH_PARENT, dpToPx(90), Gravity.TOP))

        bottomGradientView = View(context).apply {
            isClickable = false
            isFocusable = false
            background = GradientDrawable(
                GradientDrawable.Orientation.BOTTOM_TOP,
                intArrayOf(Color.argb(185, 0, 0, 0), Color.TRANSPARENT)
            )
        }
        addView(bottomGradientView, LayoutParams(LayoutParams.MATCH_PARENT, dpToPx(100), Gravity.BOTTOM))

        // 2. Buffering Spinner
        bufferingSpinner = ProgressBar(context).apply {
            visibility = View.GONE
            isIndeterminate = true
        }
        val spinnerParams = LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT).apply {
            gravity = Gravity.CENTER
        }
        addView(bufferingSpinner, spinnerParams)

        // 3. Settings Menu Overlay
        settingsMenu = MenuOverlayView(context).apply {
            onDismissListener = {
                if (state.isPlaying) {
                    resetAutoHideTimer()
                }
            }
        }
        addView(settingsMenu)
        menuCoordinator = SettingsMenuCoordinator(this, settingsMenu)

        // 4. Unsupported Video Card (Centered, non-blocking)
        unsupportedVideoCard = buildUnsupportedVideoCard(context)
        val cardParams = LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT).apply {
            gravity = Gravity.CENTER
            bottomMargin = (30 * resources.displayMetrics.density).toInt()
        }
        addView(unsupportedVideoCard, cardParams)

        // 5. Background Tap to Toggle
        setOnClickListener {
            toggleControls()
        }

        // 6. Apply AOT Theme Defaults & Mount Unified Default Template
        state.applyAotGeneratedThemeDefaults()
        activateTemplate(useCustom = false)
    }

    private fun buildUnsupportedVideoCard(context: Context): LinearLayout {
        val density = resources.displayMetrics.density
        return LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            visibility = View.GONE
            val padH = (16 * density).toInt()
            val padV = (12 * density).toInt()
            setPadding(padH, padV, padH, padV)
            background = GradientDrawable().apply {
                setColor(Color.argb(225, 20, 20, 20))
                cornerRadius = 10f * density
                setStroke((1 * density).toInt(), Color.argb(45, 255, 255, 255))
            }
            addView(TextView(context).apply {
                text = "Video format not supported by OS"
                setTextColor(Color.WHITE)
                textSize = 14f
                setTypeface(typeface, android.graphics.Typeface.BOLD)
                gravity = Gravity.CENTER
            })
            addView(TextView(context).apply {
                text = "Playing audio only"
                setTextColor(Color.parseColor("#AAAAAA"))
                textSize = 12f
                gravity = Gravity.CENTER
                setPadding(0, (4 * density).toInt(), 0, 0)
            })
        }
    }

    // --- Unified Template Management ---

    private fun activateTemplate(useCustom: Boolean) {
        val targetResult = if (useCustom) {
            if (customLayoutResult == null) {
                val built = GeneratedPlayerLayout.buildCustom(context)
                customLayoutResult = built
                val insertIndex = indexOfChild(bufferingSpinner).coerceAtLeast(0)
                addView(built.rootView, insertIndex, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
                bindLayoutResult(built)
                built
            } else {
                GeneratedPlayerLayout.applyCustomThemeTokens()
                customLayoutResult!!
            }
        } else {
            if (defaultLayoutResult == null) {
                val built = GeneratedPlayerLayout.buildDefault(context)
                defaultLayoutResult = built
                val insertIndex = indexOfChild(bufferingSpinner).coerceAtLeast(0)
                addView(built.rootView, insertIndex, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
                bindLayoutResult(built)
                built
            } else {
                GeneratedPlayerLayout.applyDefaultThemeTokens()
                defaultLayoutResult!!
            }
        }

        defaultLayoutResult?.let {
            if (it != targetResult) it.rootView.visibility = View.GONE
        }
        customLayoutResult?.let {
            if (it != targetResult) it.rootView.visibility = View.GONE
        }

        activeLayoutResult = targetResult
        state.baseTheme = targetResult.theme.copy()
        targetResult.rootView.visibility = if (state.controlsVisible) View.VISIBLE else View.GONE
        targetResult.rootView.alpha = if (state.controlsVisible) 1.0f else 0.0f

        syncAllStateToActiveLayout()

        if (width > 0 && height > 0) {
            layoutSections(width, height)
        }
        requestLayout()
    }

    fun setEnableCustomLayout(enabled: Boolean) {
        if (state.isCustomLayoutEnabled == enabled && activeLayoutResult != null) return
        state.isCustomLayoutEnabled = enabled
        activateTemplate(useCustom = enabled)
    }

    private fun bindLayoutResult(result: NativeLayoutResult) {
        val interactionHandler: (NativeBaseControl) -> Unit = { control ->
            if (control.immunityMode == NativeImmunityMode.NONE) {
                resetAutoHideTimer()
            }
        }

        result.buttons.forEach { btn ->
            btn.onInteractionOccurred = interactionHandler
            btn.onTap = { _ ->
                btn.actionIdentifier?.let { action ->
                    handleAction(action, btn.controlIdentifier ?: "")
                }
            }
        }

        result.scrubbers.forEach { scrubber ->
            scrubber.onInteractionOccurred = interactionHandler
            scrubber.onScrubStart = { _ ->
                onScrubStarted()
            }
            scrubber.onScrubUpdate = { sb, timeSeconds ->
                coordinator?.scrubTo(timeSeconds) ?: run {
                    timelineBinder.updateTimeLabelsOnly(timeSeconds, sb.durationSeconds, activeLayoutResult)
                }
            }
            scrubber.onScrubEnd = { _, timeSeconds ->
                onScrubEnded(timeSeconds)
            }
        }

        result.timeLabels.forEach { timeLabel ->
            timeLabel.onInteractionOccurred = interactionHandler
        }
    }

    private fun syncAllStateToActiveLayout() {
        val layout = activeLayoutResult
        timelineBinder.syncThemeTokens(state, layout, settingsMenu)
        chromeBinder.syncTitle(state, layout)
        chromeBinder.syncCustomIcons(state, layout)
        timelineBinder.syncSliderThumb(state, layout)
        playbackBinder.syncSkipControls(state, layout)
        playbackBinder.syncMuteControls(state, layout)
        timelineBinder.syncFullscreenControls(state, layout)
        playbackBinder.syncPlayState(state, layout)
        playbackBinder.syncVisibility(state, layout)
        chromeBinder.syncVisibility(state, layout)
        timelineBinder.syncVisibility(state, layout)
        timelineBinder.updateTime(state.lastCurrentTime, state.lastDuration, state, layout)
        timelineBinder.updateBuffer(state.lastBufferedTime, state.lastBufferPct, state, layout)
    }

    private fun isAnyScrubberActive(): Boolean {
        return activeLayoutResult?.scrubbers?.any { it.isScrubbing } == true
    }

    fun updateTime(currentTime: Double, duration: Double) {
        timelineBinder.updateTime(currentTime, duration, state, activeLayoutResult)
    }

    fun updateBuffer(bufferedTime: Double, percentage: Double = 0.0) {
        timelineBinder.updateBuffer(bufferedTime, percentage, state, activeLayoutResult)
    }

    internal fun handleAction(action: String, controlId: String = "") {
        resetAutoHideTimer()
        when (action) {
            "player:togglePlay" -> onPlayPauseClicked()
            "player:rewind15" -> onRewindClicked(state.skipIntervalSeconds)
            "player:forward15" -> onForwardClicked(state.skipIntervalSeconds)
            "player:toggleMute" -> playbackBinder.triggerToggleMute(state, activeLayoutResult, coordinator, player)
            "player:fullscreen" -> onFullscreenClicked()
            "player:back" -> onBackClicked()
            "player:captions" -> onCaptionsClicked()
            "player:settings" -> onSettingsClicked()
            else -> onCustomActionRequested?.invoke(action, controlId)
        }
    }

    fun attachPlayer(exoPlayer: ExoPlayer, playerCoordinator: PlayerStateCoordinator? = null) {
        this.player = exoPlayer
        this.coordinator = playerCoordinator
        state.isPlaying = exoPlayer.isPlaying
        playbackBinder.syncPlayState(state, activeLayoutResult)
    }

    fun setPlaying(playing: Boolean, isEnded: Boolean = false) {
        val wasPlaying = state.isPlaying
        val wasEnded = state.isEnded
        state.isPlaying = playing
        state.isEnded = isEnded
        playbackBinder.syncPlayState(state, activeLayoutResult)

        if (playing) {
            startTimeUpdates()
            resetAutoHideTimer()
        } else {
            stopTimeUpdates()
            showControls(animated = true)
        }

        if (isEnded) {
            if (!wasEnded) announceForAccessibility("Ended")
        } else if (playing != wasPlaying) {
            announceForAccessibility(if (playing) "Playing" else "Paused")
        }
    }

    fun setMuted(muted: Boolean) {
        state.isMuted = muted
        playbackBinder.syncMuteControls(state, activeLayoutResult)
    }

    fun setBuffering(buffering: Boolean) {
        val wasBuffering = bufferingSpinner.visibility == View.VISIBLE
        bufferingSpinner.visibility = if (buffering) View.VISIBLE else View.GONE
        if (buffering && !wasBuffering) {
            announceForAccessibility("Buffering")
        }
    }

    // --- Playback Actions (kept public for unit tests & direct triggers) ---

    fun onPlayPauseClicked() {
        resetAutoHideTimer()
        playbackBinder.triggerTogglePlayPause(state, coordinator, player)
    }

    fun onRewindClicked(seconds: Int = state.skipIntervalSeconds) {
        resetAutoHideTimer()
        playbackBinder.triggerStepSeek(-Math.abs(seconds), state, coordinator, player)
    }

    fun onForwardClicked(seconds: Int = state.skipIntervalSeconds) {
        resetAutoHideTimer()
        playbackBinder.triggerStepSeek(Math.abs(seconds), state, coordinator, player)
    }

    fun onScrubStarted() {
        cancelAutoHideTimer()
        coordinator?.startScrubbing()
    }

    fun onScrubbing(timeSeconds: Double) {
        coordinator?.scrubTo(timeSeconds) ?: timelineBinder.updateTimeLabelsOnly(timeSeconds, state.lastDuration, activeLayoutResult)
    }

    fun onScrubEnded(timeSeconds: Double) {
        coordinator?.let {
            it.endScrubbing(timeSeconds)
        } ?: run {
            player?.seekTo((timeSeconds * 1000.0).toLong())
        }
        if (state.isPlaying) {
            resetAutoHideTimer()
        }
    }

    fun onFullscreenClicked() {
        resetAutoHideTimer()
        onFullscreenToggleRequested?.invoke(!state.isFullscreen)
    }

    fun onBackClicked() {
        resetAutoHideTimer()
        if (state.isFullscreen) {
            onFullscreenToggleRequested?.invoke(false)
        }
    }

    fun onCaptionsClicked() {
        resetAutoHideTimer()
        onCaptionsToggleRequested?.invoke()
    }

    fun onSettingsClicked() {
        cancelAutoHideTimer()
        menuCoordinator.present(
            state = state,
            coordinator = coordinator,
            onPlaybackRateSelected = onPlaybackRateSelected,
            onResizeModeSelected = onResizeModeSelected
        )
    }

    // --- Runtime Prop Setters ---

    fun setFullscreen(fullscreen: Boolean) {
        state.isFullscreen = fullscreen
        timelineBinder.syncFullscreenControls(state, activeLayoutResult)
        player?.let { p ->
            val current = p.currentPosition.toDouble() / 1000.0
            val duration = p.duration.coerceAtLeast(0L).toDouble() / 1000.0
            val buffered = p.bufferedPosition.coerceAtLeast(0L).toDouble() / 1000.0
            updateTime(current, duration)
            val pct = if (duration > 0.0) Math.min(100.0, (buffered / duration) * 100.0) else 0.0
            updateBuffer(buffered, pct)
        }
    }

    fun setShowFullscreenButton(show: Boolean) {
        state.showFullscreenButton = show
        timelineBinder.syncVisibility(state, activeLayoutResult)
    }

    fun setVideoTrackSupported(supported: Boolean) {
        post {
            unsupportedVideoCard.visibility = if (supported) View.GONE else View.VISIBLE
            if (!supported) {
                announceForAccessibility("Video format not supported by OS. Playing audio only.")
            }
        }
    }

    fun setCustomIconsJson(jsonString: String?) {
        state.customIcons.clear()
        state.customIcons.putAll(state.aotIcons)
        if (!jsonString.isNullOrEmpty()) {
            try {
                val json = org.json.JSONObject(jsonString)
                val keys = json.keys()
                while (keys.hasNext()) {
                    val k = keys.next()
                    val v = json.optString(k, "")
                    if (v.isNotEmpty()) {
                        state.customIcons[k] = v
                    }
                }
            } catch (_: Exception) {}
        }
        syncAllStateToActiveLayout()
    }

    fun setAccentColor(colorHex: String?) {
        state.explicitAccentColor = NativeThemeSystem.parseColorSafe(colorHex) ?: state.aotAccentColor
        timelineBinder.syncThemeTokens(state, activeLayoutResult, settingsMenu)
    }

    fun setTrackColor(colorHex: String?) {
        state.explicitTrackColor = NativeThemeSystem.parseColorSafe(colorHex) ?: state.aotTrackColor
        timelineBinder.syncThemeTokens(state, activeLayoutResult, settingsMenu)
    }

    fun setBufferColor(colorHex: String?) {
        state.explicitBufferColor = NativeThemeSystem.parseColorSafe(colorHex) ?: state.aotBufferColor
        timelineBinder.syncThemeTokens(state, activeLayoutResult, settingsMenu)
    }

    fun setSkipInterval(seconds: Int) {
        if (seconds > 0) {
            state.skipIntervalSeconds = seconds
            playbackBinder.syncSkipControls(state, activeLayoutResult)
        }
    }

    fun setShowRewindButton(show: Boolean) {
        state.showRewindButton = show
        playbackBinder.syncVisibility(state, activeLayoutResult)
    }

    fun setShowForwardButton(show: Boolean) {
        state.showForwardButton = show
        playbackBinder.syncVisibility(state, activeLayoutResult)
    }

    fun setShowPlayPauseButton(show: Boolean) {
        state.showPlayPauseButton = show
        playbackBinder.syncVisibility(state, activeLayoutResult)
    }

    fun setShowSettingsButton(show: Boolean) {
        state.showSettingsButton = show
        chromeBinder.syncVisibility(state, activeLayoutResult)
    }

    fun setTitle(title: String) {
        state.titleText = title
        chromeBinder.syncTitle(state, activeLayoutResult)
    }

    fun setCaptionsVisible(visible: Boolean) {
        state.captionsVisible = visible
        chromeBinder.syncVisibility(state, activeLayoutResult)
    }

    fun setCaptionsActive(active: Boolean) {
        state.captionsActive = active
        chromeBinder.syncVisibility(state, activeLayoutResult)
    }

    fun setControlsAllowed(allowed: Boolean) {
        state.controlsAllowed = allowed
        if (!allowed) {
            cancelAutoHideTimer()
            state.controlsVisible = false
            visibility = View.GONE
        } else {
            visibility = View.VISIBLE
            showControls(animated = false)
        }
    }

    fun setControlsVisible(visible: Boolean) {
        setControlsAllowed(visible)
    }

    // --- Time Updater ---

    private fun startTimeUpdates() {
        stopTimeUpdates()
        mainHandler.post(timeUpdateRunnable)
    }

    private fun stopTimeUpdates() {
        mainHandler.removeCallbacks(timeUpdateRunnable)
    }

    // --- Visibility & Inactivity Auto-Hide Lifecycle ---

    fun toggleControls() {
        if (!state.controlsAllowed) return
        if (state.controlsVisible) {
            hideControls(animated = true)
        } else {
            showControls(animated = true)
        }
    }

    fun showControls(animated: Boolean) {
        if (!state.controlsAllowed) return
        cancelAutoHideTimer()
        state.controlsVisible = true

        val targets = listOfNotNull(activeLayoutResult?.rootView, topGradientView, bottomGradientView)
        targets.forEach { view ->
            view.visibility = View.VISIBLE
            if (animated) {
                view.animate().alpha(1.0f).setDuration(250).start()
            } else {
                view.alpha = 1.0f
            }
        }

        if (state.isPlaying) {
            scheduleAutoHideTimer()
        }
    }

    fun hideControls(animated: Boolean) {
        cancelAutoHideTimer()
        state.controlsVisible = false

        val targets = listOfNotNull(activeLayoutResult?.rootView, topGradientView, bottomGradientView)
        targets.forEach { view ->
            if (animated) {
                view.animate().alpha(0.0f).setDuration(250).withEndAction {
                    if (!state.controlsVisible) view.visibility = View.GONE
                }.start()
            } else {
                view.alpha = 0.0f
                view.visibility = View.GONE
            }
        }
    }

    fun resetAutoHideTimer() {
        cancelAutoHideTimer()
        if (state.isPlaying) {
            scheduleAutoHideTimer()
        }
    }

    private fun scheduleAutoHideTimer() {
        cancelAutoHideTimer()
        if (state.autoHideTimeoutMs > 0L) {
            mainHandler.postDelayed(autoHideRunnable, state.autoHideTimeoutMs)
        }
    }

    private fun cancelAutoHideTimer() {
        mainHandler.removeCallbacks(autoHideRunnable)
    }

    fun setSafeAreaInsets(topInset: Int, bottomInset: Int) {
        if (this.safeAreaTopInset == topInset && this.safeAreaBottomInset == bottomInset) return
        this.safeAreaTopInset = topInset
        this.safeAreaBottomInset = bottomInset
        if (width > 0 && height > 0) {
            layoutSections(width, height)
        }
        requestLayout()
    }

    private fun layoutSections(width: Int, height: Int) {
        if (width <= 0 || height <= 0) return

        val topGradH = minOf((height * 0.45f).toInt(), maxOf(dpToPx(90), safeAreaTopInset + dpToPx(54)))
        topGradientView.measure(
            MeasureSpec.makeMeasureSpec(width, MeasureSpec.EXACTLY),
            MeasureSpec.makeMeasureSpec(topGradH, MeasureSpec.EXACTLY)
        )
        topGradientView.layout(0, 0, width, topGradH)

        val bottomGradH = maxOf(dpToPx(100), safeAreaBottomInset + dpToPx(54))
        val bottomGradTop = (height - bottomGradH).coerceAtLeast(0)
        bottomGradientView.measure(
            MeasureSpec.makeMeasureSpec(width, MeasureSpec.EXACTLY),
            MeasureSpec.makeMeasureSpec(bottomGradH, MeasureSpec.EXACTLY)
        )
        bottomGradientView.layout(0, bottomGradTop, width, bottomGradTop + bottomGradH)

        val safeHeight = (height - safeAreaTopInset - safeAreaBottomInset).coerceAtLeast(0)
        activeLayoutResult?.rootView?.let { root ->
            root.measure(
                MeasureSpec.makeMeasureSpec(width, MeasureSpec.EXACTLY),
                MeasureSpec.makeMeasureSpec(safeHeight, MeasureSpec.EXACTLY)
            )
            root.layout(0, safeAreaTopInset, width, safeAreaTopInset + safeHeight)
        }

        val centerY = safeAreaTopInset + safeHeight / 2
        val spinnerW = bufferingSpinner.measuredWidth
        val spinnerH = bufferingSpinner.measuredHeight
        val spinnerLeft = (width - spinnerW) / 2
        val spinnerTop = centerY - spinnerH / 2
        bufferingSpinner.layout(spinnerLeft, spinnerTop, spinnerLeft + spinnerW, spinnerTop + spinnerH)
    }

    override fun requestLayout() {
        super.requestLayout()
        // Fallback when hosted inside a parent that suppresses requestLayout() (e.g., ReactViewGroup).
        if (!isPerformingRelayout && !isRelayoutScheduled && isAttachedToWindow && width > 0 && height > 0) {
            isRelayoutScheduled = true
            post(relayoutRunnable)
        }
    }

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        super.onLayout(changed, left, top, right, bottom)
        layoutSections(right - left, bottom - top)
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        player?.let { p ->
            val current = p.currentPosition.toDouble() / 1000.0
            val duration = p.duration.coerceAtLeast(0L).toDouble() / 1000.0
            val buffered = p.bufferedPosition.coerceAtLeast(0L).toDouble() / 1000.0
            coordinator?.notifyEngineTime(current)
            updateTime(current, duration)
            val pct = if (duration > 0.0) Math.min(100.0, (buffered / duration) * 100.0) else 0.0
            updateBuffer(buffered, pct)
        }
        if (player?.isPlaying == true || state.isPlaying) {
            state.isPlaying = true
            playbackBinder.syncPlayState(state, activeLayoutResult)
            startTimeUpdates()
            resetAutoHideTimer()
        }
    }

    override fun onDetachedFromWindow() {
        super.onDetachedFromWindow()
        removeCallbacks(relayoutRunnable)
        isRelayoutScheduled = false
        cancelAutoHideTimer()
        stopTimeUpdates()
    }

    private fun dpToPx(dp: Int): Int {
        return (dp * resources.displayMetrics.density).toInt()
    }
}
