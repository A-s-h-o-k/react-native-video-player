package com.player.network

import org.json.JSONObject

/**
 * Supported DRM schemes.
 */
enum class DrmType {
    WIDEVINE,
    FAIRPLAY
}

/**
 * Configuration options for hardware DRM (Widevine on Android, FairPlay on iOS).
 */
data class DrmConfig(
    val type: DrmType = DrmType.WIDEVINE,
    val licenseServerUrl: String,
    val certificateUrl: String? = null,
    val headers: Map<String, String> = emptyMap(),
    val multiSession: Boolean = true
) {
    companion object {
        /**
         * Parses serialized Fabric DRM JSON (`licenseServerUrl` primary, `licenseUrl` fallback).
         */
        fun fromJson(drmJson: String?): DrmConfig? {
            if (drmJson.isNullOrBlank()) return null

            return try {
                val json = JSONObject(drmJson)
                val typeStr = json.optString("type", "widevine")
                val drmType = when (typeStr.lowercase()) {
                    "fairplay" -> DrmType.FAIRPLAY
                    else -> DrmType.WIDEVINE
                }
                val licenseUrl = json.optString("licenseServerUrl", "")
                    .ifBlank { json.optString("licenseUrl", "") }
                val certUrl = if (json.has("certificateUrl") && !json.isNull("certificateUrl")) {
                    json.optString("certificateUrl", "").takeIf { it.isNotBlank() }
                } else {
                    null
                }
                val drmHeaders = parseHeaders(json.optJSONObject("headers"))
                val multiSession = json.optBoolean("multiSession", false)
                DrmConfig(
                    type = drmType,
                    licenseServerUrl = licenseUrl,
                    certificateUrl = certUrl,
                    headers = drmHeaders,
                    multiSession = multiSession
                )
            } catch (_: Exception) {
                null
            }
        }

        private fun parseHeaders(headersJson: JSONObject?): Map<String, String> {
            if (headersJson == null) return emptyMap()
            val headerMap = mutableMapOf<String, String>()
            val keys = headersJson.keys()
            while (keys.hasNext()) {
                val key = keys.next()
                headerMap[key] = headersJson.optString(key, "")
            }
            return headerMap
        }
    }
}
