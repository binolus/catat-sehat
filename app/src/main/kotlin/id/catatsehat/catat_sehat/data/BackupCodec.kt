package id.catatsehat.catat_sehat.data

import org.json.JSONObject
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.nio.charset.StandardCharsets
import java.security.SecureRandom
import java.util.zip.GZIPInputStream
import java.util.zip.GZIPOutputStream
import javax.crypto.AEADBadTagException
import javax.crypto.Cipher
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec
import javax.crypto.spec.SecretKeySpec

class BackupException(message: String) : Exception(message)

/**
 * 100% byte-for-byte compatible with Catat Sehat v1.x `.catatsehat` binary backup format:
 * [4B magic "CSBK"][1B version=1][1B flag: 0x00 plain gzip | 0x01 encrypted gzip]
 * If encrypted: [16B salt][12B nonce][16B GCM tag][ciphertext]
 * Note: Flutter's `cryptography` package stores MAC separately before ciphertext, while
 * Java's AES/GCM/NoPadding expects `ciphertext || mac`, so we convert transparently.
 */
object CatatSehatBackupCodec {
    private val MAGIC = byteArrayOf(0x43, 0x53, 0x42, 0x4B) // "CSBK"
    private const val FORMAT_VERSION: Byte = 1
    private const val FLAG_PLAIN_GZIP: Byte = 0x00
    private const val FLAG_ENCRYPTED_GZIP: Byte = 0x01
    private const val SALT_LEN = 16
    private const val NONCE_LEN = 12
    private const val MAC_LEN = 16
    private const val PBKDF2_ITERATIONS = 100_000
    private val secureRandom = SecureRandom()

    private fun hasMagic(bytes: ByteArray): Boolean {
        if (bytes.size < 6) return false
        for (i in 0 until 4) {
            if (bytes[i] != MAGIC[i]) return false
        }
        return true
    }

    fun isEncrypted(bytes: ByteArray): Boolean = hasMagic(bytes) && bytes[5] == FLAG_ENCRYPTED_GZIP

    private fun deriveKey(password: String, salt: ByteArray): SecretKeySpec {
        val spec = PBEKeySpec(password.toCharArray(), salt, PBKDF2_ITERATIONS, 256)
        val factory = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
        val keyBytes = factory.generateSecret(spec).encoded
        spec.clearPassword()
        return SecretKeySpec(keyBytes, "AES")
    }

    private fun gzipCompress(data: ByteArray): ByteArray {
        val out = ByteArrayOutputStream()
        GZIPOutputStream(out).use { it.write(data) }
        return out.toByteArray()
    }

    private fun gzipDecompress(data: ByteArray): ByteArray {
        return GZIPInputStream(ByteArrayInputStream(data)).use { it.readBytes() }
    }

    fun encode(payload: JSONObject, password: String? = null): ByteArray {
        val jsonBytes = payload.toString().toByteArray(StandardCharsets.UTF_8)
        val compressed = gzipCompress(jsonBytes)
        val pwd = password?.trim().orEmpty()

        val out = ByteArrayOutputStream()
        out.write(MAGIC)
        out.write(FORMAT_VERSION.toInt())

        if (pwd.isEmpty()) {
            out.write(FLAG_PLAIN_GZIP.toInt())
            out.write(compressed)
            return out.toByteArray()
        }

        val salt = ByteArray(SALT_LEN).also { secureRandom.nextBytes(it) }
        val nonce = ByteArray(NONCE_LEN).also { secureRandom.nextBytes(it) }
        val key = deriveKey(pwd, salt)

        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, key, GCMParameterSpec(MAC_LEN * 8, nonce))
        val cipherWithMac = cipher.doFinal(compressed)

        val cipherLen = cipherWithMac.size - MAC_LEN
        val cipherText = cipherWithMac.copyOfRange(0, cipherLen)
        val mac = cipherWithMac.copyOfRange(cipherLen, cipherWithMac.size)

        out.write(FLAG_ENCRYPTED_GZIP.toInt())
        out.write(salt)
        out.write(nonce)
        out.write(mac)
        out.write(cipherText)
        return out.toByteArray()
    }

    fun decode(bytes: ByteArray, password: String? = null): JSONObject {
        if (bytes.isEmpty()) throw BackupException("File backup kosong.")

        // Legacy plain JSON support
        if (!hasMagic(bytes)) {
            val text = try {
                String(bytes, StandardCharsets.UTF_8).trimStart()
            } catch (_: Exception) {
                throw BackupException("Format file tidak dikenali. Pilih file .catatsehat yang valid.")
            }
            if (!text.startsWith("{")) {
                throw BackupException("Format file tidak dikenali. Pilih file .catatsehat yang valid.")
            }
            return try {
                JSONObject(text)
            } catch (_: Exception) {
                throw BackupException("Isi file backup tidak valid.")
            }
        }

        val version = bytes[4]
        val flags = bytes[5]
        if (version != FORMAT_VERSION) {
            throw BackupException("Versi format backup ($version) belum didukung aplikasi ini.")
        }

        val compressed: ByteArray = when (flags) {
            FLAG_PLAIN_GZIP -> bytes.copyOfRange(6, bytes.size)
            FLAG_ENCRYPTED_GZIP -> {
                val pwd = password?.trim().orEmpty()
                if (pwd.isEmpty()) {
                    throw BackupException("Backup ini terkunci. Masukkan kata sandi.")
                }
                val headerLen = 6 + SALT_LEN + NONCE_LEN + MAC_LEN
                if (bytes.size <= headerLen) {
                    throw BackupException("File backup terenkripsi rusak atau terpotong.")
                }
                val salt = bytes.copyOfRange(6, 6 + SALT_LEN)
                val nonce = bytes.copyOfRange(6 + SALT_LEN, 6 + SALT_LEN + NONCE_LEN)
                val mac = bytes.copyOfRange(6 + SALT_LEN + NONCE_LEN, headerLen)
                val cipherText = bytes.copyOfRange(headerLen, bytes.size)

                // Reassemble ciphertext || mac for Java AES/GCM
                val combined = ByteArray(cipherText.size + mac.size)
                System.arraycopy(cipherText, 0, combined, 0, cipherText.size)
                System.arraycopy(mac, 0, combined, cipherText.size, mac.size)

                val key = deriveKey(pwd, salt)
                try {
                    val cipher = Cipher.getInstance("AES/GCM/NoPadding")
                    cipher.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(MAC_LEN * 8, nonce))
                    cipher.doFinal(combined)
                } catch (_: AEADBadTagException) {
                    throw BackupException("Kata sandi backup salah atau file telah berubah.")
                } catch (_: Exception) {
                    throw BackupException("Kata sandi backup salah atau file telah berubah.")
                }
            }
            else -> throw BackupException("Header file backup tidak valid.")
        }

        return try {
            val rawJson = String(gzipDecompress(compressed), StandardCharsets.UTF_8)
            JSONObject(rawJson)
        } catch (e: BackupException) {
            throw e
        } catch (_: Exception) {
            throw BackupException("File backup rusak dan tidak bisa dibaca.")
        }
    }
}
