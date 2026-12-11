# Rules for AI agents

The source of this file is `CLAUDE.md` in the AbyssusLib repository. Each
repository that depends on AbyssusLib has a copy, which the workflow
`.github/workflows/sync-rules.yml` of that repository updates automatically.
Change the rules only in AbyssusLib; do not change a copy.

## 1. Build only when the user asks

Build only when the user asks for a build explicitly, and never in any other
case. This includes local builds, compile tests and runs of a build workflow.
The build workflows start only by hand (`workflow_dispatch`); do not add a
trigger that starts a build automatically.

Exception: when a build that the user asked for fails, fix the cause and start
the build again yourself, without asking. Do this only while the user has not
added a request or interrupted the work since the failed build. If the user
added a request or interrupted, ask before the next build.

## 2. AbyssusLib is its own mod

AbyssusLib must not be included into any other mod. It is its own, independent
mod with its own DLL and its own build.

- A different mod has only a copy of `include/Abyssus/API.h` (in
  `src/Abyssus/API.h`). The header finds `AbyssusLib.dll` when the game runs;
  nothing is linked.
- Do not change that copy by hand. Its line `// From AbyssusLib x.y.z` tells
  its version; the build of the mod compares it with that version of
  AbyssusLib. The sync workflow (rule 3) replaces the copy with the file of
  the newest release tag of AbyssusLib.
- A mod uses the same CommonLibSSE-NG version (`lib/commonlibsse-ng`) and the
  same vcpkg baseline as the newest release of AbyssusLib. The sync workflow
  sets them. To change the CommonLibSSE-NG version, change it in AbyssusLib
  first and release a new version.
- Never add AbyssusLib (its source, its DLL or its repository) to the build,
  the package or the repository of a different mod: no submodule, no
  FetchContent, no package dependency.

## 3. This rules file

The `CLAUDE.md` of AbyssusLib is the source of these rules. They go to each
repository that depends on AbyssusLib automatically.

- A repository that depends on AbyssusLib has a copy of this file as
  `CLAUDE.md` and the workflow `.github/workflows/sync-rules.yml`. Each day
  that workflow runs `tools/sync-dependent.sh` of AbyssusLib, which copies
  this file, the header, the CommonLibSSE-NG version, the vcpkg baseline and
  the "My Other Mods" list (rule 4) into the repository. That workflow does
  not build.
- When you make a new repository that depends on AbyssusLib, or add the
  AbyssusLib header to a repository, add both files to it.
- Put a rule that is only for one repository between the lines
  `<!-- local-rules:start -->` and `<!-- local-rules:end -->` at the end of
  its `CLAUDE.md`. The sync keeps the text between these lines. Do not put
  these lines into the `CLAUDE.md` of AbyssusLib.

## 4. README

The README of each mod that depends on AbyssusLib has the section
`## My Other Mods`. It lists AbyssusLib and all other mods that depend on
AbyssusLib, each with its name as a link to its repository.

- The source of the list is the section "Mods that use AbyssusLib" of the
  README of AbyssusLib, between the lines `<!-- abyssus-mods:start -->` and
  `<!-- abyssus-mods:end -->`. The sync workflow copies it into each mod,
  between the same two lines.
- When you make a new mod that depends on AbyssusLib, add its line to that
  list in AbyssusLib, and add the section to the README of the new mod.
- Do not change the list in a mod by hand; change it in AbyssusLib.
- Each README uses this order of `##` sections. Leave out a section that has
  no content. Do not add other `##` sections; use `###` under one of them.
  1. `# <Name>`: one or two sentences about what the mod does for the player.
  2. `## Status`: the version, the state of each feature (rule 9) and the
     game versions that are tested. This is the only place for the status.
  3. `## Requirements`: game versions, SKSE, Address Library, AbyssusLib
     (needed or optional), other mods.
  4. `## Install`
  5. `## Use`: controls and what the player does. For AbyssusLib: the use
     from another plugin.
  6. `## Settings`: where the INI is, and each section in short.
  7. `## Compatibility`: mods that it works with, known conflicts.
  8. `## How it works`: technical details, each feature as `###`.
  9. `## Files of the mod` (rule 5)
  10. `## Test mode` (rule 10)
  11. `## Known problems`
  12. `## Plan`: first `### Planned` (planned features and phases), then
      `### Unplanned` (ideas that are not planned yet).
  13. `## Build`
  14. `## License`
  15. `## My Other Mods` (in AbyssusLib: `## Mods that use AbyssusLib`).
      Always the last section.
- Keep the README up to date in each push. It always shows the current state
  of the mod. A commit that changes what the mod does, its settings, its
  files or the state of a feature also changes the README.
- Planned features are only in `## Plan` of the README. Do not put them in a
  different file (for example `PLAN.md`).
- When the user asks what is left to do, tell the items of `### Planned` and
  `### Unplanned`.
- When a planned or unplanned feature is complete or discarded, remove it
  from `## Plan`. A complete feature goes into `## Status` and
  `## How it works`.

## 5. One folder for the files of a mod

A mod that depends on AbyssusLib keeps all its files (log, INI, data, cache)
in its own folder `Data/SKSE/Plugins/AbyssusLib/<mod>/`. Only the DLL (and its
PDB) stays in `Data/SKSE/Plugins`, because SKSE loads DLLs only from there.

- Get the folder only with `abyssus::ModFolder("<mod>")` of the header. Do not
  write the path in the code of the mod. `<mod>` is the name of the mod
  without spaces, the same as its DLL name.
- The package of a mod has only the DLL (and its PDB) in `SKSE/Plugins`.
  Do not put an INI, a data file or a different file of the mod into the
  package, and do not stage it from a `dist` folder. The mod makes these
  files itself in its folder when the game runs. With Mod Organizer 2 they
  then go to the overwrite folder, next to the log, where the player looks
  for them.
- Make each INI (settings, test scenarios, other default text) as
  AbyssusLib does it:
  1. Keep the default text as a file at the top level of the repository.
     Its line 2 is `; Config version: @VERSION@`.
  2. The CMake build puts the bytes of the file into the DLL
     (`file(READ ... HEX)`, then `generated/<name>.inc`), with
     `CMAKE_CONFIGURE_DEPENDS` on the file, and gives the version of the
     project to the code as a define.
  3. Copy `src/IniUpdate.h` and `src/IniUpdate.cpp` from AbyssusLib into the
     mod.
  4. When the mod loads its settings: if the file is not in the folder,
     write `iniupdate::WithVersion(default, version)`. If the file has a
     different version, add the new settings in place with
     `iniupdate::Update` and write it; the values of the player stay. Then
     read the file.
- Before you tell the user that a mod is complete, make sure that each file
  that the mod reads is made in its folder on the first launch.
- When a file of an older version of the mod is in a different place, copy it
  one time with `abyssus::AdoptOldFile(old, new)`.

## 6. Branches, commits and versions

Always work in the branch `Testing` of the repository: commit there, push
there and start builds from there. If the branch is not there, make it from
the default branch. Do not commit or push to `main` or to a different branch
unless the user asks for it. The user merges `Testing` into `main`.
- Do not put a link to a Claude chat, session or project thread in a commit
  message, a pull request, a comment, a file or a README.
- Each push that changes the DLL makes the version higher
  (`MAJOR.MINOR.PATCH`).
- The first lines of the log show the mod version, the game version and the
  AbyssusLib version, so that a log points to one commit.

## 7. Find the data before you guess

Before you write a form ID, an editor ID, a record field, a script or function
name, a quest stage, a cell name, a game address or an offset, find it in the
data that you have. Do not guess it. Do not ask the user for a test or a log
to get data that you can read.

Look in this order:

1. The repository: source, INI files, test scenarios, the README and logs in
   earlier commits.
2. The project files: the master files (`Skyrim.esm`, `Update.esm`,
   `Dawnguard.esm`, `HearthFires.esm`, `Dragonborn.esm`) and `SkyrimSE.exe`.
   Read records from a master file with a script that reads the plugin
   format. Read the code at an address with a disassembler.
3. The uploads of the user: mods, logs, saves.
4. `lib/commonlibsse-ng` for the IDs of game functions and the layout of game
   classes.
5. Web sources: UESP, the xEdit documentation, the CommonLibSSE-NG
   repository.

- Only when the data is not in these sources, ask the user, or add a log line
  or a test. Then tell the user which sources you looked in.
- Write where a value comes from in a comment next to it, for example
  `// Skyrim.esm, QUST 0x0002610C, stage 10`.
- When a value comes from a mod that is not in the project files, say so, and
  ask the user to upload that mod.

## 8. Read the log first, fix the cause

- When the user sends a log or a result file, read all of it before you
  change code.
- Find the cause with evidence: a log line, a record, the code. Then fix the
  cause. Do not add a second workaround on top of an earlier one.
- When you cannot find the cause, add log lines that show which possible
  cause is true. Tell the user what the next log must show.
- When the same problem stays after two fixes, stop. List what is known and
  what is not known, and ask the user.

## 9. Say only what is tested

- Use only these words for the state of a feature: "Not built", "Built, not
  tested", "Tested in the game" (mod version, game version), "Works".
- Do not say that a feature works when the user did not test it in the game
  and no test shows it.
- A task is complete when: the code is pushed, the version is higher
  (rule 6), the default INI text has each new setting with a comment, each
  file is made on the first launch (rule 5), and the README shows the
  current state of the mod (rule 4).

## 10. Test mode

Each mod has the test levels that apply to it:

1. Tests without the game: logic that does not need the game (file readers,
   searches, INI update, filters) is in source that a small test program
   runs on data from the master files. It runs only in a build (rule 1).
2. Test mode in the game: off by default (`[Test] bEnabled = false`). The
   runs are in `TestScenarios.ini`, which the DLL makes in its folder
   (rule 5). It starts at the main menu, makes its own saves with a prefix of
   the mod, and needs no input.
3. Fault and research tools: in a separate DLL or behind `[Debug]` settings
   that are off by default. Never in the normal behavior of the mod.
4. Training: only when the mod must find values. It writes the best values
   to a separate file. The user decides to copy them into the INI.

For a test mode in the game:

- Each run has a name, the parts of the mod that it tests (`area`), the
  expected result, a minimum of evidence and a time limit.
- The results are PASS, KEPT, WEAK, FAIL, SKIPPED, ERROR or CRASH, in
  `Tests/TestResults.csv` in the folder of the mod, with one log for each
  run. The first line has the versions (rule 6) and the plugin list.
- A run that passed is not done again while its key (scenario text, plugins,
  code version of its area) does not change. After a crash or a quit, the
  next start continues with the next run.
- Each run starts from the same state (game hour, actors near the player).
  Do not use god mode where a hostile effect must apply.
- With AbyssusLib, a note shows the progress and DONE. Without it, the log.
- Before you ask the user to test in the game, read the results that the
  test mode wrote.
