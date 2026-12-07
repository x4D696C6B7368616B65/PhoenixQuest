# PhoenixQuest 0.44.259 renderer review

This is source and build/test material, not an installable renderer. There is
no DLL, installer ZIP, or private audio in this commit. Regular PhoenixQuest
can run without the optional native renderer. Model highlighting requires the
matching separately approved PhoenixQuestGlow plugin and stock HeadsUp.
Do not replace HeadsUp.dll. The code is passive and never targets, talks,
trades or takes a warp automatically.

The patch adds a separate plug-in to GPL HeadsUp sources pinned at
[aec23099](https://github.com/Subligar/headsup/tree/aec23099e29a5a1b86e0d8fdb319ea37110eebb5).
It does not edit or replace the stock HeadsUp plugin. The upstream license is
included. Apply the patch in a clean copy. Use Zig 0.13.0 and
[Ashita SDK 4171c74](https://github.com/AshitaXI/Ashita-v4beta/tree/4171c74c8ddb2ca2a31654f199e6c1cee40d7256/plugins/sdk);
in a private SDK build copy, change the two Registry.h REG_DWORD locals
from auto to DWORD for the Clang cross-build. Then set PQ_ASHITA_SDK and
PQ_ZIG and run bash build.sh /path/to/patched-source.

Gold: first five eligible Jeuno quest starts. Blue: eligible pinned next
turn-in. Mint: free Windurst district warp. Aqua: positively ready OP or
Whitegate service only. Missing evidence does not imply an unlock. In the
travel journal, a standard city teleporter menu offering Ronfaure suppresses
the redundant unlock recommendation without inventing a historical supply run.

Tests: LuaJIT 2.0 and 2.1 via `python renderer-review/check.py` with lupa,
plus the native batch decoder check (build it against the added headers).
The 0.9 outer-outline approach was verified on the Deck before adding these
categories; new .259 quest and service coverage is offline-tested only.
