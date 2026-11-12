# Contract fixtures (mobile)

Mobile copies of the API contract JSON live in `test/fixtures/contract/`.
The source of truth is `nadara_core/tests/fixtures/contract/`.

## Sync from core

```powershell
.\scripts\sync_contract_fixtures.ps1 -CoreRepoPath "C:\Users\omar\Desktop\nadara_core"
```

This copies every contract fixture from core, then verifies SHA-256
(`MATCH`/`DIFF`). Do not hand-edit mobile copies unless you also update core.
