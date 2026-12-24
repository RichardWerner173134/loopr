package app.loopr.loopr

import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import java.io.FileNotFoundException

class MediaAccessException(val code: String, cause: Throwable? = null) : Exception(code, cause)

class MediaAccess(private val resolver: ContentResolver) {
    fun describe(uri: Uri): Map<String, Any> {
        resolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        val displayName = displayNameOf(uri)
        return mapOf(
            "uri" to uri.toString(),
            "displayName" to displayName,
            "hasVideo" to hasVideo(uri, displayName),
        )
    }

    fun openFileDescriptor(uri: Uri): Int = try {
        val descriptor = resolver.openFileDescriptor(uri, "r") ?: throw MediaAccessException(NOT_FOUND)
        descriptor.detachFd()
    } catch (error: SecurityException) {
        throw MediaAccessException(ACCESS_LOST, error)
    } catch (error: FileNotFoundException) {
        throw MediaAccessException(NOT_FOUND, error)
    } catch (error: IllegalArgumentException) {
        throw MediaAccessException(NOT_FOUND, error)
    }

    fun readText(uri: Uri): String =
        (resolver.openInputStream(uri) ?: throw MediaAccessException(NOT_FOUND))
            .use { it.readBytes().toString(Charsets.UTF_8) }

    fun writeText(uri: Uri, text: String): Boolean {
        val stream = resolver.openOutputStream(uri, "wt") ?: throw MediaAccessException(NOT_FOUND)
        stream.use { it.write(text.toByteArray(Charsets.UTF_8)) }
        return true
    }

    fun closeFileDescriptor(descriptor: Int) = ParcelFileDescriptor.adoptFd(descriptor).close()

    private fun displayNameOf(uri: Uri): String {
        val name = resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
            if (it.moveToFirst() && !it.isNull(0)) it.getString(0) else null
        }
        return name ?: uri.lastPathSegment.orEmpty()
    }

    private fun hasVideo(uri: Uri, displayName: String): Boolean {
        val mimeType = resolver.getType(uri)?.takeUnless { it == UNKNOWN_MIME_TYPE }
            ?: MimeTypeMap.getSingleton()
                .getMimeTypeFromExtension(displayName.substringAfterLast('.', "").lowercase())
        return mimeType?.startsWith("video/") == true
    }

    private companion object {
        const val ACCESS_LOST = "accessLost"
        const val NOT_FOUND = "notFound"
        const val UNKNOWN_MIME_TYPE = "application/octet-stream"
    }
}
