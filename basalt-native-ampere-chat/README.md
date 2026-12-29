# Basalt Ampere native Claude chat (experimental)

The native GPUI chat is a separate view inside Basalt Desktop. It uses the official
Claude Agent SDK and its bundled original Claude Code CLI, with the original
system-prompt and tools presets, against the local Basalt Messages API. It is not
a copy of the proprietary Claude Code interface or a custom agent implementation.

- First installation is opt-in. The official SDK and optional DeepSeek runtime
  download into the portable profile; no GitHub account or GitHub CLI is required.
- The normal Basalt chat and Ampere engine remain unchanged.
- Choose a local project and load the engine, then select Claude agent in the top
  bar. The session has an independent chat transcript and streamed Markdown.
- Default permissions follow Claude Code. Auto edits and full bypass are explicit
  session-scoped choices. Automatic mode is NOT an OS sandbox and does not
  automatically elevate privileges. Closing the session kills its process tree.
- Web MCP uses the existing enabled marker and public HTTPS/search helper. It
  does not use a personal browser session. Native Claude WebSearch/WebFetch are
  disabled so the agent uses Basalt's local web tools instead.
- DeepSeek Computer Use uses its official cua-mcp profile, not a second model.
  Manual CUA mode gates each computer-control program through an SDK pre-tool
  hook; auto mode allows them for the current session. This is not per-app
  native elicitation. Windows GUI operation needs verification on a real PC.
- Internal screenshots go to the agent; GUI previews currently show a text
  indicator. Separate Claude chat history is session-local in this first version.
- SDK startup diagnostics: profile/agent/claude/setup.log and agent-stderr.log.
