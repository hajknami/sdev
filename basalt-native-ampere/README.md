# Basalt Desktop Ampere — Windows x64, native portable build

Based on the MIT-licensed Basalt Desktop v0.1.2 (a1b2a130069a61c42b9f7fa9da4bca769878e4a1).
The actual GPUI desktop executable embeds the Ampere Manager and the Agent. Its
built-in This PC mode automatically starts the Manager and pairs the local device.
No manual server connection, pairing code, GitHub login, compiler or external Manager.

1. Extract the entire archive into a new writable directory, for example E:\Basalt-Native-Ampere.
2. Close the old Basalt Hub/Desktop and the previous external Manager.
3. Run Setup.cmd once. It imports your existing Ampere runtime and config, then opens Desktop.
4. Later launch Basalt-Ampere.exe directly. Choose your folder, model and Start the engine in the app.
   If a pairing screen shows up, select This PC, not LAN or SSH.

The new profile is stored in the portable folder (profile/manager, profile/chats).
Existing Hub, models and official Desktop are not modified; models are referenced in place.
Uses RTX 3080 as primary and RTX 3060 as peer when an existing compatible config is imported.
If no config can be imported, select the existing pack and configure both GPUs in Desktop.
Setup imports E:\basalt-v0.11.0-ampere.2-windows-x64 by default; override with
Setup.cmd -LocalEnginePath "E:\path\basalt-v0.11.0-ampere.2-windows-x64".
If the Python environment cannot be used, setup tries uv sync offline; may require
a normal uv sync in the copied engine directory if the local cache is incomplete.
Local ports are 17444 and 18082; no LAN API. Desktop owns the lifecycle of the local Manager.
New network engine downloads still require upstream provenance checks; the existing
local engine does not require GitHub auth. Official Desktop auto-updates are disabled
for this portable Ampere build so they cannot replace it with a Blackwell build.
The source patches are included; do not install this unsigned build over the original.
