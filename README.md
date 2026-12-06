# Git OODA Loop & 5W1H Sandbox: Step-by-Step Walkthrough Guide

This field manual walks through all **6 tactical drills** created by `setup_git_ooda_sandbox.sh`. Every drill follows the exact two-layer discipline:

1. **5W1H Strategic Context** (Understanding *why* and *where* state mutates before touching the keyboard).
2. **Boyd’s OODA Loop** (*Observe $\rightarrow$ Orient $\rightarrow$ Decide $\rightarrow$ Act*) with exact commands, expected outputs, and verification checks.

---

## Prerequisites & Sandbox Entry

Navigate into your generated workspace:

```bash
cd git-ooda-sandbox/workspace
```

Verify your environment baseline:

```bash
git branch -a
```

**Expected Output:**

```text
  feat/messy-auth-cleanup
  feat/vip-tier
* main
  rescue/lost-work
  remotes/origin/HEAD -> origin/main
  remotes/origin/main
```

---

## Drill 1: Triage Dirty Working Tree & Staging Index (Beginner)

### 1. 5W1H Strategic Context

* **What:** Separate intentional configuration changes from accidental scratch edits across the Staging Index and Working Directory.
* **Why:** Blindly running `git add . && git commit` pollutes commit history with debug logs and temporary files.
* **When:** Before creating any commit when multiple files have been touched.
* **Where:** `Working Directory` and `Staging Index` (no commits are created or altered).
* **Who:** Individual developer on local `main`.
* **How:** Inspect diff layers independently (`--staged` vs. unstaged), unstage unwanted changes, and restore tracked files cleanly.

### 2. OODA Execution

#### **Observe**

Inspect both the tree summary and exact line-level diffs:

```bash
git status
git diff --staged
git diff
```

**What you see:**

* `config/settings.yaml` is green (staged in Index) with `log_level: DEBUG`.
* `src/app.py` is red (modified in Working Directory) with `# Experimental local scratchpad`.
* `scratch_notes.tmp` is red (untracked).

#### **Orient**

* `config/settings.yaml` should not be committed yet, so it needs to move from the **Staging Index** back to the **Working Directory** without losing disk edits.
* `src/app.py` contains throwaway debug text that should be reverted to `HEAD`.
* `scratch_notes.tmp` is an untracked artifact that needs removal.

#### **Decide**

1. Use `git restore --staged` on `config/settings.yaml`.
2. Use `git restore` on `src/app.py`.
3. Remove `scratch_notes.tmp` (or inspect with `git clean -n` first).

#### **Act**

```bash
# 1. Move config/settings.yaml out of Staging Index back to Working Directory
git restore --staged config/settings.yaml

# 2. Discard experimental edits in src/app.py (restores from HEAD)
git restore src/app.py

# 3. Preview and remove untracked scratch file
git clean -n
git clean -f
```

#### **Verify & Clean Up**

Confirm `config/settings.yaml` is now unstaged, then restore it as well so your tree is 100% clean for Drill 2:

```bash
git status
git restore config/settings.yaml
git status
```

**Expected Output:**

```text
On branch main
Your branch is up to date with 'origin/main'.

nothing to commit, working tree clean
```

---

## Drill 2: Resolve a 3-Way Rebase Conflict (Intermediate)

### 1. 5W1H Strategic Context

* **What:** Replay a feature branch (`feat/vip-tier`) onto the latest `main` branch and resolve overlapping edits in `config/settings.yaml`.
* **Why:** Replaying feature commits onto `main` creates a clean, linear history and catches integration conflicts before opening a Pull Request.
* **When:** Syncing a local feature branch with upstream `main`.
* **Where:** `Local Repo` commit graph + `Working Directory` conflict markers.
* **Who:** Feature branch author (`feat/vip-tier` has not been pushed/shared yet).
* **How:** Rebase onto `main`, read `diff3` three-way conflict blocks, merge both intents, and continue the rebase.

### 2. OODA Execution

#### **Observe**

Switch to `feat/vip-tier` and visualize how it diverged from `main`:

```bash
git switch feat/vip-tier
git log --oneline --graph --all -n 6
```

**What you see:** `feat/vip-tier` branched off `v1.0.0`, while `main` advanced with commit `fix(config): tighten production timeout and enable strict mode`.

#### **Orient**

Both branches edited `config/settings.yaml`. Because the sandbox enabled `merge.conflictstyle = diff3`, Git will show you **three** sections during a conflict:

1. `<<<<<<< HEAD`: What is currently on `main` (the base being rebased onto).
2. `||||||| parent`: What the file looked like at the common ancestor (`v1.0.0`).
3. `=======` to `>>>>>>>`: What `feat/vip-tier` is trying to introduce.

#### **Decide**

Initiate `git rebase main`, preserve production safety settings (`environment: production`, `timeout_seconds: 15`, `strict_mode: true`) while keeping the new `vip_multiplier: 0.70` parameter, and complete the rebase.

#### **Act**

```bash
git rebase main
```

Git pauses with:

```text
CONFLICT (content): Merge conflict in config/settings.yaml
error: could not apply ... feat(config): add vip tier multiplier and increase timeouts
```

Inspect the conflict markers:

```bash
cat config/settings.yaml
```

**Expected File Content:**

```yaml
<<<<<<< HEAD
environment: production
timeout_seconds: 15
max_retries: 2
strict_mode: true
||||||| parent of ...
environment: production
timeout_seconds: 30
max_retries: 3
=======
environment: staging
timeout_seconds: 60
max_retries: 5
vip_multiplier: 0.70
>>>>>>> feat(config): add vip tier multiplier and increase timeouts
```

Resolve the file cleanly so both production limits and the new VIP key exist:

```bash
cat << 'EOF' > config/settings.yaml
environment: production
timeout_seconds: 15
max_retries: 2
strict_mode: true
vip_multiplier: 0.70
EOF

git add config/settings.yaml
git rebase --continue
```

*(If an editor opens for the commit message, save and exit `:wq` or `Ctrl+X`.)*

#### **Verify**

```bash
git log --oneline --graph -n 4
```

`feat/vip-tier` now sits cleanly on top of `main` with zero merge bubbles.

---

## Drill 3: Squash Noisy Commit History (Advanced)

### 1. 5W1H Strategic Context

* **What:** Collapse incremental "wip typo" and "fix lint" commits into a single cohesive feature commit.
* **Why:** Reviewers should evaluate logical units of change, not your trial-and-error keystrokes.
* **When:** Right before pushing a feature branch or marking a PR ready for review.
* **Where:** `Local Repo` commit history (`feat/messy-auth-cleanup`).
* **Who:** Branch owner (safe because this branch is unpushed).
* **How:** Use non-interactive or interactive rebase (`git rebase -i main`) to squash secondary commits into the parent commit.

### 2. OODA Execution

#### **Observe**

Switch to the messy branch and inspect its commits relative to `main`:

```bash
git switch feat/messy-auth-cleanup
git log main..HEAD --oneline
```

**Expected Output:**

```text
<sha3> fix lint and remove debug note
<sha2> wip typo
<sha1> feat(auth): add token revocation helper
```

#### **Orient**

Commits `<sha2>` and `<sha3>` are fixups for `<sha1>`. Rewriting them changes commit hashes, which is completely safe here because `git branch -r --contains HEAD` returns nothing (unpushed).

#### **Decide**

Run `git rebase -i main` and mark the top two commits as `squash` (or `fixup` to discard their noisy commit messages automatically).

#### **Act**

```bash
git rebase -i main
```

In your editor, change `pick` to `fixup` (or `f`) for the bottom two lines (`wip typo` and `fix lint...`):

```text
pick <sha1> feat(auth): add token revocation helper
f <sha2> wip typo
f <sha3> fix lint and remove debug note
```

Save and close the editor.

#### **Verify**

```bash
git log main..HEAD --oneline
git show --stat HEAD
```

**Expected Output:** Only **one** clean commit (`feat(auth): add token revocation helper`) exists ahead of `main`, containing only the clean `revoke_token` function.

---

## Drill 4: Hunt a Hidden Regression with `git bisect` (Advanced)

### 1. 5W1H Strategic Context

* **What:** Automatically locate the exact commit among 12+ historical commits that broke gold-tier discount calculations.
* **Why:** Manual code inspection across dozens of commits wastes hours; binary search finds the culprit in $\lceil \log_2(N) \rceil \approx 4$ test runs.
* **When:** A regression test fails on `main` today, and you know an earlier release tag (`v1.0.0`) passed.
* **Where:** `Local Repo` history (Git checks out midpoint commits in `Detached HEAD` state).
* **Who:** Developer triaging a production/staging bug.
* **How:** Bound the search with `good` and `bad` refs, then pass the unit test runner to `git bisect run`.

### 2. OODA Execution

#### **Observe**

Switch to `main` and execute the test suite:

```bash
git switch main
python3 -m unittest discover -s tests
```

**Expected Output:**

```text
F..
======================================================================
FAIL: test_gold_discount (test_app.TestApp)
----------------------------------------------------------------------
AssertionError: 85.0 != 80.0
```

Check known good state at `v1.0.0`:

```bash
git show v1.0.0:src/app.py | grep -A 2 "gold"
```

At `v1.0.0`, gold discount was `0.80`.

#### **Orient**

* `HEAD` (`main`) is **bad**.
* `v1.0.0` is **good**.
* `python3 -m unittest discover -s tests` exits with code `0` on pass and non-zero (`1`) on fail—making it a valid automated bisect oracle.

#### **Decide**

Launch an automated `git bisect` session and let Git binary-search the commit graph.

#### **Act**

```bash
git bisect start
git bisect bad HEAD
git bisect good v1.0.0
git bisect run python3 -m unittest discover -s tests
```

**Expected Output (Final Lines):**

```text
<offending-sha> is the first bad commit
commit <offending-sha>
Author: OODA Engineer <engineer@sandbox.local>
Date:   ...

    refactor(pricing): adjust tier multiplier table (#107)

 src/app.py | 2 +-
 1 file changed, 1 insertion(+), 1 deletion(-)
bisect found first bad commit
```

Inspect the exact bug introduced by that commit, then exit bisect mode:

```bash
git show <offending-sha>
git bisect reset
```

#### **Verify**

Confirm you are back on `main` (not `Detached HEAD`):

```bash
git status
```

*(Bonus practice: Run `git revert <offending-sha> --no-edit` and re-run `python3 -m unittest discover -s tests` to verify all tests pass!)*

---

## Drill 5: Recover Wiped Commits via `git reflog` (Advanced)

### 1. 5W1H Strategic Context

* **What:** Recover a committed analytics module (`src/analytics.py`) that was erased from branch tip by `git reset --hard HEAD~1`.
* **Why:** Even when `git log` shows no trace of a commit, Git retains unreachable commit objects in `.git/objects` until garbage collection (~90 days by default) and tracks pointer movements in the reflog.
* **When:** Immediately after an accidental `reset --hard`, botched rebase, or deleted branch.
* **Where:** Local `.git/logs/HEAD` (`Reflog`).
* **Who:** Developer recovering local state (note: reflogs are strictly local and never pushed to `origin`).
* **How:** Read `git reflog` to find the pre-reset commit SHA and attach a new branch pointer to it.

### 2. OODA Execution

#### **Observe**

Switch to `rescue/lost-work` and check both `git log` and the `src/` directory:

```bash
git switch rescue/lost-work
git log -n 3 --oneline
ls -la src/
```

**What you see:** `src/analytics.py` is nowhere in `src/` or `git log`.

#### **Orient**

Inspect `git reflog` to trace where `HEAD` pointed before the hard reset:

```bash
git reflog -n 8
```

**Expected Output:**

```text
<sha_current> HEAD@{0}: reset: moving to HEAD~1
<sha_lost>    HEAD@{1}: commit: feat(analytics): implement MRR calculation engine
<sha_prev>    HEAD@{2}: checkout: moving from feat/messy-auth-cleanup to rescue/lost-work
```

#### **Decide**

Never experiment blindly with `reset --hard` again during recovery. Create a dedicated recovery branch pointing directly at `<sha_lost>` (`HEAD@{1}`).

#### **Act**

```bash
# Use the exact SHA or HEAD@{n} from your reflog output for the analytics commit
git branch recovered-analytics <sha_lost>
git switch recovered-analytics
```

#### **Verify**

```bash
ls -la src/analytics.py
cat src/analytics.py
git log -n 2 --oneline
```

`src/analytics.py` and its commit history are 100% restored.

---

## Drill 6: Audit & Purge Leaked Secrets from History (Expert)

### 1. 5W1H Strategic Context

* **What:** Completely scrub `secrets/.env` (containing `STRIPE_LIVE_SECRET` and `DB_PASSWORD`) from all historical Git commits and push the rewritten history to `origin.git`.
* **Why:** Running `git rm secrets/.env` only deletes the file in the *latest* commit. Anyone who clones the repo or checks out an earlier SHA can still read the plaintext credentials.
* **When:** After a secret scanner detects a leaked credential in Git history (always rotate/revoke the live keys first).
* **Where:** Every commit tree across all branches and tags in both `Local Repo` and `Remote Repo` (`origin.git`).
* **Who:** Repository administrator / SecOps engineer.
* **How:** Clone a fresh `--mirror` of `origin.git`, rewrite all history to strip `secrets/.env`, and force-push all refs.

### 2. OODA Execution

#### **Observe**

Verify that `secrets/.env` is missing from your current working directory yet still exists in Git’s object history:

```bash
git switch main
ls -la secrets/ 2>/dev/null || echo "Not in working tree"
git log --all --full-history --stat -- "secrets/.env"
```

Inspect the exposed secret directly from history:

```bash
git log --all --full-history -p -- "secrets/.env"
```

**What you see:** `STRIPE_LIVE_SECRET=sk_live_99887766554433221100aabbcc` is visible in commit `feat(config): add local environment template`.

#### **Orient**

* History rewriting must happen across **all branches and tags** on a clean `--mirror` clone so no stale ref keeps the secret blob alive.
* `git filter-repo` is the industry-standard tool; if it is not installed on your machine, `git filter-branch` works natively with zero external dependencies.

#### **Decide**

Create a mirror clone next to `workspace/`, purge `secrets/.env` from every commit tree, force-push back to `origin.git`, and verify the secret is eradicated.

#### **Act**

Move up to the sandbox root (`git-ooda-sandbox/`) and create a mirror clone:

```bash
cd ..
git clone --mirror ./origin.git ./repo-purge-mirror.git
cd repo-purge-mirror.git
```

**Option A — Using `git filter-repo` (Recommended if installed):**

```bash
git filter-repo --invert-paths --path secrets/.env --force
```

**Option B — Using built-in `git filter-branch` (Works everywhere out of the box):**

```bash
FILTER_BRANCH_SQUELCH_WARNING=1 git filter-branch --force --index-filter \
  "git rm --cached --ignore-unmatch secrets/.env" \
  --prune-empty --tag-name-filter cat -- --all
```

Push the sanitized history back to `origin.git`:

```bash
git push --force --all
git push --force --tags
```

#### **Verify**

Return to `workspace/`, fetch the rewritten remote, and audit history again:

```bash
cd ../workspace
git fetch --all --prune
git reset --hard origin/main
git log --all --full-history --stat -- "secrets/.env"
```

**Expected Output:** Empty output—`secrets/.env` has been completely eradicated from every commit across the entire repository history.
