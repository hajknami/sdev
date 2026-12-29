# Web-enabled native Basalt Desktop Ampere

Run Setup.cmd to import the local Ampere engine as before (keep an existing
profile if upgrading). Then run Enable-Web.cmd once. It uses uv to prepare
a separate Python environment with DDGS and Playwright and checks Chromium.
Playwright's standard user-level Chromium cache is reused when the installed
browser revision matches; otherwise Playwright downloads the matching revision.
No OpenWebUI, GitHub login, browser account, API key or external Manager needed.

The main agent and its workspace subagents now have web_search (DuckDuckGo)
and web_fetch (Playwright Chromium) tools. Ask the agent to research online,
read the relevant pages, and cite URLs. Search can be rate-limited by the
provider. The browser uses a fresh temporary context; public HTTPS GET/HEAD
requests only, no signed-in sessions, forms, downloads, arbitrary JavaScript from
the model, private network, loopback or file URLs. A local CONNECT proxy
validates public DNS/IP destinations and connects to the checked addresses.
Some sites require login, POST or nonstandard ports and will not work.

Queries and visited URLs are sent to external services; do not include private
workspace data or credentials. Internet access is off until you run Enable-Web.cmd.
Disable with Enable-Web.cmd -Disable; remove the web environment under
profile/agent/web separately if desired. Disable prevents new native web calls;
the original shell approval/Auto mode is separate.

This is still the community Windows x64 SM8.6 binary, not a new inference engine.
