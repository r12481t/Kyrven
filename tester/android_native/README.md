# Android session storage (work in progress)

`SecureSessionPlugin.java` is an Android Keystore AES-GCM storage primitive for
an app-local session. It is not currently packaged or registered with the host;
it has not been tested on a device or independently security-reviewed. Do not
use it for real credentials yet. Its private file is excluded from Android
backup because the associated Keystore key is lost on uninstall. This is not
an implementation of the requested portable encrypted recovery file, nor of
launcher self-update. The game pack shares the process and cannot be treated as
untrusted code.
