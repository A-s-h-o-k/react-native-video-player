package com.player.network

import android.content.Context
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.util.UnstableApi
import androidx.media3.datasource.DataSource
import androidx.media3.datasource.DefaultDataSource
import androidx.media3.datasource.DefaultHttpDataSource
import androidx.media3.exoplayer.drm.DefaultDrmSessionManager
import androidx.media3.exoplayer.drm.DrmSessionManager
import androidx.media3.exoplayer.drm.FrameworkMediaDrm
import androidx.media3.exoplayer.drm.HttpMediaDrmCallback
import androidx.media3.exoplayer.source.DefaultMediaSourceFactory
import androidx.media3.exoplayer.source.MediaSource
import androidx.media3.extractor.DefaultExtractorsFactory
import androidx.media3.extractor.ExtractorsFactory
import androidx.media3.extractor.mkv.MatroskaExtractor
import androidx.media3.extractor.mp3.Mp3Extractor
import androidx.media3.extractor.mp4.FragmentedMp4Extractor
import androidx.media3.extractor.mp4.Mp4Extractor
import androidx.media3.extractor.text.DefaultSubtitleParserFactory
import androidx.media3.extractor.ts.AdtsExtractor
import androidx.media3.extractor.ts.TsExtractor
import com.player.BuildConfig

/**
 * Dedicated networking and authorization manager for Android / Android TV.
 *
 * Configures HTTP headers, bearer tokens, Widevine hardware DRM, and media sources.
 */
@OptIn(UnstableApi::class)
class NetworkAuthManager {

    var headers: Map<String, String> = emptyMap()
    var drmConfig: DrmConfig? = null
    var onDrmError: ((code: Int, message: String) -> Unit)? = null

    fun configure(headers: Map<String, String>?, drmConfig: DrmConfig?) {
        this.headers = headers ?: emptyMap()
        this.drmConfig = drmConfig
    }

    fun updateAuthToken(newToken: String) {
        val updated = headers.toMutableMap()
        updated["Authorization"] = "Bearer $newToken"
        this.headers = updated
    }

    /**
     * Builds HTTP and local DataSource factory with injected authorization headers.
     */
    fun buildDataSourceFactory(context: Context): DataSource.Factory {
        val httpFactory = DefaultHttpDataSource.Factory()
            .setUserAgent("EnterpriseVideoPlayer/1.0 (Android)")
            .setAllowCrossProtocolRedirects(true)
            .setConnectTimeoutMs(15000)
            .setReadTimeoutMs(15000)

        if (headers.isNotEmpty()) {
            httpFactory.setDefaultRequestProperties(headers)
        }

        return DefaultDataSource.Factory(context, httpFactory)
    }

    /**
     * Validates DRM configuration without throwing, returning an error message if invalid.
     */
    fun validateDrmConfig(): String? {
        val config = drmConfig ?: return null
        if (config.type == DrmType.WIDEVINE &&
            config.licenseServerUrl.isNotBlank() &&
            !config.licenseServerUrl.startsWith("https://", ignoreCase = true)
        ) {
            return "DRM license server URL must use HTTPS: ${config.licenseServerUrl}"
        }
        return null
    }

    /**
     * Configures Widevine modular DRM session manager with custom license authorization headers.
     */
    fun buildDrmSessionManager(): DrmSessionManager? {
        val config = drmConfig ?: return null
        if (config.type != DrmType.WIDEVINE || config.licenseServerUrl.isBlank()) {
            return null
        }

        val validationError = validateDrmConfig()
        if (validationError != null) {
            onDrmError?.invoke(2002, validationError)
            return null
        }

        val httpDrmFactory = DefaultHttpDataSource.Factory()
        if (config.headers.isNotEmpty()) {
            httpDrmFactory.setDefaultRequestProperties(config.headers)
        }

        val drmCallback = HttpMediaDrmCallback(config.licenseServerUrl, httpDrmFactory)

        return DefaultDrmSessionManager.Builder()
            .setUuidAndExoMediaDrmProvider(C.WIDEVINE_UUID, FrameworkMediaDrm.DEFAULT_PROVIDER)
            .setMultiSession(config.multiSession)
            .build(drmCallback)
    }

    /**
     * Builds configured MediaItem with DRM parameters attached.
     */
    fun buildMediaItem(videoUrl: String): MediaItem {
        val builder = MediaItem.Builder().setUri(videoUrl)
        val config = drmConfig

        if (validateDrmConfig() == null &&
            config != null &&
            config.type == DrmType.WIDEVINE &&
            config.licenseServerUrl.isNotBlank()
        ) {
            val drmBuilder = MediaItem.DrmConfiguration.Builder(C.WIDEVINE_UUID)
                .setLicenseUri(config.licenseServerUrl)
                .setMultiSession(config.multiSession)

            if (config.headers.isNotEmpty()) {
                drmBuilder.setLicenseRequestHeaders(config.headers)
            }
            builder.setDrmConfiguration(drmBuilder.build())
        }

        val liveConfig = MediaItem.LiveConfiguration.Builder()
            .setTargetOffsetMs(2000)
            .setMinOffsetMs(1000)
            .setMaxOffsetMs(4000)
            .setMinPlaybackSpeed(0.97f)
            .setMaxPlaybackSpeed(1.05f)
            .build()
        builder.setLiveConfiguration(liveConfig)

        return builder.build()
    }

    /**
     * Builds an ExtractorsFactory scoped to standard streaming/VOD formats (MP4, fMP4, MKV/WebM, TS, AAC, MP3)
     * unless `playerFullExtractors=true` enables Media3's full extractor registry.
     */
    fun buildExtractorsFactory(useFullExtractors: Boolean): ExtractorsFactory {
        if (useFullExtractors) {
            return DefaultExtractorsFactory()
        }
        val subtitleParserFactory = DefaultSubtitleParserFactory()
        return ExtractorsFactory {
            arrayOf(
                Mp4Extractor(subtitleParserFactory),
                FragmentedMp4Extractor(subtitleParserFactory),
                MatroskaExtractor(subtitleParserFactory),
                TsExtractor(subtitleParserFactory),
                AdtsExtractor(),
                Mp3Extractor()
            )
        }
    }

    fun buildExtractorsFactory(): ExtractorsFactory =
        buildExtractorsFactory(BuildConfig.PLAYER_FULL_EXTRACTORS)

    fun buildMediaSourceFactory(context: Context): MediaSource.Factory {
        return DefaultMediaSourceFactory(
            buildDataSourceFactory(context),
            buildExtractorsFactory()
        )
    }

    /**
     * Builds complete MediaSource with custom data source factory, scoped extractors, and DRM session manager.
     */
    fun buildMediaSource(context: Context, videoUrl: String): MediaSource {
        val dataSourceFactory = buildDataSourceFactory(context)
        val drmManager = buildDrmSessionManager()
        val mediaItem = buildMediaItem(videoUrl)

        val factory = DefaultMediaSourceFactory(dataSourceFactory, buildExtractorsFactory())
        if (drmManager != null) {
            factory.setDrmSessionManagerProvider { drmManager }
        }

        return factory.createMediaSource(mediaItem)
    }
}
