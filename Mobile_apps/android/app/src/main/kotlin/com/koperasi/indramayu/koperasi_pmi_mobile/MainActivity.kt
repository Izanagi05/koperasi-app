package com.koperasi.indramayu.koperasi_pmi_mobile

import android.accounts.AccountManager
import android.app.Activity
import android.content.ContentValues
import android.content.Intent
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterFragmentActivity() {
    private val CHANNEL = "com.koperasi.indramayu/device_accounts"
    private val REQUEST_CODE_PICK_ACCOUNT = 9001
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickGoogleAccount", "pickDeviceAccount" -> {
                        if (pendingResult != null) {
                            result.error("BUSY", "Pemilih akun sedang aktif.", null)
                            return@setMethodCallHandler
                        }
                        try {
                            pendingResult = result
                            val provider = call.argument<String>("provider")?.lowercase() ?: "google"

                            val accountTypes: Array<String>? = when (provider) {
                                "google" -> arrayOf("com.google")
                                else -> null
                            }

                            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                AccountManager.newChooseAccountIntent(
                                    null,
                                    null,
                                    accountTypes,
                                    null,
                                    null,
                                    null,
                                    null
                                )
                            } else {
                                @Suppress("DEPRECATION")
                                AccountManager.newChooseAccountIntent(
                                    null,
                                    null,
                                    accountTypes,
                                    false,
                                    null,
                                    null,
                                    null,
                                    null
                                )
                            }
                            @Suppress("DEPRECATION")
                            startActivityForResult(intent, REQUEST_CODE_PICK_ACCOUNT)
                        } catch (e: Exception) {
                            pendingResult = null
                            result.error("UNAVAILABLE", e.message, null)
                        }
                    }
                    "getSavedDeviceAccounts" -> {
                        try {
                            val am = AccountManager.get(this)
                            val accounts = am.accounts.map { acc ->
                                mapOf(
                                    "email" to acc.name,
                                    "type" to acc.type
                                )
                            }
                            result.success(accounts)
                        } catch (e: Exception) {
                            result.success(emptyList<Map<String, String>>())
                        }
                    }
                    "saveFileToDownloads" -> {
                        try {
                            val bytes = call.argument<ByteArray>("bytes")
                            val fileName = call.argument<String>("fileName") ?: "Dokumen_Koperasi_${System.currentTimeMillis()}.png"
                            val mimeType = call.argument<String>("mimeType") ?: "image/png"

                            if (bytes == null || bytes.isEmpty()) {
                                result.error("EMPTY_BYTES", "Data file kosong.", null)
                                return@setMethodCallHandler
                            }

                            val savedPath = saveBytesToDevice(bytes, fileName, mimeType)
                            if (savedPath != null) {
                                result.success(savedPath)
                            } else {
                                result.error("SAVE_FAILED", "Gagal menyimpan file ke penyimpanan perangkat.", null)
                            }
                        } catch (e: Exception) {
                            result.error("SAVE_ERROR", e.message, null)
                        }
                    }
                    "openExternalUrl" -> {
                        try {
                            val url = call.argument<String>("url")
                            if (url.isNullOrBlank()) {
                                result.success(false)
                                return@setMethodCallHandler
                            }
                            val opened = launchExternalUrl(url)
                            result.success(opened)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun saveBytesToDevice(bytes: ByteArray, fileName: String, mimeType: String): String? {
        val resolver = applicationContext.contentResolver
        var savedUriString: String? = null

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            // 1. Simpan ke folder Download publik via MediaStore.Downloads
            try {
                val downloadValues = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, fileName)
                    put(MediaStore.Downloads.MIME_TYPE, mimeType)
                    put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                    put(MediaStore.Downloads.IS_PENDING, 1)
                }
                val downloadUri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, downloadValues)
                if (downloadUri != null) {
                    resolver.openOutputStream(downloadUri)?.use { out ->
                        out.write(bytes)
                        out.flush()
                    }
                    downloadValues.clear()
                    downloadValues.put(MediaStore.Downloads.IS_PENDING, 0)
                    resolver.update(downloadUri, downloadValues, null, null)
                    savedUriString = "/storage/emulated/0/Download/$fileName"
                }
            } catch (_: Exception) {
            }

            // 2. Jika file berupa gambar (PNG/JPG), simpan juga ke Galeri (Pictures/MigrantCare)
            if (mimeType.startsWith("image/")) {
                try {
                    val imageValues = ContentValues().apply {
                        put(MediaStore.Images.Media.DISPLAY_NAME, fileName)
                        put(MediaStore.Images.Media.MIME_TYPE, mimeType)
                        put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/MigrantCare")
                        put(MediaStore.Images.Media.IS_PENDING, 1)
                    }
                    val imageUri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, imageValues)
                    if (imageUri != null) {
                        resolver.openOutputStream(imageUri)?.use { out ->
                            out.write(bytes)
                            out.flush()
                        }
                        imageValues.clear()
                        imageValues.put(MediaStore.Images.Media.IS_PENDING, 0)
                        resolver.update(imageUri, imageValues, null, null)
                        if (savedUriString == null) {
                            savedUriString = "/storage/emulated/0/Pictures/MigrantCare/$fileName"
                        }
                    }
                } catch (_: Exception) {
                }
            }
        }

        // Fallback untuk Android 9 ke bawah atau jika MediaStore gagal
        if (savedUriString == null) {
            try {
                @Suppress("DEPRECATION")
                val downloadsDir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
                if (!downloadsDir.exists()) downloadsDir.mkdirs()
                val outFile = File(downloadsDir, fileName)
                FileOutputStream(outFile).use { out ->
                    out.write(bytes)
                    out.flush()
                }
                MediaScannerConnection.scanFile(
                    applicationContext,
                    arrayOf(outFile.absolutePath),
                    arrayOf(mimeType),
                    null
                )
                savedUriString = outFile.absolutePath
            } catch (_: Exception) {
            }
        }

        return savedUriString
    }

    private fun launchExternalUrl(url: String): Boolean {
        val parsedUri = Uri.parse(url)
        val host = parsedUri.host?.lowercase() ?: ""

        // Jika tautan adalah wa.me atau api.whatsapp.com, coba buka langsung aplikasi WhatsApp
        if (host.contains("wa.me") || host.contains("whatsapp.com")) {
            val phone = parsedUri.pathSegments.firstOrNull()?.replace(Regex("[^0-9]"), "") ?: ""
            val text = parsedUri.getQueryParameter("text") ?: ""
            val waSchemeUri = Uri.parse(
                "whatsapp://send?phone=$phone&text=${Uri.encode(text)}"
            )
            try {
                val waIntent = Intent(Intent.ACTION_VIEW, waSchemeUri).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(waIntent)
                return true
            } catch (_: Exception) {
                // Jika aplikasi WhatsApp tidak terinstal, lanjut buka tautan web wa.me di browser
            }
        }

        return try {
            val browserIntent = Intent(Intent.ACTION_VIEW, parsedUri).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(browserIntent)
            true
        } catch (_: Exception) {
            false
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_CODE_PICK_ACCOUNT) {
            val res = pendingResult
            pendingResult = null
            if (res != null) {
                if (resultCode == Activity.RESULT_OK && data != null) {
                    val accountName = data.getStringExtra(AccountManager.KEY_ACCOUNT_NAME)
                    val accountType = data.getStringExtra(AccountManager.KEY_ACCOUNT_TYPE)
                    if (!accountName.isNullOrBlank()) {
                        res.success(
                            mapOf(
                                "email" to accountName,
                                "type" to (accountType ?: "com.google")
                            )
                        )
                    } else {
                        res.success(null)
                    }
                } else {
                    res.success(null)
                }
            }
        }
    }
}
