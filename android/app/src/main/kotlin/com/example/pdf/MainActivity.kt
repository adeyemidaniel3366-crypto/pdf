package com.example.pdf

import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import androidx.activity.result.contract.ActivityResultContracts
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val ioExecutor = Executors.newSingleThreadExecutor()
    private var pendingFolderResult: MethodChannel.Result? = null
    private var shareChannel: MethodChannel? = null
    private var pendingSharedIntent: Intent? = null
    private var pendingSharedFiles: List<Map<String, String>>? = null

    private val folderPicker =
        registerForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
            val methodResult = pendingFolderResult ?: return@registerForActivityResult
            pendingFolderResult = null

            if (result.resultCode != RESULT_OK) {
                methodResult.success(null)
                return@registerForActivityResult
            }

            val treeUri = result.data?.data
            if (treeUri == null) {
                methodResult.error("NO_FOLDER_SELECTED", "No folder was selected.", null)
                return@registerForActivityResult
            }

            try {
                val flags = result.data?.flags ?: 0
                val accessFlags = flags and
                    (Intent.FLAG_GRANT_READ_URI_PERMISSION or
                        Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
                contentResolver.takePersistableUriPermission(treeUri, accessFlags)
                getSharedPreferences(PREFERENCES_NAME, MODE_PRIVATE)
                    .edit()
                    .putString(TREE_URI_KEY, treeUri.toString())
                    .apply()
                methodResult.success(folderInfo(treeUri))
            } catch (error: Exception) {
                methodResult.error(
                    "FOLDER_PERMISSION_FAILED",
                    "Could not retain access to the selected folder.",
                    error.message
                )
            }
        }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "pickFolder" -> pickFolder(result)
                "getSelectedFolder" -> {
                    try {
                        result.success(selectedFolderInfo())
                    } catch (error: Exception) {
                        result.error("FOLDER_LOOKUP_FAILED", error.message, null)
                    }
                }
                "clearSelectedFolder" -> {
                    try {
                        clearSelectedFolder()
                        result.success(null)
                    } catch (error: Exception) {
                        result.error("FOLDER_CLEAR_FAILED", error.message, null)
                    }
                }
                "saveFile" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val fileName = call.argument<String>("fileName")
                    if (bytes == null || fileName.isNullOrBlank()) {
                        result.error(
                            "INVALID_FILE",
                            "A file name and contents are required.",
                            null
                        )
                    } else {
                        saveFileAsync(bytes, fileName, result)
                    }
                }
                else -> result.notImplemented()
            }
        }
        pendingSharedIntent = intent.takeIf(::isShareIntent)

        shareChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SHARE_CHANNEL_NAME
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "takePendingShares" -> {
                        val queuedFiles = pendingSharedFiles
                        pendingSharedFiles = null
                        val sharedIntent = pendingSharedIntent
                        pendingSharedIntent = null
                        if (queuedFiles != null) {
                            result.success(sharePayload(queuedFiles))
                        } else if (sharedIntent == null) {
                            result.success(sharePayload(emptyList()))
                        } else {
                            copySharedFiles(sharedIntent) { files, error ->
                                if (error != null) {
                                    result.error(
                                        "SHARE_IMPORT_FAILED",
                                        error.message,
                                        null
                                    )
                                } else {
                                    result.success(sharePayload(files))
                                }
                            }
                        }
                    }
                    "acknowledgeSharedFiles" -> {
                        pendingSharedIntent = null
                        pendingSharedFiles = null
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (!isShareIntent(intent)) return
        pendingSharedIntent = intent

        if (shareChannel == null) {
            return
        }
        copySharedFiles(intent) { files, error ->
            if (error != null) {
                shareChannel?.invokeMethod(
                    "shareReceiveError",
                    error.message ?: "Could not read the shared files."
                )
            } else {
                pendingSharedFiles = files
                shareChannel?.invokeMethod("sharedFilesReceived", sharePayload(files))
            }
        }
    }

    private fun isShareIntent(intent: Intent): Boolean =
        intent.action == Intent.ACTION_SEND ||
            intent.action == Intent.ACTION_SEND_MULTIPLE ||
            (intent.action == Intent.ACTION_VIEW && intent.data != null)

    private fun sharePayload(files: List<Map<String, String>>): Map<String, Any?> =
        mapOf("files" to files, "toolId" to null)

    private fun copySharedFiles(
        shareIntent: Intent,
        callback: (List<Map<String, String>>, Exception?) -> Unit
    ) {
        ioExecutor.execute {
            try {
                val uris = mutableListOf<Uri>()
                if (shareIntent.action == Intent.ACTION_SEND) {
                    shareIntent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
                        ?.let(uris::add)
                } else {
                    shareIntent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM)
                        ?.let(uris::addAll)
                }
                shareIntent.clipData?.let { clip ->
                    for (index in 0 until clip.itemCount) {
                        clip.getItemAt(index).uri?.let(uris::add)
                    }
                }
                shareIntent.data?.let(uris::add)

                val files = uris.distinct().map { uri -> copySharedUri(uri) }
                if (files.isEmpty()) {
                    throw IOException("The shared item did not contain a readable file.")
                }
                Handler(Looper.getMainLooper()).post { callback(files, null) }
            } catch (error: Exception) {
                Handler(Looper.getMainLooper()).post { callback(emptyList(), error) }
            }
        }
    }

    private fun copySharedUri(uri: Uri): Map<String, String> {
        val metadata = contentResolver.query(
            uri,
            arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE),
            null,
            null,
            null
        )?.use { cursor ->
            if (!cursor.moveToFirst()) null else {
                val nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                val sizeIndex = cursor.getColumnIndex(OpenableColumns.SIZE)
                cursor.getString(nameIndex.takeIf { it >= 0 } ?: 0) to
                    (if (sizeIndex >= 0) cursor.getLong(sizeIndex) else -1L)
            }
        }
        val mimeType = contentResolver.getType(uri)
        val fallbackExtension = MimeTypeMap.getSingleton()
            .getExtensionFromMimeType(mimeType)
            ?.takeIf { it.isNotBlank() }
        val rawName = metadata?.first?.takeIf { it.isNotBlank() }
            ?: "shared_file${fallbackExtension?.let { ".$it" } ?: ""}"
        val extension = rawName.substringAfterLast('.', "")
            .ifBlank { fallbackExtension ?: "" }
            .lowercase()
        val name = if (rawName.contains('.') || extension.isBlank()) {
            rawName
        } else {
            "$rawName.$extension"
        }
        val outputFile = File.createTempFile(
            "shared_",
            extension.takeIf { it.isNotBlank() }?.let { ".$it" } ?: ".dat",
            cacheDir
        )
        contentResolver.openInputStream(uri)?.use { input ->
            outputFile.outputStream().use { output -> input.copyTo(output) }
        } ?: throw IOException("Could not read shared file: $name")
        return mapOf(
            "name" to name,
            "path" to outputFile.absolutePath,
            "extension" to extension,
        )
    }

    private fun pickFolder(result: MethodChannel.Result) {
        if (pendingFolderResult != null) {
            result.error("PICKER_BUSY", "A folder picker is already open.", null)
            return
        }

        pendingFolderResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PREFIX_URI_PERMISSION
            )
        }
        try {
            folderPicker.launch(intent)
        } catch (error: Exception) {
            pendingFolderResult = null
            result.error("PICKER_UNAVAILABLE", error.message, null)
        }
    }

    private fun selectedFolderInfo(): Map<String, String>? {
        val treeUri = getSharedPreferences(PREFERENCES_NAME, MODE_PRIVATE)
            .getString(TREE_URI_KEY, null)
            ?.let(Uri::parse)
            ?: return null

        val hasWriteAccess = contentResolver.persistedUriPermissions.any {
            it.uri == treeUri && it.isWritePermission
        }
        if (!hasWriteAccess) {
            getSharedPreferences(PREFERENCES_NAME, MODE_PRIVATE)
                .edit()
                .remove(TREE_URI_KEY)
                .apply()
            return null
        }
        return folderInfo(treeUri)
    }

    private fun folderInfo(treeUri: Uri): Map<String, String> {
        val documentId = DocumentsContract.getTreeDocumentId(treeUri)
        val documentUri =
            DocumentsContract.buildDocumentUriUsingTree(treeUri, documentId)
        val displayName = contentResolver.query(
            documentUri,
            arrayOf(OpenableColumns.DISPLAY_NAME),
            null,
            null,
            null
        )?.use { cursor ->
            if (cursor.moveToFirst()) {
                cursor.getString(cursor.getColumnIndexOrThrow(OpenableColumns.DISPLAY_NAME))
            } else {
                null
            }
        } ?: "Selected folder"

        return mapOf("uri" to treeUri.toString(), "name" to displayName)
    }

    private fun clearSelectedFolder() {
        val preferences = getSharedPreferences(PREFERENCES_NAME, MODE_PRIVATE)
        val treeUri = preferences.getString(TREE_URI_KEY, null)?.let(Uri::parse)
        if (treeUri != null) {
            contentResolver.releasePersistableUriPermission(
                treeUri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION
            )
        }
        preferences.edit().remove(TREE_URI_KEY).apply()
    }

    private fun saveFileAsync(
        bytes: ByteArray,
        requestedName: String,
        result: MethodChannel.Result
    ) {
        ioExecutor.execute {
            try {
                val treeUri = getSharedPreferences(PREFERENCES_NAME, MODE_PRIVATE)
                    .getString(TREE_URI_KEY, null)
                    ?.let(Uri::parse)
                    ?: throw SecurityException("No phone folder has been selected.")
                val hasWriteAccess = contentResolver.persistedUriPermissions.any {
                    it.uri == treeUri && it.isWritePermission
                }
                if (!hasWriteAccess) {
                    throw SecurityException("Folder access has expired. Select the folder again.")
                }

                val documentId = DocumentsContract.getTreeDocumentId(treeUri)
                val parentUri =
                    DocumentsContract.buildDocumentUriUsingTree(treeUri, documentId)
                val existingNames = mutableSetOf<String>()
                val childrenUri =
                    DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, documentId)
                contentResolver.query(
                    childrenUri,
                    arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME),
                    null,
                    null,
                    null
                )?.use { cursor ->
                    val nameColumn = cursor.getColumnIndexOrThrow(
                        DocumentsContract.Document.COLUMN_DISPLAY_NAME
                    )
                    while (cursor.moveToNext()) {
                        existingNames.add(cursor.getString(nameColumn))
                    }
                }

                val dot = requestedName.lastIndexOf('.')
                val baseName = if (dot > 0) requestedName.substring(0, dot) else requestedName
                val extension = if (dot > 0) requestedName.substring(dot) else ""
                var name = requestedName
                var counter = 2
                while (existingNames.contains(name)) {
                    name = "$baseName ($counter)$extension"
                    counter++
                }

                val mimeType = MimeTypeMap.getSingleton()
                    .getMimeTypeFromExtension(extension.removePrefix(".").lowercase())
                    ?: "application/octet-stream"
                val documentUri = DocumentsContract.createDocument(
                    contentResolver,
                    parentUri,
                    mimeType,
                    name
                ) ?: throw IOException("The selected folder could not create a file.")

                try {
                    contentResolver.openOutputStream(documentUri, "w")?.use { output ->
                        output.write(bytes)
                        output.flush()
                    } ?: throw IOException("The selected folder could not open the new file.")
                } catch (error: Exception) {
                    DocumentsContract.deleteDocument(contentResolver, documentUri)
                    throw error
                }

                Handler(Looper.getMainLooper()).post { result.success(null) }
            } catch (error: Exception) {
                Handler(Looper.getMainLooper()).post {
                    result.error("FILE_SAVE_FAILED", error.message, null)
                }
            }
        }
    }

    companion object {
        private const val CHANNEL_NAME = "aeroconvert/storage_access"
        private const val SHARE_CHANNEL_NAME = "aeroconvert/share_intake"
        private const val PREFERENCES_NAME = "aeroconvert_saf"
        private const val TREE_URI_KEY = "tree_uri"
    }
}
