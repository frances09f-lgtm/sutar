package com.twwios.sutar

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    // In-app update: the APK is downloaded in Dart and handed to Android's own
    // package installer here. Android only lets an app do that after the user
    // has allowed "Install unknown apps" for this app, and no app can grant
    // that to itself, so the check and the settings screen live here.
    // The file itself is checked before it is handed over: a short download, a
    // file for the other flavour or one signed with another key is refused
    // with the reason, instead of letting Android answer "App not installed".
    private val updateChannel = "sutar/update"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, updateChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canInstall" -> result.success(
                        Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                            packageManager.canRequestPackageInstalls()
                    )
                    "openInstallSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            try {
                                startActivity(
                                    Intent(
                                        Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                        Uri.parse("package:$packageName")
                                    ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                )
                            } catch (error: Exception) {
                                result.error(
                                    "no_settings",
                                    "Could not open the install permission screen: ${error.message}",
                                    null
                                )
                                return@setMethodCallHandler
                            }
                        }
                        result.success(null)
                    }
                    "verifyApk" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("no_apk", "APK path missing", null)
                            return@setMethodCallHandler
                        }
                        verifyApk(path, result)
                    }
                    "installApk" -> {
                        val path = call.argument<String>("path")
                        val file = if (path == null) null else File(path)
                        if (file == null || !file.exists()) {
                            result.error("no_apk", "APK not found: $path", null)
                            return@setMethodCallHandler
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                            !packageManager.canRequestPackageInstalls()
                        ) {
                            result.error(
                                "no_permission",
                                "Install unknown apps is off for $packageName",
                                null
                            )
                            return@setMethodCallHandler
                        }
                        try {
                            val uri = FileProvider.getUriForFile(
                                this,
                                "$packageName.fileprovider",
                                file
                            )
                            val intent = Intent(Intent.ACTION_VIEW)
                                .setDataAndType(
                                    uri,
                                    "application/vnd.android.package-archive"
                                )
                                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(null)
                        } catch (error: Exception) {
                            result.error(
                                "install_failed",
                                "Could not open the installer: ${error.message}",
                                null
                            )
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /// Reads the downloaded file as an APK and compares it with the running app:
    /// same package, a higher version code, the same signing certificate.
    private fun verifyApk(path: String, result: MethodChannel.Result) {
        val file = File(path)
        if (!file.exists()) {
            result.error("no_apk", "APK not found: $path", null)
            return
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManagerFlags.signingCertificates
        } else {
            PackageManagerFlags.signatures
        }
        val archive = packageManager.getPackageArchiveInfo(path, flags)
        if (archive == null) {
            result.error(
                "bad_apk",
                "the downloaded file is not a readable APK (${file.length()} bytes)",
                null
            )
            return
        }
        if (archive.packageName != packageName) {
            result.error(
                "wrong_package",
                "the downloaded file is ${archive.packageName}, this app is $packageName",
                null
            )
            return
        }
        val own = packageManager.getPackageInfo(packageName, flags)
        val archiveCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            archive.longVersionCode
        } else {
            archive.versionCode.toLong()
        }
        val ownCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            own.longVersionCode
        } else {
            own.versionCode.toLong()
        }
        if (archiveCode <= ownCode) {
            result.error(
                "old_apk",
                "the downloaded file is version $archiveCode, the installed app is $ownCode",
                null
            )
            return
        }
        if (!sameSigner(own, archive)) {
            result.error(
                "wrong_key",
                "the downloaded file is signed with a different key than the installed app",
                null
            )
            return
        }
        result.success(
            mapOf(
                "packageName" to archive.packageName,
                "versionCode" to archiveCode,
                "installedVersionCode" to ownCode
            )
        )
    }

    private fun sameSigner(installed: android.content.pm.PackageInfo,
                           archive: android.content.pm.PackageInfo): Boolean {
        val a = signerHashes(installed)
        val b = signerHashes(archive)
        return a.isNotEmpty() && a == b
    }

    private fun signerHashes(info: android.content.pm.PackageInfo): Set<String> {
        val out = HashSet<String>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val signing = info.signingInfo ?: return out
            for (signer in signing.apkContentsSigners) {
                out.add(sha256(signer.toByteArray()))
            }
        } else {
            val signatures = info.signatures ?: return out
            for (signature in signatures) {
                out.add(sha256(signature.toByteArray()))
            }
        }
        return out
    }

    private fun sha256(bytes: ByteArray): String {
        val digest = MessageDigest.getInstance("SHA-256").digest(bytes)
        val out = StringBuilder(digest.size * 2)
        for (byte in digest) {
            out.append(String.format("%02x", byte))
        }
        return out.toString()
    }

    /// PackageManager flag constants, kept out of the handler for readability.
    private object PackageManagerFlags {
        val signatures: Int = android.content.pm.PackageManager.GET_SIGNATURES
        val signingCertificates: Int =
            android.content.pm.PackageManager.GET_SIGNING_CERTIFICATES
    }
}
