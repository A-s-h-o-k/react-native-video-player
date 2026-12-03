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
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import com.player.R
import com.player.ui.sections.BottomSection
import com.player.ui.sections.BottomSectionListener
import com.player.ui.sections.CenterSection
import com.player.ui.sections.CenterSectionListener
import com.player.ui.sections.TopSection
import com.player.ui.sections.TopSectionListener
import com.player.ui.common.menu.MenuItem
import com.player.ui.common.menu.MenuOverlayView

class ControlLayer @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : FrameLayout(context, attrs, defStyleAttr), CenterSectionListener, BottomSectionListener, TopSectionListener {

    var player: ExoPlayer? = null
    var coordinator: com.player.core.PlayerStateCoordinator? = null
    var isPlaying: Boolean = false
        private set
    var isEnded: Boolean = false
        private set
    var isFullscreen: Boolean = false
        private set
    var onFullscreenToggleRequested: ((Boolean) -> Unit)? = null
    var onCaptionsToggleRequested: (() -> Unit)? = null
    var onPlaybackRateSelected: ((Float) -> Unit)? = null
    var onResizeModeSelected: ((String) -> Unit)? = null
    var autoHideTimeoutMs: Long = 5000L

    var currentPlaybackRate: Float = 1.0f
    var currentResizeMode: String = "contain"

    val topSection: TopSection
    val centerSection: CenterSection
    val bottomSection: BottomSection
    val bufferingSpinner: ProgressBar
    val settingsMenu: MenuOverlayView
    val unsupportedVideoCard: LinearLayout

    var isCustomLayoutEnabled: Boolean = false
        private set
    var customLayoutResult: com.player.ui.layout.NativeLayoutResult? = null
        private set

    private var controlsVisible: Boolean = true
    private var lastReportedBuffer: Double = -1.0
    private val mainHandler = Handler(Looper.getMainLooper())
    private val autoHideRunnable = Runnable {
        if (settingsMenu.isPresented) return@Runnable
        if (isPlaying) {
            hideControls(animated = true)
        }
    }

    private val timeUpdateRunnable = object : Runnable {
        override fun run() {
            player?.let { p ->
                val current = p.currentPosition.toDouble() / 1000.0
                val duration = p.duration.coerceAtLeast(0L).toDouble() / 1000.0
                val buffered = p.bufferedPosition.coerceAtLeast(0L).toDouble() / 1000.0
                coordinator?.notifyEngineTime(current)
                if (Math.abs(buffered - lastReportedBuffer) >= 0.5 || (duration > 0.0 && buffered >= duration)) {
                    lastReportedBuffer = buffered
                    coordinator?.notifyEngineBuffer(buffered)
                }
                bottomSection.updateTime(current, duration)
                val pct = if (duration > 0.0) Math.min(100.0, (buffered / duration) * 100.0) else 0.0
                bottomSection.updateBuffer(buffered, pct)

                if (isCustomLayoutEnabled) {
                    customLayoutResult?.let { res ->
                        res.timeLabels.forEach { label ->
                            label.updateTime(current, duration)
                        }
                        res.scrubbers.forEach { scrubber ->
                            if (!scrubber.isScrubbing) {
                                scrubber.durationSeconds = duration
                                val prog = if (duration > 0.0) (current / duration).toFloat() else 0f
                                val bufProg = if (duration > 0.0) (buffered / duration).toFloat() else 0f
                                scrubber.setProgress(prog)
                                scrubber.setBufferProgress(bufProg)
                            }
                        }
                    }
                }
            }
            if (isPlaying) {
                mainHandler.postDelayed(this, 250L) // 4 times a second
            }
        }
    }

    init {
        // Full bleed overlay
        layoutParams = LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT)

        // 1. Top Section
        topSection = TopSection(context).apply {
            listener = this@ControlLayer
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(Color.argb(165, 0, 0, 0), Color.TRANSPARENT)
            )
        }
        val topParams = LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT).apply {
            gravity = Gravity.TOP
        }
        addView(topSection, topParams)

        // 2. Center Section
        centerSection = CenterSection(context).apply {
            listener = this@ControlLayer
        }
        val centerParams = LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT).apply {
            gravity = Gravity.CENTER
        }
        addView(centerSection, centerParams)

        // 3. Bottom Section
        bottomSection = BottomSection(context).apply {
            listener = this@ControlLayer
            background = GradientDrawable(
                GradientDrawable.Orientation.BOTTOM_TOP,
                intArrayOf(Color.argb(185, 0, 0, 0), Color.TRANSPARENT)
            )
        }
        val bottomParams = LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT).apply {
            gravity = Gravity.BOTTOM
        }
        addView(bottomSection, bottomParams)

        // 4. Buffering Spinner
        bufferingSpinner = ProgressBar(context).apply {
            visibility = View.GONE
            isIndeterminate = true
        }
        val spinnerParams = LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT).apply {
            gravity = Gravity.CENTER
        }
        addView(bufferingSpinner, spinnerParams)

        // 5. Settings Menu Overlay (Z: 2)
        settingsMenu = MenuOverlayView(context).apply {
            onDismissListener = {
                if (isPlaying) {
                    resetAutoHideTimer()
                }
            }
        }
        addView(settingsMenu)

        // 5b. Unsupported Video Card (Centered, non-blocking)
        unsupportedVideoCard = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            visibility = View.GONE
            val padH = (16 * resources.displayMetrics.density).toInt()
            val padV = (12 * resources.displayMetrics.density).toInt()
            setPadding(padH, padV, padH, padV)
            background = GradientDrawable().apply {
                setColor(Color.argb(225, 20, 20, 20))
                cornerRadius = 10f * resources.displayMetrics.density
                setStroke((1 * resources.displayMetrics.density).toInt(), Color.argb(45, 255, 255, 255))
            }
            val titleView = TextView(context).apply {
                text = "Video format not supported by OS"
                setTextColor(Color.WHITE)
                textSize = 14f
                setTypeface(typeface, android.graphics.Typeface.BOLD)
                gravity = Gravity.CENTER
            }
            val subView = TextView(context).apply {
                text = "Playing audio only"
                setTextColor(Color.parseColor("#AAAAAA"))
                textSize = 12f
                gravity = Gravity.CENTER
                setPadding(0, (4 * resources.displayMetrics.density).toInt(), 0, 0)
            }
            addView(titleView)
            addView(subView)
        }
        val cardParams = LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT).apply {
            gravity = Gravity.CENTER
            bottomMargin = (30 * resources.displayMetrics.density).toInt()
        }
        addView(unsupportedVideoCard, cardParams)

        // 6. Background Tap to Toggle
        setOnClickListener {
            toggleControls()
        }

        // 7. Apply AOT Build-Time Compiled Theme (Zero Runtime Overhead)
        applyAotGeneratedTheme()
    }

    private fun applyAotGeneratedTheme() {
        autoHideTimeoutMs = com.player.ui.generated.PlayerThemeGenerated.AUTO_HIDE_TIMEOUT.toLong()
        setAccentColor(com.player.ui.generated.PlayerThemeGenerated.ACCENT_COLOR)
        setTrackColor(com.player.ui.generated.PlayerThemeGenerated.TRACK_COLOR)
        setBufferColor(com.player.ui.generated.PlayerThemeGenerated.BUFFER_COLOR)
        setSkipInterval(com.player.ui.generated.PlayerThemeGenerated.SKIP_INTERVAL)
        setShowRewindButton(com.player.ui.generated.PlayerThemeGenerated.SHOW_REWIND_BUTTON)
        setShowForwardButton(com.player.ui.generated.PlayerThemeGenerated.SHOW_FORWARD_BUTTON)
        setShowPlayPauseButton(com.player.ui.generated.PlayerThemeGenerated.SHOW_PLAY_PAUSE_BUTTON)
        setShowFullscreenButton(com.player.ui.generated.PlayerThemeGenerated.SHOW_FULLSCREEN_BUTTON)

        val aotIcons = mutableMapOf<String, String>()
        if (com.player.ui.generated.PlayerThemeGenerated.ICON_PLAY.isNotEmpty()) aotIcons["play"] = com.player.ui.generated.PlayerThemeGenerated.ICON_PLAY
        if (com.player.ui.generated.PlayerThemeGenerated.ICON_PAUSE.isNotEmpty()) aotIcons["pause"] = com.player.ui.generated.PlayerThemeGenerated.ICON_PAUSE
        if (com.player.ui.generated.PlayerThemeGenerated.ICON_REPLAY.isNotEmpty()) aotIcons["replay"] = com.player.ui.generated.PlayerThemeGenerated.ICON_REPLAY
        if (com.player.ui.generated.PlayerThemeGenerated.ICON_REWIND.isNotEmpty()) aotIcons["rewind"] = com.player.ui.generated.PlayerThemeGenerated.ICON_REWIND
        if (com.player.ui.generated.PlayerThemeGenerated.ICON_FORWARD.isNotEmpty()) aotIcons["forward"] = com.player.ui.generated.PlayerThemeGenerated.ICON_FORWARD
        if (com.player.ui.generated.PlayerThemeGenerated.ICON_FULLSCREEN_ENTER.isNotEmpty()) aotIcons["fullscreenEnter"] = com.player.ui.generated.PlayerThemeGenerated.ICON_FULLSCREEN_ENTER
        if (com.player.ui.generated.PlayerThemeGenerated.ICON_FULLSCREEN_EXIT.isNotEmpty()) aotIcons["fullscreenExit"] = com.player.ui.generated.PlayerThemeGenerated.ICON_FULLSCREEN_EXIT
        if (com.player.ui.generated.PlayerThemeGenerated.ICON_SLIDER_THUMB.isNotEmpty()) aotIcons["sliderThumb"] = com.player.ui.generated.PlayerThemeGenerated.ICON_SLIDER_THUMB

        if (aotIcons.isNotEmpty()) {
            centerSection.customIcons = aotIcons
            bottomSection.customIcons = aotIcons
        }
    }

    fun setEnableCustomLayout(enabled: Boolean) {
        if (isCustomLayoutEnabled == enabled && (enabled == (customLayoutResult != null))) return
        isCustomLayoutEnabled = enabled

        if (enabled) {
            topSection.visibility = View.GONE
            centerSection.visibility = View.GONE
            bottomSection.visibility = View.GONE

            if (customLayoutResult == null) {
                val result = com.player.ui.generated.GeneratedPlayerLayout.build(context)
                customLayoutResult = result
                val layoutParams = LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT)
                val insertIndex = indexOfChild(bufferingSpinner).coerceAtLeast(0)
                addView(result.rootView, insertIndex, layoutParams)
                setupCustomLayoutBindings(result)
            }
            customLayoutResult?.rootView?.visibility = if (controlsVisible) View.VISIBLE else View.GONE
            updateCustomLayoutPlayState(isPlaying, isEnded)
        } else {
            customLayoutResult?.rootView?.visibility = View.GONE
            topSection.visibility = if (controlsVisible) View.VISIBLE else View.GONE
            centerSection.visibility = if (controlsVisible) View.VISIBLE else View.GONE
            bottomSection.visibility = if (controlsVisible) View.VISIBLE else View.GONE
        }
        if (width > 0 && height > 0) {
            layoutSections(width, height)
        }
    }

    private fun setupCustomLayoutBindings(result: com.player.ui.layout.NativeLayoutResult) {
        result.buttons.forEach { btn ->
            btn.onTap = { _ ->
                val action = btn.actionIdentifier
                if (action != null) {
                    handleCustomAction(action)
                }
            }
        }

        result.scrubbers.forEach { scrubber ->
            scrubber.onScrubStart = { _ ->
                cancelAutoHideTimer()
                coordinator?.startScrubbing() ?: player?.pause()
            }
            scrubber.onScrubUpdate = { _, timeSeconds ->
                coordinator?.scrubTo(timeSeconds)
            }
            scrubber.onScrubEnd = { _, timeSeconds ->
                coordinator?.let {
                    it.endScrubbing(timeSeconds)
                } ?: run {
                    player?.seekTo((timeSeconds * 1000.0).toLong())
                }
                if (isPlaying) {
                    resetAutoHideTimer()
                }
            }
        }
    }

    private fun handleCustomAction(action: String) {
        resetAutoHideTimer()
        when (action) {
            "player:togglePlay" -> onPlayPauseClicked()
            "player:rewind15" -> onRewindClicked(centerSection.skipInterval)
            "player:forward15" -> onForwardClicked(centerSection.skipInterval)
            "player:fullscreen" -> onFullscreenClicked()
            "player:back" -> onBackClicked()
            "player:captions" -> onCaptionsClicked()
            "player:settings" -> onSettingsClicked()
        }
    }

    private fun updateCustomLayoutPlayState(playing: Boolean, isEnded: Boolean) {
        customLayoutResult?.buttons?.forEach { btn ->
            if (btn.actionIdentifier == "player:togglePlay") {
                if (isEnded) {
                    btn.setIconSource("gobackward", android.R.drawable.ic_menu_rotate)
                    btn.contentDescription = "Replay"
                } else if (playing) {
                    btn.setIconSource("pause.fill", android.R.drawable.ic_media_pause)
                    btn.contentDescription = "Pause"
                } else {
                    btn.setIconSource("play.fill", android.R.drawable.ic_media_play)
                    btn.contentDescription = "Play"
                }
            }
        }
    }

    fun attachPlayer(exoPlayer: ExoPlayer, playerCoordinator: com.player.core.PlayerStateCoordinator? = null) {
        this.player = exoPlayer
        this.coordinator = playerCoordinator
        this.isPlaying = exoPlayer.isPlaying
        centerSection.setPlaying(exoPlayer.isPlaying)
    }

    fun setPlaying(playing: Boolean, isEnded: Boolean = false) {
        val wasPlaying = this.isPlaying
        val wasEnded = this.isEnded
        this.isPlaying = playing
        this.isEnded = isEnded
        centerSection.setPlaying(playing, isEnded)
        if (isCustomLayoutEnabled) {
            updateCustomLayoutPlayState(playing, isEnded)
        }
        if (playing) {
            startTimeUpdates()
            resetAutoHideTimer()
        } else {
            stopTimeUpdates()
            showControls(animated = true)
        }

        if (isEnded) {
            if (!wasEnded) {
                announceForAccessibility("Ended")
            }
        } else if (playing != wasPlaying) {
            announceForAccessibility(if (isPlaying) "Playing" else "Paused")
        }
    }

    fun setBuffering(buffering: Boolean) {
        val wasBuffering = bufferingSpinner.visibility == View.VISIBLE
        bufferingSpinner.visibility = if (buffering) View.VISIBLE else View.GONE
        if (buffering && !wasBuffering) {
            announceForAccessibility("Buffering")
        }
    }

    // --- CenterSectionListener Callbacks ---

    override fun onPlayPauseClicked() {
        resetAutoHideTimer()
        coordinator?.let {
            it.requestTogglePlayPause()
        } ?: togglePlayPause()
    }

    override fun onRewindClicked(seconds: Int) {
        resetAutoHideTimer()
        coordinator?.let {
            it.requestStepSeek(-seconds.toDouble())
        } ?: run {
            player?.let {
                val target = (it.currentPosition - (seconds * 1000L)).coerceAtLeast(0L)
                it.seekTo(target)
            }
        }
    }

    override fun onForwardClicked(seconds: Int) {
        resetAutoHideTimer()
        coordinator?.let {
            it.requestStepSeek(seconds.toDouble())
        } ?: run {
            player?.let {
                val target = (it.currentPosition + (seconds * 1000L)).coerceAtMost(it.duration.coerceAtLeast(0L))
                it.seekTo(target)
            }
        }
    }

    fun togglePlayPause() {
        val p = player ?: return
        if (p.isPlaying) {
            p.pause()
        } else {
            if (p.playbackState == Player.STATE_ENDED || (p.duration > 0 && p.currentPosition >= p.duration)) {
                p.seekTo(0L)
            }
            p.play()
        }
    }

    // --- BottomSectionListener Callbacks (3-Phase C++ Scrub Engine) ---

    override fun onScrubStarted() {
        cancelAutoHideTimer()
        coordinator?.startScrubbing()
    }

    override fun onScrubbing(timeSeconds: Double) {
        coordinator?.scrubTo(timeSeconds)
    }

    override fun onScrubEnded(timeSeconds: Double) {
        coordinator?.let {
            it.endScrubbing(timeSeconds)
        } ?: run {
            player?.seekTo((timeSeconds * 1000.0).toLong())
        }
        if (isPlaying) {
            resetAutoHideTimer()
        }
    }

    override fun onFullscreenClicked() {
        resetAutoHideTimer()
        val target = !isFullscreen
        onFullscreenToggleRequested?.invoke(target)
    }

    fun setFullscreen(fullscreen: Boolean) {
        this.isFullscreen = fullscreen
        bottomSection.setFullscreen(fullscreen)
        player?.let { p ->
            val current = p.currentPosition.toDouble() / 1000.0
            val duration = p.duration.coerceAtLeast(0L).toDouble() / 1000.0
            val buffered = p.bufferedPosition.coerceAtLeast(0L).toDouble() / 1000.0
            bottomSection.updateTime(current, duration)
            if (duration > 0.0) {
                val pct = Math.min(100.0, (buffered / duration) * 100.0)
                bottomSection.updateBuffer(buffered, pct)
            }
        }
    }

    fun setShowFullscreenButton(show: Boolean) {
        bottomSection.setShowFullscreenButton(show)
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
        if (!jsonString.isNullOrEmpty()) {
            try {
                val json = org.json.JSONObject(jsonString)
                val map = mutableMapOf<String, String>()
                val keys = json.keys()
                while (keys.hasNext()) {
                    val k = keys.next()
                    map[k] = json.getString(k)
                }
                centerSection.customIcons = map
                bottomSection.customIcons = map
                map["back"]?.let { topSection.backButton.setIconSource(it, android.R.drawable.ic_menu_revert) }
            } catch (e: Exception) {}
        }
    }

    fun setAccentColor(colorHex: String?) {
        if (!colorHex.isNullOrEmpty()) {
            try {
                val c = Color.parseColor(colorHex)
                bottomSection.setAccentColor(c)
                settingsMenu.accentColor = c
            } catch (e: Exception) {}
        }
    }

    fun setTrackColor(colorHex: String?) {
        if (!colorHex.isNullOrEmpty()) {
            try {
                val c = Color.parseColor(colorHex)
                bottomSection.setTrackColor(c)
            } catch (e: Exception) {}
        }
    }

    fun setBufferColor(colorHex: String?) {
        if (!colorHex.isNullOrEmpty()) {
            try {
                val c = Color.parseColor(colorHex)
                bottomSection.setBufferColor(c)
            } catch (e: Exception) {}
        }
    }

    fun setSkipInterval(seconds: Int) {
        if (seconds > 0) {
            centerSection.skipInterval = seconds
        }
    }

    fun setShowRewindButton(show: Boolean) {
        centerSection.setShowRewindButton(show)
    }

    fun setShowForwardButton(show: Boolean) {
        centerSection.setShowForwardButton(show)
    }

    fun setShowPlayPauseButton(show: Boolean) {
        centerSection.setShowPlayPauseButton(show)
    }

    fun setControlsVisible(visible: Boolean) {
        visibility = if (visible) View.VISIBLE else View.GONE
    }

    // --- TopSectionListener Callbacks ---

    override fun onBackClicked() {
        resetAutoHideTimer()
        if (isFullscreen) {
            onFullscreenToggleRequested?.invoke(false)
        }
    }

    override fun onCaptionsClicked() {
        cancelAutoHideTimer()
        onCaptionsToggleRequested?.invoke()
    }

    override fun onSettingsClicked() {
        cancelAutoHideTimer()

        // 1. Playback Speed Submenu Items
        val speeds = listOf(0.5f, 0.75f, 1.0f, 1.25f, 1.5f, 2.0f)
        val speedItems = speeds.map { s ->
            val title = if (Math.abs(s - 1.0f) < 0.01f) "1.0x (Normal)" else "${s}x"
            val isSel = Math.abs(currentPlaybackRate - s) < 0.01f
            MenuItem(
                id = "speed_$s",
                title = title,
                isSelected = isSel,
                onSelect = {
                    currentPlaybackRate = s
                    coordinator?.requestPlaybackRate(s)
                    onPlaybackRateSelected?.invoke(s)
                }
            )
        }

        // 2. Video Options / Aspect Ratio Submenu Items
        val aspectOptions = listOf(
            Pair("contain", "Fit to Screen (Letterbox)"),
            Pair("cover", "Zoom / Fill (Crop)"),
            Pair("stretch", "Stretch to Fill")
        )
        val videoItems = aspectOptions.map { (mode, title) ->
            MenuItem(
                id = mode,
                title = title,
                isSelected = currentResizeMode == mode,
                onSelect = {
                    currentResizeMode = mode
                    onResizeModeSelected?.invoke(mode)
                }
            )
        }

        // 3. Root Menu Items
        val speedSubtitle = if (Math.abs(currentPlaybackRate - 1.0f) < 0.01f) "Normal" else "${currentPlaybackRate}x"
        val videoSubtitle = when (currentResizeMode) {
            "cover" -> "Fill"
            "stretch" -> "Stretch"
            else -> "Fit"
        }

        val rootItems = listOf(
            MenuItem(
                id = "playback_speed",
                title = "Playback Speed",
                subtitle = speedSubtitle,
                iconRes = R.drawable.ic_speed,
                subItems = speedItems
            ),
            MenuItem(
                id = "video_options",
                title = "Video Options",
                subtitle = videoSubtitle,
                iconRes = R.drawable.ic_aspect_ratio,
                subItems = videoItems
            )
        )

        settingsMenu.show(this, rootItems, "Settings")
    }

    fun setShowSettingsButton(show: Boolean) {
        topSection.setShowSettingsButton(show)
    }

    fun setTitle(title: String) {
        topSection.setTitle(title)
    }

    fun setCaptionsVisible(visible: Boolean) {
        topSection.setCaptionsVisible(visible)
    }

    fun setCaptionsActive(active: Boolean) {
        topSection.setCaptionsActive(active)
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
        if (controlsVisible) {
            hideControls(animated = true)
        } else {
            showControls(animated = true)
        }
    }

    fun showControls(animated: Boolean) {
        cancelAutoHideTimer()
        controlsVisible = true

        if (isCustomLayoutEnabled) {
            customLayoutResult?.rootView?.let { root ->
                root.visibility = View.VISIBLE
                if (animated) {
                    root.animate().alpha(1.0f).setDuration(250).start()
                } else {
                    root.alpha = 1.0f
                }
            }
        } else {
            topSection.visibility = View.VISIBLE
            centerSection.visibility = View.VISIBLE
            bottomSection.visibility = View.VISIBLE

            if (animated) {
                topSection.animate().alpha(1.0f).setDuration(250).start()
                centerSection.animate().alpha(1.0f).setDuration(250).start()
                bottomSection.animate().alpha(1.0f).setDuration(250).start()
            } else {
                topSection.alpha = 1.0f
                centerSection.alpha = 1.0f
                bottomSection.alpha = 1.0f
            }
        }

        // Only auto-hide if currently playing
        if (isPlaying) {
            scheduleAutoHideTimer()
        }
    }

    fun hideControls(animated: Boolean) {
        cancelAutoHideTimer()
        controlsVisible = false

        if (isCustomLayoutEnabled) {
            customLayoutResult?.rootView?.let { root ->
                if (animated) {
                    root.animate().alpha(0.0f).setDuration(250).withEndAction {
                        if (!controlsVisible) root.visibility = View.GONE
                    }.start()
                } else {
                    root.alpha = 0.0f
                    root.visibility = View.GONE
                }
            }
        } else {
            if (animated) {
                topSection.animate().alpha(0.0f).setDuration(250).withEndAction {
                    if (!controlsVisible) topSection.visibility = View.GONE
                }.start()
                centerSection.animate().alpha(0.0f).setDuration(250).withEndAction {
                    if (!controlsVisible) centerSection.visibility = View.GONE
                }.start()
                bottomSection.animate().alpha(0.0f).setDuration(250).withEndAction {
                    if (!controlsVisible) bottomSection.visibility = View.GONE
                }.start()
            } else {
                topSection.alpha = 0.0f
                centerSection.alpha = 0.0f
                bottomSection.alpha = 0.0f
                topSection.visibility = View.GONE
                centerSection.visibility = View.GONE
                bottomSection.visibility = View.GONE
            }
        }
    }

    fun resetAutoHideTimer() {
        cancelAutoHideTimer()
        if (isPlaying) {
            scheduleAutoHideTimer()
        }
    }

    private fun scheduleAutoHideTimer() {
        cancelAutoHideTimer()
        if (autoHideTimeoutMs > 0L) {
            mainHandler.postDelayed(autoHideRunnable, autoHideTimeoutMs)
        }
    }

    private fun cancelAutoHideTimer() {
        mainHandler.removeCallbacks(autoHideRunnable)
    }

    private var safeAreaTopInset: Int = 0
    private var safeAreaBottomInset: Int = 0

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

        if (isCustomLayoutEnabled) {
            customLayoutResult?.rootView?.let { root ->
                val safeHeight = (height - safeAreaTopInset - safeAreaBottomInset).coerceAtLeast(0)
                root.measure(
                    MeasureSpec.makeMeasureSpec(width, MeasureSpec.EXACTLY),
                    MeasureSpec.makeMeasureSpec(safeHeight, MeasureSpec.EXACTLY)
                )
                root.layout(0, safeAreaTopInset, width, safeAreaTopInset + safeHeight)
            }
        } else {
            // 1. Top Section
            val topH = topSection.measuredHeight
            topSection.layout(0, safeAreaTopInset, width, safeAreaTopInset + topH)

            // 2. Bottom Section
            val bottomH = bottomSection.measuredHeight
            bottomSection.layout(0, height - safeAreaBottomInset - bottomH, width, height - safeAreaBottomInset)

            // 3. Center Section
            val availHeight = (height - safeAreaTopInset - safeAreaBottomInset).coerceAtLeast(0)
            val centerY = safeAreaTopInset + availHeight / 2
            val centerH = centerSection.measuredHeight
            val centerTop = centerY - centerH / 2
            centerSection.layout(0, centerTop, width, centerTop + centerH)
        }

        // Buffering Spinner centered within safe viewing area
        val availHeight = (height - safeAreaTopInset - safeAreaBottomInset).coerceAtLeast(0)
        val centerY = safeAreaTopInset + availHeight / 2
        val spinnerW = bufferingSpinner.measuredWidth
        val spinnerH = bufferingSpinner.measuredHeight
        val spinnerLeft = (width - spinnerW) / 2
        val spinnerTop = centerY - spinnerH / 2
        bufferingSpinner.layout(spinnerLeft, spinnerTop, spinnerLeft + spinnerW, spinnerTop + spinnerH)
    }

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        super.onLayout(changed, left, top, right, bottom)
        val width = right - left
        val height = bottom - top
        layoutSections(width, height)
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        player?.let { p ->
            val current = p.currentPosition.toDouble() / 1000.0
            val duration = p.duration.coerceAtLeast(0L).toDouble() / 1000.0
            val buffered = p.bufferedPosition.coerceAtLeast(0L).toDouble() / 1000.0
            coordinator?.notifyEngineTime(current)
            bottomSection.updateTime(current, duration)
            if (duration > 0.0) {
                val pct = Math.min(100.0, (buffered / duration) * 100.0)
                bottomSection.updateBuffer(buffered, pct)
            }
        }
        if (player?.isPlaying == true || isPlaying) {
            this.isPlaying = true
            centerSection.setPlaying(true, isEnded = false)
            startTimeUpdates()
            resetAutoHideTimer()
        }
    }

    override fun onDetachedFromWindow() {
        super.onDetachedFromWindow()
        cancelAutoHideTimer()
        stopTimeUpdates()
    }
}
