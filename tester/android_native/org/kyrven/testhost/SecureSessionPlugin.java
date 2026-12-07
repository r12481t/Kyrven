package org.kyrven.testhost;

import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.content.pm.Signature;
import android.os.Build;
import android.provider.Settings;
import android.net.Uri;
import android.util.Base64;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.util.AtomicFile;

import androidx.core.content.FileProvider;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;
import org.godotengine.godot.plugin.SignalInfo;

import java.io.File;
import java.io.FileOutputStream;
import java.io.FileInputStream;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.HashSet;
import java.util.Set;
import java.util.TreeSet;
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
    private static final int CREATE_RECOVERY = 26131;
    private static final int OPEN_RECOVERY = 26132;

    // Godot already uses FileProvider; a distinct subclass avoids manifest
    // merger conflicts with its provider and keeps our shared path restricted.
    public static final class UpdateProvider extends FileProvider { }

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

    @Override public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();
        signals.add(new SignalInfo("recoveryDocumentSelected", String.class, String.class));
        signals.add(new SignalInfo("launcherInstallerFailed"));
        return signals;
    }

    @UsedByGodot
    public boolean selectRecoveryDocument(boolean create) {
        Activity activity = getActivity();
        if (activity == null) return false;
        try {
            Intent intent = new Intent(create ? Intent.ACTION_CREATE_DOCUMENT : Intent.ACTION_OPEN_DOCUMENT);
            intent.addCategory(Intent.CATEGORY_OPENABLE);
            intent.setType(create ? "application/octet-stream" : "*/*");
            intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_GRANT_WRITE_URI_PERMISSION |
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION);
            if (create) intent.putExtra(Intent.EXTRA_TITLE, "kyrven-recovery.vault");
            activity.runOnUiThread(() -> {
                try {
                    activity.startActivityForResult(intent, create ? CREATE_RECOVERY : OPEN_RECOVERY);
                } catch (Exception ignored) {
                    emitSignal("recoveryDocumentSelected", create ? "create" : "open", "");
                }
            });
            return true;
        } catch (Exception ignored) {
            return false;
        }
    }

    @Override
    public void onMainActivityResult(int requestCode, int resultCode, Intent data) {
        if (requestCode != CREATE_RECOVERY && requestCode != OPEN_RECOVERY) return;
        String mode = requestCode == CREATE_RECOVERY ? "create" : "open";
        try {
            if (resultCode != Activity.RESULT_OK || data == null || data.getData() == null) {
                emitSignal("recoveryDocumentSelected", mode, "");
                return;
            }
            Uri uri = data.getData();
            if (!"content".equals(uri.getScheme())) throw new IllegalArgumentException();
            int flags = data.getFlags() & (Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_GRANT_WRITE_URI_PERMISSION);
            if (flags != (Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_GRANT_WRITE_URI_PERMISSION))
                throw new SecurityException("Recovery document must support read and write");
            Activity activity = getActivity();
            if (activity == null) throw new IllegalStateException();
            activity.getContentResolver().takePersistableUriPermission(uri, flags);
            emitSignal("recoveryDocumentSelected", mode, uri.toString());
        } catch (Exception ignored) {
            emitSignal("recoveryDocumentSelected", mode, "");
        }
    }

    // Base64 transports encrypted bytes only; the recovery phrase is never sent
    // to a document provider. Content provider writes cannot be assumed atomic.
    @UsedByGodot
    public boolean writeRecovery(String uriText, String base64) {
        try {
            Activity activity = getActivity();
            if (activity == null) return false;
            Uri uri = Uri.parse(uriText);
            if (!"content".equals(uri.getScheme()) || base64.length() > MAX_BYTES * 2) return false;
            byte[] bytes = Base64.decode(base64, Base64.NO_WRAP);
            if (bytes.length == 0 || bytes.length > MAX_BYTES) return false;
            try (OutputStream out = activity.getContentResolver().openOutputStream(uri, "wt")) {
                if (out == null) return false;
                out.write(bytes);
                out.flush();
            }
            // A provider may reject writes or truncate; check the result.
            return base64.equals(readRecovery(uriText));
        } catch (Exception ignored) { return false; }
    }

    @UsedByGodot
    public String readRecovery(String uriText) {
        try {
            Activity activity = getActivity();
            if (activity == null) return "";
            Uri uri = Uri.parse(uriText);
            if (!"content".equals(uri.getScheme())) return "";
            try (InputStream input = activity.getContentResolver().openInputStream(uri);
                    ByteArrayOutputStream bytes = new ByteArrayOutputStream()) {
                if (input == null) return "";
                byte[] buffer = new byte[4096];
                int count;
                while ((count = input.read(buffer)) != -1) {
                    if (bytes.size() + count > MAX_BYTES) return "";
                    bytes.write(buffer, 0, count);
                }
                return Base64.encodeToString(bytes.toByteArray(), Base64.NO_WRAP);
            }
        } catch (Exception ignored) { return ""; }
    }

    @UsedByGodot
    public long installedVersion() {
        try {
            Activity activity = getActivity();
            if (activity == null) return 0;
            PackageInfo info = activity.getPackageManager().getPackageInfo(activity.getPackageName(), 0);
            return Build.VERSION.SDK_INT >= 28 ? info.getLongVersionCode() : info.versionCode;
        } catch (Exception ignored) { return 0; }
    }

    private static Set<String> signerSet(PackageInfo info) throws Exception {
        Signature[] signatures = Build.VERSION.SDK_INT >= 28
                ? (info.signingInfo == null ? null : info.signingInfo.getApkContentsSigners())
                : info.signatures;
        Set<String> result = new TreeSet<>();
        if (signatures == null) return result;
        for (Signature signature : signatures) {
            byte[] digest = java.security.MessageDigest.getInstance("SHA-256").digest(signature.toByteArray());
            result.add(Base64.encodeToString(digest, Base64.NO_WRAP));
        }
        return result;
    }

    // Only accept a newer APK from our own private files directory with the
    // same package and signer. Android's installer additionally verifies the
    // APK signature and requires explicit user confirmation.
    @UsedByGodot
    public String installLauncherUpdate(String inputPath) {
        try {
            Activity activity = getActivity();
            if (activity == null) return "unavailable";
            File input = new File(inputPath).getCanonicalFile();
            String allowed = activity.getFilesDir().getCanonicalPath() + File.separator;
            if (!input.getPath().startsWith(allowed) || !input.isFile() || input.length() <= 0 || input.length() > 150L * 1024 * 1024)
                return "invalid";
            PackageManager pm = activity.getPackageManager();
            int flags = Build.VERSION.SDK_INT >= 28 ? PackageManager.GET_SIGNING_CERTIFICATES : PackageManager.GET_SIGNATURES;
            PackageInfo installed = pm.getPackageInfo(activity.getPackageName(), flags);
            PackageInfo candidate = pm.getPackageArchiveInfo(input.getPath(), flags);
            if (candidate == null || !activity.getPackageName().equals(candidate.packageName)) return "invalid";
            long version = Build.VERSION.SDK_INT >= 28 ? candidate.getLongVersionCode() : candidate.versionCode;
            if (version <= installedVersion()) return "not_newer";
            Set<String> installedSigners = signerSet(installed);
            if (installedSigners.isEmpty() || !installedSigners.equals(signerSet(candidate))) return "wrong_signer";
            if (Build.VERSION.SDK_INT >= 26 && !pm.canRequestPackageInstalls()) {
                Intent settings = new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                        Uri.parse("package:" + activity.getPackageName()));
                activity.runOnUiThread(() -> {
                    try { activity.startActivity(settings); }
                    catch (Exception ignored) { emitSignal("launcherInstallerFailed"); }
                });
                return "permission_required";
            }
            File updates = new File(activity.getCacheDir(), "launcher-updates");
            if (!updates.isDirectory() && !updates.mkdirs()) return "unavailable";
            File staged = new File(updates, "launcher-update.apk");
            try (FileInputStream in = new FileInputStream(input); FileOutputStream out = new FileOutputStream(staged)) {
                byte[] buffer = new byte[65536];
                int count;
                while ((count = in.read(buffer)) != -1) out.write(buffer, 0, count);
                out.getFD().sync();
            }
            Uri uri = FileProvider.getUriForFile(activity, activity.getPackageName() + ".kyrven-updates", staged);
            Intent install = new Intent(Intent.ACTION_VIEW);
            install.setDataAndType(uri, "application/vnd.android.package-archive");
            install.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            activity.runOnUiThread(() -> {
                try { activity.startActivity(install); }
                catch (Exception ignored) { emitSignal("launcherInstallerFailed"); }
            });
            return "installer_opened";
        } catch (Exception ignored) { return "unavailable"; }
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
