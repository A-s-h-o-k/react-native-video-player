package com.player.network

import android.app.Application
import android.net.Uri
import androidx.media3.common.C
import androidx.media3.extractor.DefaultExtractorsFactory
import androidx.media3.extractor.flv.FlvExtractor
import androidx.media3.extractor.mkv.MatroskaExtractor
import androidx.media3.extractor.mp3.Mp3Extractor
import androidx.media3.extractor.mp4.FragmentedMp4Extractor
import androidx.media3.extractor.mp4.Mp4Extractor
import androidx.media3.extractor.ogg.OggExtractor
import androidx.media3.extractor.ts.AdtsExtractor
import androidx.media3.extractor.ts.TsExtractor
import com.player.BuildConfig
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(application = Application::class, sdk = [34])
class DrmConfigAndAuthTest {

    @Test
    fun `fromJson parses canonical licenseServerUrl and all DRM fields`() {
        val json = """
            {
              "type": "widevine",
              "licenseServerUrl": "https://drm.example.com/license",
              "certificateUrl": "https://drm.example.com/cert.cer",
              "headers": {
                "Authorization": "Bearer abc123",
                "X-Tenant": "tenant-1"
              },
              "multiSession": true
            }
        """.trimIndent()

        val config = DrmConfig.fromJson(json)
        assertNotNull("Expected non-null DrmConfig", config)
        assertEquals(DrmType.WIDEVINE, config?.type)
        assertEquals("https://drm.example.com/license", config?.licenseServerUrl)
        assertEquals("https://drm.example.com/cert.cer", config?.certificateUrl)
        assertEquals("Bearer abc123", config?.headers?.get("Authorization"))
        assertEquals("tenant-1", config?.headers?.get("X-Tenant"))
        assertEquals(true, config?.multiSession)
    }

    @Test
    fun `fromJson supports legacy licenseUrl fallback and fairplay scheme`() {
        val json = """
            {
              "type": "fairplay",
              "licenseUrl": "https://legacy.example.com/ckc"
            }
        """.trimIndent()

        val config = DrmConfig.fromJson(json)
        assertNotNull(config)
        assertEquals(DrmType.FAIRPLAY, config?.type)
        assertEquals("https://legacy.example.com/ckc", config?.licenseServerUrl)
        assertNull(config?.certificateUrl)
        assertEquals(false, config?.multiSession)
    }

    @Test
    fun `fromJson returns null on null blank or malformed JSON`() {
        assertNull(DrmConfig.fromJson(null))
        assertNull(DrmConfig.fromJson("   "))
        assertNull(DrmConfig.fromJson("{not-valid-json"))
    }

    @Test
    fun `non-HTTPS licenseServerUrl fails validation gracefully without crashing`() {
        val authManager = NetworkAuthManager()
        var reportedCode: Int? = null
        var reportedMessage: String? = null
        authManager.onDrmError = { code, message ->
            reportedCode = code
            reportedMessage = message
        }

        val insecureConfig = DrmConfig(
            type = DrmType.WIDEVINE,
            licenseServerUrl = "http://insecure.example.com/license"
        )
        authManager.configure(null, insecureConfig)

        val validationError = authManager.validateDrmConfig()
        assertNotNull("Non-HTTPS DRM URL must return a validation error", validationError)
        assertTrue(validationError!!.contains("HTTPS"))

        val sessionManager = authManager.buildDrmSessionManager()
        assertNull("Non-HTTPS DRM URL must return null DrmSessionManager", sessionManager)
        assertEquals(2002, reportedCode)
        assertNotNull(reportedMessage)

        val mediaItem = authManager.buildMediaItem("https://cdn.example.com/video.mpd")
        assertNull(
            "MediaItem must omit DRM configuration when license URL is non-HTTPS",
            mediaItem.localConfiguration?.drmConfiguration
        )
    }

    @Test
    fun `valid HTTPS Widevine config attaches DRM configuration and clears when reset`() {
        val authManager = NetworkAuthManager()
        val drmConfig = DrmConfig(
            type = DrmType.WIDEVINE,
            licenseServerUrl = "https://wv.example.com/license",
            headers = mapOf("X-Auth" to "token-42"),
            multiSession = true
        )
        authManager.configure(mapOf("Authorization" to "Bearer stream"), drmConfig)

        assertNull(authManager.validateDrmConfig())
        val drmMediaItem = authManager.buildMediaItem("https://cdn.example.com/video.mpd")
        val itemDrmConfig = drmMediaItem.localConfiguration?.drmConfiguration
        assertNotNull("Expected Widevine DrmConfiguration on MediaItem", itemDrmConfig)
        assertEquals(C.WIDEVINE_UUID, itemDrmConfig?.scheme)
        assertEquals(Uri.parse("https://wv.example.com/license"), itemDrmConfig?.licenseUri)
        assertEquals(true, itemDrmConfig?.multiSession)
        assertEquals("token-42", itemDrmConfig?.licenseRequestHeaders?.get("X-Auth"))

        // Switching to clear stream must drop stale DRM state
        authManager.configure(null, null)
        val clearMediaItem = authManager.buildMediaItem("https://cdn.example.com/clear.mp4")
        assertNull(
            "Expected no DrmConfiguration after resetting to clear playback",
            clearMediaItem.localConfiguration?.drmConfiguration
        )
    }

    @Test
    fun `buildExtractorsFactory scopes extractors by default and honors full flag`() {
        assertTrue("playerIncludeHls should default to true", BuildConfig.PLAYER_INCLUDE_HLS)
        assertTrue("playerIncludeDash should default to true", BuildConfig.PLAYER_INCLUDE_DASH)
        assertEquals(false, BuildConfig.PLAYER_FULL_EXTRACTORS)

        val authManager = NetworkAuthManager()
        val scoped = authManager.buildExtractorsFactory(useFullExtractors = false).createExtractors()
        val scopedTypes = scoped.map { it::class.java }

        assertEquals(
            listOf(
                Mp4Extractor::class.java,
                FragmentedMp4Extractor::class.java,
                MatroskaExtractor::class.java,
                TsExtractor::class.java,
                AdtsExtractor::class.java,
                Mp3Extractor::class.java
            ),
            scopedTypes
        )
        assertEquals(false, scopedTypes.contains(FlvExtractor::class.java))
        assertEquals(false, scopedTypes.contains(OggExtractor::class.java))

        val fullFactory = authManager.buildExtractorsFactory(useFullExtractors = true)
        assertTrue(fullFactory is DefaultExtractorsFactory)
    }
}
