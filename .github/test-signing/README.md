# Public debug-only APK signing key

`public-debug.p12` is an intentionally public test key for `org.kyrven.flighttest`
debug builds. It is not a secret and must **never** sign production releases or
apps entrusted with sensitive data: anyone can use it to impersonate an update.
The debug-only keystore password is `android` and the alias is
`androiddebugkey`. The SHA-256 certificate fingerprint is:

`d2c794c62864ad99d445cd5d6b67db78bab7331835e73085a522ab7b1cb637f9`

The workflow checks this fingerprint on both ARM APKs before publishing, so
all branches carrying this workflow can produce mutually updateable test builds.
Do not regenerate or replace this key casually: doing so forces another Android
signature transition. The key expires in 2056; it is not a release key.

Previous builds used a different ephemeral key each run. Android cannot update
those installations with this key; users must uninstall once, potentially losing
app data. Thereafter, builds made with this public debug key can update each
other as long as package name, signing key, compatible Android version and
version-code rules permit. This does not prove device installation works.
