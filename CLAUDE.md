# Anime Combo Quest

## Testing

Keep it short. Checking a change should take a few minutes, never an hour.

- Run only the tests that cover what you changed, once: `lune run tests/run <file or folder>`. After a fix, run only the test that failed.
- Don't run the whole suite (`scripts/check.sh`, 10 to 20 minutes) unless asked. GitHub runs it on every push.
- Run `selene src` and the type check after changing code; they take seconds.
- Preview pictures: one run for what changed on screen. Don't photograph every device, side and skin again after each fix.
- `tools/perf_report` and `tools/sim_matrix`: only for changes to art size, performance or balance, and with 3,000 battles at most.
- If checking would take more than about 10 minutes, stop, say what is left untested, and let the user decide.
