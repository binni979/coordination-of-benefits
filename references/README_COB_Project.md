# Synthetic Health Insurance COB Database

A compact SQLite training project for building a six-rule Coordination of Benefits (COB) resolution pipeline.

## Files
- `synthetic_cob_training.db` — SQLite database
- `COB_Database_Documentation.pdf` — data dictionary, relationships, rule assumptions, and suggested pipeline
- `cob_schema.sql` — table definitions, constraints, and indexes

## Quick start (Python)
```python
import sqlite3
import pandas as pd

conn = sqlite3.connect("synthetic_cob_training.db")
conn.execute("PRAGMA foreign_keys = ON")

claims = pd.read_sql_query("SELECT * FROM claims", conn)
policies = pd.read_sql_query("SELECT * FROM policies", conn)
```

## Tables
`members`, `employers`, `policies`, `policy_members`, `family_relationships`, `claims`, `claim_adjudications`, `cob_expected_outcomes`.

## Six rule codes
1. `DEPENDENT_NONDEPENDENT`
2. `CHILD_PARENTS_TOGETHER`
3. `CHILD_PARENTS_SEPARATED`
4. `ACTIVE_INACTIVE`
5. `CONTINUATION_OF_BENEFITS`
6. `LONGER_SHORTER`

## Important
This is fictional educational data. The rules are simplified training assumptions, not production legal or plan-document guidance. See the PDF for caveats and detailed table definitions.
