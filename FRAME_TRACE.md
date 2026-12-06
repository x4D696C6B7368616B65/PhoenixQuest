# Temporary frame timing

This build adds diagnostics for the remaining zoning hitch. It does not claim to fix that hitch.

1. Reload PhoenixQuest after installing.
2. Run `/pq frametrace start`.
3. Cross one area boundary where the hitch happens.
4. Run `/pq frametrace stop` and then `/pq frametrace report`.
5. Share the report screenshot.

The report separates packet handling, scan, rank refresh, save, and frame processing. Times are CPU milliseconds, not wall-clock delay or FPS. A slow disk or time blocked outside addon execution may be undercounted. Inclusive totals overlap; `self` excludes other measured nested calls.

Recording stops automatically after 120 seconds or 20,000 completed measured calls (already-running outer calls may finish afterward). Data is only transient totals/counts/maxima and packet IDs: no packet contents, names, inventory details, or chat. Reloading or starting again clears the previous run. Timing collection is disabled until explicitly started; disabled callbacks pass directly to their existing implementations.
