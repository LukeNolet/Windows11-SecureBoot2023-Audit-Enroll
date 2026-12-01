# Instructions for AI assistants (Gemini and others)

Read this file, and the toolkit-wide rules in
[Powershell-sub-components GEMINI.md](https://github.com/LukeNolet/Powershell-sub-components-/blob/main/GEMINI.md),
before you change anything here or regenerate any document, image or web app page.
When a chat request disagrees with these rules, ask the owner first.

## Shared components: one source of truth

The anchor for every shared piece is
**https://github.com/LukeNolet/Powershell-sub-components-** (branch `main`). The shared
PowerShell components, the `LAUNCHER v1` block, `tools/verify-toolkit.mjs`,
`tools/sync-components.mjs`, `tools/Test-ToolkitLaunchers.ps1` and the workflow template
all come from there, and its `README.md` lists the current version of each component.

- Never edit a shared component, the launcher block or the shared tools in this
  repository. Change them in the shared repository, then copy the file here unchanged
  and run `node tools/sync-components.mjs` to refresh the embedded copies.
- Before you change a script or regenerate documents, compare the `Version` header of
  each file under `components/shared/` with the catalogue in the shared README. If they
  differ, say so and update from the shared repository instead of patching here.
- If this file and the shared `GEMINI.md` disagree on a toolkit-wide rule, the shared
  `GEMINI.md` wins.

## What this repository is

Read-only checks and a guided installer for the Microsoft Secure Boot 2023
certificates on Windows 10 and Windows 11. The repository files on `main` are the
source of truth. Anything in a web app, an AI Studio project or a chat is a copy.

| File (repository root unless shown) | What it does | Changes the PC? |
| --- | --- | --- |
| `Check-SecureBoot2023.cmd` | Audit, Windows 11 25H2 and newer (build 26200+) | No |
| `Check-SecureBoot2023-Compat.cmd` | Audit, Windows 10 and Windows 11 24H2 and older | No |
| `Update-SecureBoot.cmd` | Enrollment, Windows 11 25H2 and newer | Yes, after the operator types `APPLY` (and `SUSPEND` when BitLocker is on) |
| `Update-SecureBoot-Compat.cmd` | Enrollment, Windows 10 and Windows 11 24H2 and older | Yes, after the operator types `APPLY` (and `SUSPEND` when BitLocker is on) |
| `legacy-bios\Check-LegacyBios-UefiReadiness.cmd` | Legacy BIOS (CSM) to UEFI readiness, runs `mbr2gpt /validate` only | No |
| `components\*.ps1` | The PowerShell source embedded into the `.cmd` files | |
| `components\shared\*.ps1` | Verbatim copies of shared toolkit components | |
| `src\`, `server.ts`, `index.html` | React/Vite viewer and simulator app | |

The main and compat scripts are separate files on purpose: older Windows builds need
different fallbacks. Do not merge them into one file.

## How the code is built

- Each `.cmd` is a batch launcher (the shared `LAUNCHER v1` block, never edited here),
  then `#===PS1_START===`, then the PowerShell payload.
- The payload is made of component files pasted between
  `# >>> COMPONENT components/<file>.ps1` and `# <<< COMPONENT components/<file>.ps1`
  lines. Edit only `components\*.ps1`, then run `node tools/sync-components.mjs`.
  Never edit code between the markers inside a `.cmd`; CI fails when they differ.
- Never edit `components\shared\`. Those files change only in the
  Powershell-sub-components repository, then are copied here unchanged.
- Functions in this repository use the `Sb` noun prefix (`Get-SbOsInfo`) or `Lb` for the
  Legacy BIOS check. Do not use the `Toolkit` prefix here.
- Windows PowerShell 5.1 only (`TOOL_PS5_ONLY=1`), `Set-StrictMode -Version 2.0`,
  7-bit ASCII, CRLF line endings.

## Facts that must stay exactly as they are

- Track boundary: build 26200. Wrong track exits `11` and names the right script.
- Typed confirmation words, all through `Read-ToolkitTypedConfirmation`: `APPLY` before
  any change; `SUSPEND` after it when BitLocker must be suspended; `CONTINUE` to go on
  despite battery power, an unknown power source or an unknown BitLocker state. Nothing
  is changed before `APPLY`. Do not replace them with Y/N or make them optional.
- Enrollment values: Mode 1 `0x5944`, Mode 2 `0x0040`. The scripts never set the
  revocation bits `0x0002`, `0x0080`, `0x0200`, `0x0400`.
- BitLocker suspension choice: 2 restarts (recommended, resumes on its own) or until
  re-enabled.
- Free memory warning: below 256 MB free, 512 MB recommended. It warns only.
- Exit codes: copy the table in `README.md`. Do not add or renumber codes.
- Legacy BIOS: the audit and update scripts exit `3` and point to the Legacy BIOS check.
  That check never converts the disk.
- Certificate names and expiry months: copy the table in `README.md`. The 2011
  certificates expired in June and October 2026; write "expired", not "will expire".

## Regenerating the web app, PDFs or images

Do:
- Take every switch, exit code, file path, version and prompt word from the files on
  `main`. The version is the newest `CHANGELOG.md` entry; it must equal `TOOL_VERSION`
  in all five `.cmd` files and `version` in `package.json`.
- Show script paths as they are now: the four main scripts in the root, the Legacy BIOS
  check in `legacy-bios\`. There is no `scripts\` folder any more.
- Show the running indicator as it is: step lines, a window title such as
  `[/ RUNNING 00:12 48%] Secure Boot 2023 audit`, and `WAITING FOR INPUT` at prompts.
  There is no progress bar at the top of the window.
- Link every Windows behaviour claim to a page in the `## Sources` list in `README.md`,
  using the same format. Add a new page there only after you have opened it.
- Run `npm test` and `npm run lint` after changing `src\`.

Do not:
- Do not invent registry values, event IDs, KB numbers, certificate names or Microsoft
  statements.
- Do not invent acronyms. Use only the approved list in the shared GEMINI.md and spell
  each out on first use. Write "third-party", not "3P"; "Option ROM", not "OptROM";
  "antivirus", not "AV/EDR".
- Do not change any `.cmd` or `.ps1` file while regenerating documentation.
- Do not add hashed copies of the scripts under `public\`. Link to the real files.
- Do not use hype words ("ultimate", "bulletproof", "zero-risk").

## Checks before you hand back work

```
node tools/sync-components.mjs --check
node tools/verify-toolkit.mjs
npm test
npm run lint
pwsh -File tools/Test-ToolkitLaunchers.ps1     # Windows only
pwsh -File tests/Invoke-PesterTests.ps1        # Pester unit tests; add tests for every new function
```
