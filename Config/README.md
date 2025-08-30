Configuring PocketBase base URL

You have two simple options; both are supported by AppConfig.pocketBaseURL:

Option A — Xcode Scheme env var (fast for Debug)
1) In Xcode: Product → Scheme → Edit Scheme → Run → Arguments.
2) Add Environment Variable: POCKETBASE_BASE_URL → https://your-pocketbase.example.com (must include scheme).
3) Build & run. The app will read this value at launch.

Option B — Info.plist key (works for all builds)
1) In Xcode: select target → Info tab.
2) Under "Custom iOS Target Properties", add a String key: POCKETBASE_BASE_URL with value https://your-pocketbase.example.com
   - If your project uses a generated Info.plist (no physical file), this still works.
   - If you prefer xcconfig, create Config/Local.xcconfig (see below) and wire it in Build Settings → Info.plist Values by adding a user-defined setting, then reference $(POCKETBASE_BASE_URL) in a POCKETBASE_BASE_URL Info key.
3) Clean build. The app will read the key from the bundle Info.

Templates
- .env.example: example of the env var name and expected format.
- Local.xcconfig: optional local config you can adopt if you prefer build settings.

Notes
- HTTPS only in production. Avoid embedding admin secrets.
- App falls back to http://127.0.0.1:8090 if nothing is provided.
- You don’t need to rebuild the app to change the Scheme env var for Debug.
