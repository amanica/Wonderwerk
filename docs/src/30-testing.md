# Testing

Many fast tests at the bottom, few slow ones at the top.

| Layer | What it checks | When it runs |
|---|---|---|
| Physics | the engine alone, in simple scenes that theory can predict | `bin/test.sh`, on every change |
| Unit and module | one part, sound, button or rule at a time | `bin/test.sh`, on every change |
| Puzzles | each puzzle is fair: see [Adventures](20-adventures.md) | also `bin/test.sh` |
| Self-test | window, mouse, keys, sound and picture together, in one puzzle | `bin/play.sh --self-test`, after changes to the window |
| Package | the same self-test on the packaged game, in a container without Julia | `bin/test-package.sh`, before sharing a build |

- Every test is written as `#given`, `#when`, `#then`. A test that follows a player through several
  steps repeats `#when` and `#then`.
- A new kind of part gets its own unit tests. The puzzle that introduces it then tests it together
  with the others, so no separate integration tests are needed for that.
- A puzzle takes milliseconds to check, because physics does not wait for the screen. The time grows with
  the number of parts in a solution, since each is tried a little out of place on its own: about
  0.35 seconds for 10 parts and 1.4 for 40. If that becomes too slow, check puzzles on several
  processor cores, or skip those that have not changed since they last passed.
- `bin/test.sh` remembers when the tests fail, and until they pass again `bin/hooks/pre-commit` refuses
  to commit (`git commit --no-verify` commits anyway). The first run of `bin/test.sh` makes git use
  that hook, unless git already has another hooks folder.
- Solutions live in the puzzle files, so a new puzzle is tested without writing a test.
- The tests warn, without failing, when a puzzle is rated clearly easier than the one before it; see
  [Adventures](20-adventures.md#Keeping-the-puzzles-in-order).
- The container is Debian 12 with a virtual screen. It is not part of the fast tests, because
  packaging takes a minute and podman is needed.
