package org.kyrven.testhost;

import android.app.Activity;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.util.AtomicFile;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

import java.io.File;
import java.io.FileOutputStream;
import java.io.FileInputStream;
import java.io.ByteArrayOutputStream;
import java.security.KeyStore;
import java.util.Arrays;
import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;

/** Android-only storage primitive. Not registered in the host yet. */
public final class SecureSessionPlugin extends GodotPlugin {
    private static final String ALIAS = "org.kyrven.testhost.session.v1";
    private static final byte[] MAGIC = new byte[] { 'K', 'Y', 'R', 'S', 'E', 'S', '0', '1' };
    private static final int NONCE_BYTES = 12;
    private static final int MAX_BYTES = 32768;

    public SecureSessionPlugin(Godot godot) { super(godot); }
    @Override public String getPluginName() { return "KyrvenSecureSession"; }

    private AtomicFile file() {
        Activity activity = getActivity();
        if (activity == null) throw new IllegalStateException("No Android activity");
        // Excluded from Android's automatic backup: the Keystore key does not
        // survive uninstall, so restoring this ciphertext would be misleading.
        return new AtomicFile(new File(activity.getNoBackupFilesDir(), "session.v1"));
    }

    private SecretKey key(boolean create) throws Exception {
        KeyStore store = KeyStore.getInstance("AndroidKeyStore");
        store.load(null);
        if (store.containsAlias(ALIAS)) {
            KeyStore.Entry entry = store.getEntry(ALIAS, null);
            if (!(entry instanceof KeyStore.SecretKeyEntry)) throw new IllegalStateException("Invalid key");
            return ((KeyStore.SecretKeyEntry) entry).getSecretKey();
        }
        if (!create) throw new IllegalStateException("Session key missing");
        KeyGenerator generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore");
        generator.init(new KeyGenParameterSpec.Builder(ALIAS,
                KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256).build());
        return generator.generateKey();
    }

    @UsedByGodot
    public synchronized boolean saveSession(String json) {
        if (json == null) return false;
        byte[] plain = json.getBytes(java.nio.charset.StandardCharsets.UTF_8);
        if (plain.length == 0 || plain.length > MAX_BYTES) return false;
        FileOutputStream out = null;
        AtomicFile target = null;
        try {
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.ENCRYPT_MODE, key(true));
            byte[] nonce = cipher.getIV();
            if (nonce == null || nonce.length != NONCE_BYTES) return false;
            cipher.updateAAD(MAGIC);
            byte[] encrypted = cipher.doFinal(plain);
            target = file();
            out = target.startWrite();
            out.write(MAGIC);
            out.write(nonce);
            out.write(encrypted);
            target.finishWrite(out);
            out = null;
            return true;
        } catch (Exception ignored) {
            if (out != null && target != null) target.failWrite(out);
            return false;
        } finally {
            Arrays.fill(plain, (byte) 0);
        }
    }

    @UsedByGodot
    public synchronized String readSession() {
        byte[] plain = null;
        try {
            AtomicFile target = file();
            byte[] envelope;
            // AtomicFile.openRead also recovers an interrupted write's backup.
            try (FileInputStream input = target.openRead();
                    ByteArrayOutputStream bytes = new ByteArrayOutputStream()) {
                byte[] buffer = new byte[4096];
                int count;
                while ((count = input.read(buffer)) != -1) {
                    if (bytes.size() + count > MAGIC.length + NONCE_BYTES + MAX_BYTES + 16) return "";
                    bytes.write(buffer, 0, count);
                }
                envelope = bytes.toByteArray();
            }
            if (envelope.length < MAGIC.length + NONCE_BYTES + 16 ||
                    envelope.length > MAGIC.length + NONCE_BYTES + MAX_BYTES + 16) return "";
            if (!Arrays.equals(MAGIC, Arrays.copyOfRange(envelope, 0, MAGIC.length))) return "";
            byte[] nonce = Arrays.copyOfRange(envelope, MAGIC.length, MAGIC.length + NONCE_BYTES);
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.DECRYPT_MODE, key(false), new GCMParameterSpec(128, nonce));
            cipher.updateAAD(MAGIC);
            plain = cipher.doFinal(envelope, MAGIC.length + NONCE_BYTES,
                    envelope.length - MAGIC.length - NONCE_BYTES);
            return new String(plain, java.nio.charset.StandardCharsets.UTF_8);
        } catch (Exception ignored) {
            // Do not expose provider exceptions or credential contents in logs.
            return "";
        } finally {
            if (plain != null) Arrays.fill(plain, (byte) 0);
        }
    }

    @UsedByGodot
    public synchronized boolean clearSession() {
        try {
            file().delete();
            KeyStore store = KeyStore.getInstance("AndroidKeyStore");
            store.load(null);
            if (store.containsAlias(ALIAS)) store.deleteEntry(ALIAS);
            return true;
        } catch (Exception ignored) {
            return false;
        }
    }
}
