package io.github.ccch1mneyyy.dsh_app.mlkit

import android.content.Context
import com.google.mlkit.common.MlKit

/** Initialize ML Kit when an enabled OCR job is admitted. */
internal object MlKitRuntime {
    private val initialization = MlKitInitialization()

    fun initialize(context: Context) {
        initialization.ensureInitialized { MlKit.initialize(context.applicationContext) }
    }
}
