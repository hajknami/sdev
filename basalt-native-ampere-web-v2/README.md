# Basalt Desktop Ampere — native portable Windows x64 build

MIT-licensed Basalt Desktop v0.1.2, upstream revision a1b2a130069a61c42b9f7fa9da4bca769878e4a1.
The actual GPUI desktop executable embeds the Ampere Manager and the Agent. Its
built-in This PC mode automatically starts the Manager and pairs the local device.
No manual server connection, pairing code, GitHub login, compiler or external Manager
is needed to use an already installed local Ampere engine.

## First launch on any supported PC

1. Extract the whole ZIP to a writable folder of your choice. Do not copy someone
   else's generated profile folder. Close other running Basalt instances.
2. Run Setup.cmd. It looks for existing extracted Basalt Ampere Windows x64 releases
   on local drives and in common folders. If none are found, select the engine folder
   in the dialog. If several are found, choose one. The folder must contain bin/basalt.exe,
   serve and docs. Supply the actual release tag if the folder was renamed.
3. Setup copies the engine runtime (not model files) into the portable profile.
   Existing models and compatible configs are referenced/imported where found.
4. Desktop opens automatically in This PC mode. Select a model if needed and press
   Start the engine inside Desktop. Launch Basalt-Ampere.exe directly thereafter.

Windows x64, NVIDIA SM 8.6 (e.g. RTX 30 series and compatible RTX A-series), driver
R580 or newer, and a compatible local Basalt-Ampere Windows x64 engine are required.
Not every Ampere GPU has SM 8.6 (e.g. A100 is SM 8.0); those GPUs are not supported
by this build. The setup automatically detects available SM 8.6 cards. It selects
one card on single-GPU PCs or at most two on multi-GPU PCs; known RTX 30 series
are ordered by performance class, other SM 8.6 cards by VRAM. GPU selection in
imported config can be overridden; performance/peer support depends on hardware.
If no config can be imported, select the local model pack and configure GPU(s) in
Desktop. Existing Hub, model packs and official Desktop are not modified.

## Optional first-launch arguments

    Setup.cmd -LocalEnginePath "D:\Apps\basalt-v0.11.0-ampere.2-windows-x64"
    Setup.cmd -LocalEnginePath "D:\Apps\MyEngine" -EngineTag v0.11.0-ampere.2
    Setup.cmd -GpuIndices "1,0"
    Setup.cmd -GpuIndices "0"
    Setup.cmd -ConfigPath "D:\Models\basalt_config.json"
    Setup.cmd -Hub "D:\Basalt-Hub"

If the copied Python environment cannot be used, setup tries uv with local cache.
If needed, install uv and run Setup.cmd -AllowDependencyDownload to allow downloading
Python dependencies; no GitHub account is required for the local engine.

The portable profile lives beside the EXE (profile/manager, profile/chats). To
distribute the app, share the untouched ZIP, not the profile — each user runs
setup on their own computer. Internal services listen only on loopback, ports
17444 and 18082; no manual pairing. Official upstream Desktop auto-updates
are disabled in this portable build to avoid replacing Ampere with Blackwell.
New network engine downloads from the Engine page retain provenance checks,
which may require GitHub CLI. For offline use import a trusted local release.
The source patches and license notices are included. This is an unsigned
community build, not an official release.
