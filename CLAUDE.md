# CLAUDE.md

本專案的助手指南統一寫在 `AGENTS.md`（跨工具的共同檔名）。**規則請改 `AGENTS.md`，不要寫在這裡** —— 這個檔只放 Claude Code 專屬的東西。

@AGENTS.md

## Claude Code 專屬

- `.claude/settings.json` 有一個 PostToolUse hook（`.claude/hooks/lua-restart-reminder.sh`）：改了 `.lua` 會提醒「要重啟服務才會生效」與該跑的回歸。
  看到這則提醒照做，不要當雜訊略過。
- 同一個檔也有權限白名單（`git`、`rime-test.ps1`、鼠鬚管 `--reload` 等）與 `git push --force` 的拒絕規則。
