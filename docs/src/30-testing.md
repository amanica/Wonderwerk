# Testing

Many fast tests at the bottom, few slow ones at the top.

| Layer | What it checks | When it runs |
|---|---|---|
| Unit and module | one part, sound, button or rule at a time | `bin/test.sh`, on every change |
| Quests | each quest is fair: see [Campaigns](20-campaigns.md) | also `bin/test.sh` |
| Self-test | window, mouse, keys, sound and picture together, in one quest | `bin/play.sh --self-test`, after changes to the window |
| Package | the same self-test on the packaged game, in a container without Julia | `bin/test-package.sh`, before sharing a build |

- A new kind of part gets its own unit tests. The quest that introduces it then tests it together
  with the others, so no separate integration tests are needed for that.
- A quest takes milliseconds to check, because physics does not wait for the screen.
- Solutions live in the quest files, so a new quest is tested without writing a test.
- The container is Debian 12 with a virtual screen. It is not part of the fast tests, because
  packaging takes a minute and podman is needed.
