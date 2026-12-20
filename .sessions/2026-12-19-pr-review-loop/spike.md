# S3 spike — steps for the user

Each review run costs money. Expect about four runs (steps 4–7).

## Set up

1. Create a new **private** GitHub repository, for example `review-spike`, with a README so
   it has a `main` branch.
2. Copy `plugin/template/.github/workflows/review.yml` from branch
   `claude/eloquent-hopper-0ifgug` to `.github/workflows/review.yml` on `main`. Commit it.
3. Install the Claude GitHub App on the repository
   (https://github.com/apps/claude/installations/select_target).
   **Do not add the secret yet.**

## Runs

4. **No secret (A4).** Open a pull request that adds any small file.
   Expect: the `review` run ends green, the `gate` step shows the notice "no review", and
   no comment appears. Close the pull request.
5. **Add the secret.** Settings → Secrets and variables → Actions: add
   `ANTHROPIC_API_KEY` (or `CLAUDE_CODE_OAUTH_TOKEN`). Note which one.
6. **Draft (A4).** Open a **draft** pull request. Expect: no run, or a skipped job.
7. **The review (A3).** On a new branch, add a file with a planted bug, for example
   `calc.js`:

   ```js
   // Returns the average of the numbers in the list.
   export function average(xs) {
     let sum = 0;
     for (let i = 1; i < xs.length; i++) sum += xs[i];
     return sum / xs.length;
   }
   ```

   Open a normal (not draft) pull request. Then tell me:
   - whether inline comments appeared on the lines, and a summary comment;
   - from the run log: the model and effort it ran with (search for `fable` and
     `effort`), and any error about `--effort` or an empty auth input;
   - the run's duration, and the cost if your console shows it.
8. **The final review (A5, F23).** On that pull request:
   - comment `please review` → expect no review;
   - comment `/final-review` → expect one more review;
   - comment `/final-review` again → expect the gate's "already asked" notice.
   If you can, also have a Claude session post `/final-review` on a fresh pull request,
   and tell me whether it started a review (the comment's author association).
9. **The App's rights.** Settings → GitHub Apps → Claude → the permissions it holds (for
   example "Contents: read and write"). Tell me what it lists.

Paste what you see for each step, or the run links. I write it into `log.md` and fix
`review.yml` from it.
