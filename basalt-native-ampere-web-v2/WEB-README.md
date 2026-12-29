# Web-enabled native Basalt Desktop Ampere — Search v2
Upgrade by closing Desktop and extracting this package over the previous native
Web edition. Keep the profile folder. Do not rerun Setup.cmd for an existing profile.
The original native engine and all model files remain untouched.

The agent searches DuckDuckGo, and when necessary falls back to Yandex, Brave,
Bing, Google or Mojeek (provider preference depends on query locale). Searches
and visited URLs are sent to the relevant external services. Never send secrets
or private workspace data. Search may still fail if all providers rate-limit
or are unreachable. Failed results include provider-attempt diagnostics.

The browser reads public HTTPS pages via the same isolated, guarded Chromium
process. Redirects to sign-in pages, empty content, access challenges, and HTTP
errors are not successful pages. Agent instructions require exact URLs from
search results or supplied by the user and discourage repeated failed requests.
No logins, personal browser profiles, forms, private networks or arbitrary JS.
This is not a new inference engine.

First install only: Setup.cmd, then Enable-Web.cmd. The updated Windows
PowerShell 5.1 installer avoids native quote issues. Start-Basalt-Web.vbs can
prepare the module and launch Desktop without a separate console. Normally just
run Basalt-Ampere.exe; the browser helper launches on request, not while idle.
Web access stays disabled until opt-in. If it was enabled in the existing
profile, it remains enabled; run Enable-Web.cmd -Disable to turn it off.
Disable does not unregister the tool names or stop already-running calls.
