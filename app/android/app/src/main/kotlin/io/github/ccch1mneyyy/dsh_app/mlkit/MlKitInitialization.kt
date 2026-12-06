package io.github.ccch1mneyyy.dsh_app.mlkit

/** Tracks the outcome of the first explicit SDK initialization. */
internal class MlKitInitialization {
    private var attempted = false
    private var succeeded = false

    @Synchronized
    fun ensureInitialized(initialize: () -> Unit) {
        if (succeeded) return
        // A failed SDK initialization can leave partial global state. Do not retry it.
        check(!attempted) { "ML Kit initialization unavailable" }
        attempted = true
        initialize()
        succeeded = true
    }
}
