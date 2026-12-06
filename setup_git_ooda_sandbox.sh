#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Git OODA Loop & 5W1H Interactive Practice Sandbox Generator
# ==============================================================================
# Creates a self-contained local environment with a simulated bare remote
# (`origin.git`) and a working clone (`workspace`) pre-seeded with realistic
# scenarios covering Beginner through Expert Git operations.
# ==============================================================================

SANDBOX_ROOT="${1:-./git-ooda-sandbox}"

if [[ -e "$SANDBOX_ROOT" ]]; then
  echo "Error: '$SANDBOX_ROOT' already exists. Remove it or pass a different path."
  exit 1
fi

echo "Initializing Git OODA Sandbox at: $SANDBOX_ROOT"
mkdir -p "$SANDBOX_ROOT"
cd "$SANDBOX_ROOT"
ABS_ROOT="$(pwd)"

# 1. Create a simulated remote bare repository
git init --bare -b main "$ABS_ROOT/origin.git" >/dev/null

# 2. Clone workspace and configure local identity & helpful settings
git clone "$ABS_ROOT/origin.git" "$ABS_ROOT/workspace" >/dev/null 2>&1
cd "$ABS_ROOT/workspace"

git config user.name "OODA Engineer"
git config user.email "engineer@sandbox.local"
git config merge.conflictstyle diff3
git config rerere.enabled true
git config init.defaultBranch main

# ==============================================================================
# BASELINE HISTORY (v1.0.0 -> v1.1.0)
# ==============================================================================
mkdir -p src tests config secrets

cat << 'EOF' > src/app.py
def calculate_discount(price: float, tier: str) -> float:
    if tier == "gold":
        return round(price * 0.80, 2)
    if tier == "silver":
        return round(price * 0.90, 2)
    return round(price, 2)


def validate_token(token: str) -> bool:
    return bool(token and token.startswith("tok_"))
EOF

cat << 'EOF' > tests/test_app.py
import unittest
from src.app import calculate_discount, validate_token


class TestApp(unittest.TestCase):
    def test_gold_discount(self):
        self.assertEqual(calculate_discount(100.0, "gold"), 80.0)

    def test_silver_discount(self):
        self.assertEqual(calculate_discount(100.0, "silver"), 90.0)

    def test_token_validation(self):
        self.assertTrue(validate_token("tok_live_123"))
        self.assertFalse(validate_token("bad_123"))


if __name__ == "__main__":
    unittest.main()
EOF

cat << 'EOF' > config/settings.yaml
environment: production
timeout_seconds: 30
max_retries: 3
EOF

cat << 'EOF' > README.md
# Billing Service Sandbox

Run tests with:
```bash
python3 -m unittest discover -s tests
```
EOF

git add .
git commit -m "chore: initial billing service baseline" >/dev/null
git tag -a v1.0.0 -m "Release v1.0.0"

# ==============================================================================
# SCENARIO 3.3 SEED: Regression Bug for `git bisect` (Hidden across 12 commits)
# ==============================================================================
for i in $(seq 1 12); do
  if [[ "$i" -eq 7 ]]; then
    # Introduce subtle bug on commit 7: gold discount accidentally becomes 0.85
    sed -i.bak 's/price \* 0.80/price * 0.85/' src/app.py && rm -f src/app.py.bak
    git add src/app.py
    git commit -m "refactor(pricing): adjust tier multiplier table (#107)" >/dev/null
  else
    echo "# Audit log entry $i" >> config/audit.log
    git add config/audit.log
    git commit -m "chore(audit): append compliance checkpoint #$i" >/dev/null
  fi
done

# ==============================================================================
# SCENARIO 4.1 SEED: Accidental Secret Committed to History
# ==============================================================================
cat << 'EOF' > secrets/.env
STRIPE_LIVE_SECRET=sk_live_99887766554433221100aabbcc
DB_PASSWORD=SuperSecretProdPassword!2026
EOF
git add secrets/.env
git commit -m "feat(config): add local environment template" >/dev/null

# Later commit removes the file via normal `git rm`, leaving it in history!
git rm secrets/.env >/dev/null
git commit -m "chore(security): remove accidentally tracked .env file" >/dev/null

# Push baseline main to origin
git push -u origin main --tags >/dev/null 2>&1

# ==============================================================================
# SCENARIO 2.1 & 2.2 SEED: Divergent Feature Branch with Merge/Rebase Conflict
# ==============================================================================
git switch -c feat/vip-tier v1.0.0 >/dev/null 2>&1
cat << 'EOF' > config/settings.yaml
environment: staging
timeout_seconds: 60
max_retries: 5
vip_multiplier: 0.70
EOF
git add config/settings.yaml
git commit -m "feat(config): add vip tier multiplier and increase timeouts" >/dev/null

# Also add a conflicting edit on main so rebasing/merging feat/vip-tier triggers diff3
git switch main >/dev/null 2>&1
cat << 'EOF' > config/settings.yaml
environment: production
timeout_seconds: 15
max_retries: 2
strict_mode: true
EOF
git add config/settings.yaml
git commit -m "fix(config): tighten production timeout and enable strict mode" >/dev/null
git push origin main >/dev/null 2>&1

# ==============================================================================
# SCENARIO 3.1 SEED: Messy Local Branch Ready for Interactive Autosquash Rebase
# ==============================================================================
git switch -c feat/messy-auth-cleanup >/dev/null 2>&1

cat << 'EOF' >> src/app.py


def revoke_token(token: str) -> bool:
    return token.startswith("tok_")
EOF
git add src/app.py
git commit -m "feat(auth): add token revocation helper" >/dev/null

echo "# WIP debug note" >> src/app.py
git add src/app.py
git commit -m "wip typo" >/dev/null

sed -i.bak '/# WIP debug note/d' src/app.py && rm -f src/app.py.bak
git add src/app.py
git commit -m "fix lint and remove debug note" >/dev/null

# ==============================================================================
# SCENARIO 3.4 SEED: "Lost" Commits Recoverable Only via `git reflog`
# ==============================================================================
git switch -c rescue/lost-work main >/dev/null 2>&1
cat << 'EOF' > src/analytics.py
def compute_mrr(subscriptions: list[float]) -> float:
    return round(sum(subscriptions), 2)
EOF
git add src/analytics.py
git commit -m "feat(analytics): implement MRR calculation engine" >/dev/null

# Simulate accidental hard reset wiping the commit from branch tip
git reset --hard HEAD~1 >/dev/null

# ==============================================================================
# SCENARIO 1.1 & 1.2 SEED: Dirty Working Tree & Staged Index on `main`
# ==============================================================================
git switch main >/dev/null 2>&1

# Staged change (ready to unstage or inspect)
echo "log_level: DEBUG" >> config/settings.yaml
git add config/settings.yaml

# Unstaged working-tree modification + untracked scratch file
echo "# Experimental local scratchpad" >> src/app.py
echo "temp_scratch_data=123" > scratch_notes.tmp

# ==============================================================================
# GENERATE MISSION BRIEFING INSIDE SANDBOX
# ==============================================================================
cat << 'EOF' > "$ABS_ROOT/MISSION_BRIEFING.md"
# Git OODA Loop & 5W1H Sandbox Drills

Enter the working repository:
```bash
cd workspace
```

## Drill 1: Triage Dirty Working Tree & Staging Index (Beginner - Scenario 1.1 & 1.2)
- **Observe:** Run `git status` and `git diff --staged`.
- **Orient:** `config/settings.yaml` is staged; `src/app.py` has unstaged edits; `scratch_notes.tmp` is untracked.
- **Decide & Act:** Unstage `config/settings.yaml` (`git restore --staged config/settings.yaml`) and discard unwanted edits cleanly.

## Drill 2: Resolve a 3-Way Rebase Conflict (Intermediate - Scenario 2.1 & 2.2)
- **Observe:** `git switch feat/vip-tier` and run `git log --oneline --graph --all`.
- **Orient:** `feat/vip-tier` diverged from `v1.0.0` and modifies `config/settings.yaml`, which also changed on `main`.
- **Decide & Act:** Run `git rebase main`, inspect the `diff3` conflict markers (`<<<<<<<`, `|||||||`, `>>>>>>>`), preserve both `strict_mode: true` and `vip_multiplier: 0.70`, `git add config/settings.yaml`, and `git rebase --continue`.

## Drill 3: Squash Noisy Commit History (Advanced - Scenario 3.1)
- **Observe:** `git switch feat/messy-auth-cleanup` and inspect `git log -n 4 --oneline`.
- **Orient:** Two noisy commits (`wip typo` and `fix lint...`) sit atop `feat(auth): add token revocation helper`.
- **Decide & Act:** Run `git rebase -i main` and squash the follow-up commits into the feature commit.

## Drill 4: Hunt a Hidden Regression with `git bisect` (Advanced - Scenario 3.3)
- **Observe:** On `main`, run `python3 -m unittest discover -s tests`. Notice `test_gold_discount` fails (`85.0 != 80.0`), whereas tag `v1.0.0` passed.
- **Orient:** 12+ commits landed between `v1.0.0` and `main`.
- **Decide & Act:**
  ```bash
  git bisect start
  git bisect bad HEAD
  git bisect good v1.0.0
  git bisect run python3 -m unittest discover -s tests
  # Inspect the offending commit, then run:
  git bisect reset
  ```

## Drill 5: Recover Wiped Commits via `git reflog` (Advanced - Scenario 3.4)
- **Observe:** `git switch rescue/lost-work` and check `git log -n 3 --oneline`. `src/analytics.py` is missing!
- **Orient:** Run `git reflog -n 10` and find the entry for `commit: feat(analytics): implement MRR calculation engine`.
- **Decide & Act:** Restore it with `git branch recovered-analytics HEAD@{1}` (verify the exact index in your reflog output).

## Drill 6: Audit & Purge Leaked Secrets from History (Expert - Scenario 4.1)
- **Observe:** Run `git log --all --full-history --stat -- "secrets/.env"`. Even though `secrets/.env` is gone from `HEAD`, the blob still lives in history.
- **Orient:** Standard `git rm` does not purge historical trees.
- **Decide & Act:** Practice purging `secrets/.env` using `git filter-repo --invert-paths --path secrets/.env` (or `git filter-branch`) on a mirror clone of `../origin.git`.
EOF

echo ""
echo "=================================================================="
echo "Sandbox ready at: $ABS_ROOT"
echo "1. Read drills:   cat $ABS_ROOT/MISSION_BRIEFING.md"
echo "2. Start drills:  cd $ABS_ROOT/workspace && git status"
echo "=================================================================="
