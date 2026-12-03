package com.example.aplikasi_supir

import android.Manifest
import android.content.pm.PackageManager
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.aplikasi_supir/gps"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "sendLocationNative") {
                val latitude = call.argument<Double>("latitude") ?: 0.0
                val longitude = call.argument<Double>("longitude") ?: 0.0
                val shiftId = call.argument<Int>("shift_id") ?: 1

                // Panggil Retrofit client buatan teman Anda
                CoroutineScope(Dispatchers.IO).launch {
                    try {
                        val request = LocationRequest(
                            shift_id = shiftId,
                            latitude = latitude,
                            longitude = longitude
                        )
                        val response = RetrofitClient.api.sendLocation(request)
                        if (response.isSuccessful) {
                            result.success("GPS berhasil dikirim via Native Kotlin")
                        } else {
                            result.error("API_ERROR", "Gagal: ${response.code()}", null)
                        }
                    } catch (e: Exception) {
                        result.error("EXCEPTION", e.message, null)
                    }
                }
            } else {
                result.notImplemented()
            }
        }
    }
}