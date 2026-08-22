# Beta v1.0.1 hotfix

- DataStore reads and writes now wait for Roblox request budget instead of immediately entering the request queue.
- Studio autosave interval increased to 5 minutes.
- Studio skips backup DataStore reads/writes.
- Player-leave saves are forced, but budget-aware, so short play-test sessions are safer.
- Live servers retain backup saves.
