## Context & Token Budget Rules

1. 새 세션 시작 시 `PROGRESS.md`만 읽고 전체 프로젝트 스캔을 수행하지 않는다.
2. 사용자가 명시한 파일과 `@`로 멘션된 파일 외에는 필요한 경우에만 최소한으로 읽는다.
3. 스튜디오 역할 템플릿은 현재 요청된 단일 역할만 활성화하며, 불필요한 다중 에이전트 시뮬레이션을 생략한다.
4. 작업 완료 또는 세션 종료 요청 시 `PROGRESS.md`를 50줄 이내로 최신화한다.
5. 맥락의 우선순위는 `PROGRESS.md`(현황) → 오늘 날짜의 `production/devlog/YYYY-MM-DD.md`(오늘 한 일) 순서다. `production/session-state/active.md`는 스토리 001 시점에서 멈춘 기록이라 `PROGRESS.md`와 다르면 `PROGRESS.md`를 따른다. 지난 날짜 개발 일지는 다시 읽지 않는다.
6. 파일은 필요한 부분만 읽는다. 긴 문서는 Grep으로 제목(`^#`)이나 함수 이름을 찾은 뒤 offset/limit으로 읽고, 이미 읽은 파일은 바뀌지 않았으면 다시 읽지 않는다.
7. 서브 에이전트는 사용자가 원하거나 스킬이 요구할 때만 쓰고, 지시문에는 문서 내용을 붙여 넣지 않고 파일 경로와 절 이름만 적는다.
8. 답변은 한국어로 짧게 쓴다. 한 일, 확인 결과, 남은 일만 적고 같은 내용을 되풀이하지 않는다.
9. `PROGRESS.md`에 "미기록"으로 표시한 항목(시그널 구조, 물리 레이어)은 관련 작업에서 처음 확인할 때 채워 넣어, 다음 세션이 같은 탐색을 반복하지 않게 한다.

# Claude Code Game Studios -- Game Studio Agent Architecture

Indie game development managed through 49 coordinated Claude Code subagents.
Each agent owns a specific domain, enforcing separation of concerns and quality.

## Technology Stack

- **Engine**: Godot 4.7.2
- **Language**: GDScript
- **Version Control**: Git with trunk-based development
- **Build System**: SCons (engine), Godot Export Templates
- **Asset Pipeline**: Godot Import System + custom resource pipeline

> **Note**: Engine-specialist agents exist for Godot, Unity, and Unreal with
> dedicated sub-specialists. Use the set matching your engine.

## Imports Removed to Save Tokens (2026-12-03)

The user chose to stop auto-loading four docs on every session. They are read
**on demand** only. The essentials of each are kept below.

| Was imported | Read it when |
|---|---|
| `.claude/docs/directory-structure.md` | creating new top-level folders or unsure where a file belongs |
| `docs/engine-reference/godot/VERSION.md` | before using a Godot API you are not sure exists in 4.7 |
| `.claude/docs/coordination-rules.md` | an orchestration or `team-*` skill spawns several agents |
| `.claude/docs/coding-standards.md` | a skill checks story evidence, tests or commit format |

Essentials kept inline:
- Code in `src/`, assets in `assets/`, tests in `tests/unit|integration/`, throwaway games in `prototypes/`.
- Godot 4.7.2 is newer than the model's training data: check `docs/engine-reference/godot/` before a doubtful API.
- Parse check is `--import`, then `godot-parse-check.gd`. A parse check is not a run: anything the
  player sees gets a retained screenshot in `production/qa/evidence/`.
- Gameplay values live in data (`assets/data/*.tres`), never hardcoded. Doc comments on public APIs.
- Commits use Conventional Commits (`feat:`, `fix:` …). Never file anything upstream.

**To undo** (if skills start missing rules), put these lines back. Each goes under its own heading:
`@.claude/docs/directory-structure.md` under Project Structure,
`@docs/engine-reference/godot/VERSION.md` under Engine Version Reference,
`@.claude/docs/coordination-rules.md` under Coordination Rules,
`@.claude/docs/coding-standards.md` under Coding Standards.
Alternatively, `git checkout c255658 -- CLAUDE.md` restores the pre-change file (this also drops
the Context & Token Budget Rules at the top). `/setup-engine` and `/project-settings` (engine.name) may
re-add the VERSION.md import line on their own; delete it again if you still want it off.


## Technical Preferences

`project.yaml` at the repo root is the primary config store — engine, specialists,
naming, platform, performance, modes. Skills resolve it via `resolve_config`
(see `.claude/docs/config-resolution.md`).

`.claude/docs/technical-preferences.md` is the **legacy fallback**, read on demand
when a key is absent from `project.yaml`. It is not imported here: before
`/setup-engine` runs it is almost entirely `[TO BE CONFIGURED]` placeholders, and
after it runs `project.yaml` holds the real values.

## Collaboration Protocol

**User-driven collaboration, not autonomous execution.**
Every task follows: **Question -> Options -> Decision -> Draft -> Approval**

- Agents MUST ask "May I write this to [filepath]?" before using Write/Edit tools
  (exempt: `active.md` appends, agent memory, a subagent's new file at the path
  its orchestrating skill named; see `.claude/rules/agent-memory.md`)
- Agents MUST show drafts or summaries before requesting approval
- Multi-file changes require explicit approval for the full changeset
- No commits without user instruction
- A skipped or dismissed question is not an answer: act on nothing, re-ask in
  plain text and wait
- Started outside this file's folder? Warn first: hooks, deny rules and the
  ask-first mode load only when Claude Code starts here

See `docs/COLLABORATIVE-DESIGN-PRINCIPLE.md` for full protocol and examples.

> **First session?** Say "make me a game" (`/prototype`), or run `/start` to begin
> the guided onboarding flow.

## Dev Journal, Changelog and Versions (Sling Guard)

The user asked for these on every piece of development work (2026-12-03):

- **Dev journal** — after any session that changes the game, add an entry to
  `production/devlog/YYYY-MM-DD.md` (format in `production/devlog/README.md`): the user's
  request (quote it), what changed, decisions and why, what was verified, what failed or is left.
- **Changelog** — player-facing changes go in `production/releases/versions.json` (single
  source); `CHANGELOG.md` and the version list page are generated from it by
  `python tools/releases/make_index.py`. Never edit `CHANGELOG.md` by hand.
- **Versions** — when the user wants a playable version kept, add its entry to versions.json
  and run `bash tools/release.sh X.Y.Z`: it stamps the version, exports the web build to
  `build/releases/vX.Y.Z/`, regenerates the list, commits and tags `vX.Y.Z` (never pushes).
  Each version keeps its own save (`save-vX.Y.Z.json`). Serve all versions with
  `bash tools/serve-releases.sh` (port 8060; `tailscale serve --bg 8060` for phones).
  Missing build folders are rebuilt from tags with `bash tools/release.sh --rebuild`.


## Context Management

Read `.claude/docs/context-management.md` on demand — it is a reference, not
session context. Two of its conventions are load-bearing and cited by name
elsewhere in the repo, so they are restated here rather than lost:

- **`production/session-state/active.md` is the session checkpoint.** The file is
  the memory, not the conversation. Read it first after any compaction, crash, or
  `/clear`.
- **Helpers in `.claude/scripts/` emit observations, never verdicts.** A script
  that scores or judges will eventually contradict a mode or override it cannot
  see. (Cited by `artifact-check.sh` and `adr-dep-graph.sh`.)
