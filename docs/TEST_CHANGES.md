# Test behaviour changes

| test | old behaviour | new behaviour | prompt |
|---|---|---|---|
| `chat_error_api_test` (FEATURE_LOCKED / FEATURE_LIMIT / 429 / 5xx / network) | Expected lock/limit pane to replace the message list; failed-send row was a tight `Row` | Lock/limit pane keeps prior bubbles visible; failed-send actions use `Wrap` so the bubble does not overflow | 44 (optimistic send / typing) — app bug fixed in 46B; tests unchanged |
| `delete_account_dialog_test` success path | Harness omitted `CareCourseProvider` after care-course landed | Test harness supplies `CareCourseProvider` (and related providers) so the real delete dialog can run | 43B — **(c) test harness bug** |
| `prompt45_english_real_screens_guard_test` REAL HomeScreen / ProfileScreen EN | Harness omitted `AvatarProvider` after profile header avatar | Test harness supplies `AvatarProvider` | 40 — **(c) test harness bug** |
