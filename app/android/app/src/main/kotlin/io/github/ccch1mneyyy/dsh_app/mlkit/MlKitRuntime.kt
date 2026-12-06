package io.github.ccch1mneyyy.dsh_app.mlkit

import android.content.Context

/** Blocks the native OCR and QR SDK, whose telemetry bypasses Dart networking. */
internal object MlKitRuntime {
    fun initialize(@Suppress("UNUSED_PARAMETER") context: Context) {
        throw UnsupportedOperationException("The Google ML Kit SDK is disabled in this build")
    }
}
