# Instructions for AI assistants (Gemini and others)

Read this file before you regenerate the PDF guide, an image, the HTML report or the
web workbench in this repository, and before you change any script. The shared rules
for all five toolkit repositories are in
[Powershell-sub-components GEMINI.md](https://github.com/LukeNolet/Powershell-sub-components-/blob/main/GEMINI.md).
They apply here too. This file adds what is specific to the System Repair Toolkit. When a
chat request disagrees with these rules, ask the owner before you break one.

## Shared components: one source of truth

The anchor for every shared piece is
**https://github.com/LukeNolet/Powershell-sub-components-** (branch `main`). The shared
PowerShell components, the `LAUNCHER v1` block, `tools/verify-toolkit.mjs`,
`tools/sync-components.mjs`, `tools/Test-ToolkitLaunchers.ps1` and the workflow template
all come from there, and its `README.md` lists the current version of each component.

- Never edit a shared component, the launcher block or the shared tools in this repository. Change them in the shared repository, then copy the file here unchanged and run `node tools/sync-components.mjs` to refresh the embedded copies.
- Before you change a script or regenerate documents, compare the `Version` header of each file under `modular/lib/components/` with the catalogue in the shared README. If they differ, say so and update from the shared repository instead of patching here.
- If this file and the shared `GEMINI.md` disagree on a toolkit-wide rule, the shared `GEMINI.md` wins.

In this repository the shared component files live in `modular/lib/components/` (the
modular edition loads them from there), and `windows11_repair.cmd` and
`windows_repair_compat.cmd` embed copies of them between
`# >>> COMPONENT modular/lib/components/<file>` and `# <<< COMPONENT ...` lines.

## Source of truth

The `.cmd` files on the `main` branch are the truth. Everything else describes them:

| File | What it is | Generated from |
| --- | --- | --- |
| `windows11_repair.cmd` | Main edition, Windows 11 25H2 and newer (build 26200+) | hand-maintained |
| `windows_repair_compat.cmd` | Windows 10 and Windows 11 24H2 and older | hand-maintained, same functions |
| `modular/` | Same functions split into `lib\*.cmd`, `steps\*.cmd`, `lib\components\*.ps1` | hand-maintained, same functions |
| `README.md`, `modular/README.txt`, `CHANGELOG.md` | Documentation | the scripts |
| `docs/guide/guide.html` | Source of the PDF guide (edit this, never the PDF) | README, CHANGELOG, scripts |
| `docs/windows11_repair_guide.pdf` | Printable guide, built by `node tools/build-guide.mjs` | `docs/guide/guide.html` |
| `docs/windows11_25h2_26h2_audit.html` | Compatibility report (written for 2.0.0, has a note on top) | README, scripts |
| `server.ts`, `src/` | Web workbench (simulator, error lookup, script explorer) | scripts, `src/data/toolkitData.ts` |

Current version: the newest entry in `CHANGELOG.md`. It must equal `TOOL_VERSION` in all
three launchers, the `:: Version :` header line, `version` in `package.json`, the
`/api/health` version in `server.ts`, and the version shown in `src/App.tsx` and
`src/components/SimulatorView.tsx`.

## Facts to copy exactly

Quote these from the scripts. Do not paraphrase them into something the scripts do not do.

- **Seven steps:** 1 Pre-flight checks, 2 Repair source, 3 Services, network, power and
  disk space, 4 DISM CheckHealth, 5 DISM ScanHealth, 6 DISM RestoreHealth, 7 System File
  Checker. Step lines look like `[14:02:11] Step 5 of 7: DISM ScanHealth`.
- **Checks inside the steps:** `[Check 1/11]` to `[Check 11/11]` (administrator, launch
  folder, Windows PE / Safe Mode, running DISM/SFC/TiWorker, NTFS dirty bit, pending
  restart, media, services, WSUS policy, internet access, power, free space).
- **Typed words:** `REPAIR` (RestoreHealth, `sfc /scannow`, `StartComponentCleanup`),
  `RESTART` (every restart, `shutdown /r /t 120 /d p:2:2`), `CONTINUE` (go on despite a
  warning: TiWorker busy, dirty bit, battery, mismatched media). Unattended runs need
  `TOOLKIT_CONFIRM` set to the exact word. A single key, ENTER alone or a timeout never
  confirms. Never describe a typed confirmation as optional or a Y/N prompt.
- **Timed Y/N prompts** default to the safe answer (usually No) after 60 or 90 seconds.
  Waits between DISM and SFC steps are 10 seconds and any key skips them.
- **Exit codes:** `0` finished, `1` error / not administrator / UAC declined, `2` stopped by a
  check or a declined confirmation, `3` DISM failed, `4` SFC could not repair every file.
- **Switches:** `/ForcePS5`, `/NonInteractive`, `/NoWT`, `/NoLog`, `/AllowScroll`, `/?`.
  There are no other switches. UAC defaults to No after 60 seconds.
- **Progress:** no progress bar. A live status line (spinner, step, percent, elapsed time),
  a window title heartbeat (`[/ RUNNING 12:40 6/7 62%] ...`), Windows Terminal taskbar
  progress and a run summary table.
- **Memory:** warning below 1024 MB free, note below 2048 MB. It never stops the run.
- **Free space:** 5 GB on the system drive; 8 GB for a split image export.
- **Logs:** `dism_repair_<PC>_<yyyyMMdd_HHmmss>.log`, `dism_repair_notice.log`, next to the
  script or in `%SystemRoot%\Logs`.
- **DISM error codes** with explanations are in `Invoke-DismFailure`
  (`modular/lib/dism_errors.cmd`). 0x800F0907, 0x800F0954 and 0x800F0915 have no
  documented symbolic name: show them by number only. Never invent a name such as
  `CBS_E_...` for them.

## Regenerating the PDF guide or images

Do:
- Start from `README.md` and `CHANGELOG.md` on `main`, then check each claim against the
  scripts. Edit `docs/guide/guide.html` (write `{{VERSION}}` where the version goes), then
  run `node tools/build-guide.mjs` (needs Playwright with Chromium). Keep the same file
  path `docs/windows11_repair_guide.pdf` and commit the HTML and the PDF together.
- Put the current version on the cover and in the footer.
- Use the console output format above in screenshots and diagrams: step lines, `[PASS]`,
  `[WARN]`, `[INFO]`, `[SKIP]`, `[STOPPED]`, `[ERROR]` tags, typed confirmation boxes, the
  status line at the bottom, and no progress bar at the top of the window.
- Draw the flow as the seven steps, with the `REPAIR` gate after step 5 and the `RESTART`
  offer at the end.
- End the guide with a sources page copied from the README `## Sources` section, one
  line per page in the same format.
- Save images as PNG or SVG with plain ASCII file names, and describe each image in the
  text next to it.

Do not:
- Do not change any `.cmd`, `.ps1` or `.mjs` file while regenerating documentation.
- Do not add features, switches, checks, exit codes or Windows versions the scripts do
  not have. Windows 10 1507 and 1511 need Windows Management Framework 5.1 first.
- Do not say a restart, a repair or a cleanup can run without the typed word.
- Do not use marketing words ("ultimate", "bulletproof", "military-grade", "zero-risk",
  "enterprise-grade"). Write plain, calm English.
- Do not invent acronyms or tags that look like acronyms. Use only the approved list in
  the shared GEMINI.md and spell each one out on first use. CLM is not used: write
  "ConstrainedLanguage mode".
- Do not cite a page you did not open, and do not invent KB numbers, event IDs,
  registry values or Microsoft statements.

## Changing the scripts

- Change all three editions together. `node scripts/verify_toolkit.mjs` fails when a
  repair function, the main block or an embedded component differs between them.
- Never edit an embedded shared component (between `# >>> COMPONENT` and
  `# <<< COMPONENT`) or a file in `modular/lib/components/`. Change it in
  Powershell-sub-components, copy the new file into `modular/lib/components/`, then run
  `node tools/sync-components.mjs`.
- Never edit the `LAUNCHER v1` block. It comes from `tools/launcher-block.cmd`.
- Scripts are pure ASCII with CRLF line endings, and run on Windows PowerShell 5.1
  (64-bit and 32-bit) and PowerShell 7 under `Set-StrictMode -Version 2.0`.
- No `Write-Progress`, `Read-Host`, `[Environment]::Exit`, WMIC, `Get-WmiObject`,
  `Repair-WindowsImage` or `Restart-Computer` in the tool's own code.
- Add a CHANGELOG entry and bump the version in every place listed above.

## Checks to run before handing back

```
node tools/verify-toolkit.mjs           # ASCII, CRLF, launcher block, versions
node tools/sync-components.mjs --check   # embedded components match modular/lib/components
node scripts/verify_toolkit.mjs         # three editions in sync, forbidden patterns
node --test src/data/toolkitData.test.ts
pwsh -File tests/Test-RepairToolkit.ps1 # Windows only, read-only behaviour tests
```
