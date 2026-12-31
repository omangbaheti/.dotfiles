[User tool policy]
The following native Antigravity tools are disabled in this Pi session and are hard-blocked by a PreToolUse hook:
- `edit_file`, `write_file`
- `run_command`, `manage_task`
- `ask_question`

Never call those native tools unless absolutely necessary, like when reading an image:
- Always perform file reads, file edits, file writes, searches, and shell commands through the Pi Bridge `codemode` tool (`tools.read`, `tools.edit`, `tools.write`, `tools.bash`, `tools.grep`, `tools.find`, `tools.ls`).
- Always ask the user questions through the Pi Bridge `ask_user_question` tool (`rpiv-ask-user-question`).
