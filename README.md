# Health Insurance COB Resolution Pipeline

A Databricks project that implements a **six-rule Coordination of Benefits (COB)** resolution pipeline over a synthetic health-insurance claims database. For every paid claim, each rule determines which of a member's policies *should* have paid primary vs secondary, and flags claims where the actual adjudication order **contradicts** the COB rule. All flagged claims are combined into a single deliverable table, `cob.icob_claims`.

> ## Important disclaimer
> This project uses **entirely synthetic, fictional data** created for training and education (see `references/COB_Database_Documentation.pdf`). The rules are simplified training assumptions — **not production legal or plan-document guidance**. Real COB outcomes can depend on the governing plan document, state law, NAIC model provisions, Medicare Secondary Payer rules, court orders, and payer-specific contract language.

## How the project is organized

```text
COB/
├── README.md                  ← this file (project overview)
├── references/                ← source data + documentation for the COB rules
│   ├── synthetic_cob_training.db        # SQLite source database (synthetic data)
│   ├── COB_Database_Documentation.pdf   # data dictionary, relationships, rule assumptions
│   ├── cob_schema.sql                   # table definitions, constraints, indexes
│   └── README_COB_Project.md             # quick-start notes for the source database
└── steps/                     ← one notebook per pipeline step
    ├── create_tables                # Step 0: load SQLite data into Unity Catalog (run once, manually)
    ├── member_with_multiple_policies  # Step 1: members covered by >1 policy (input for all rules)
    ├── rule_1 … rule_6             # the six COB rules, one notebook each
    └── combine_rules_and_deliver     # final step: union all rules into cob.icob_claims
```

## The six COB rules

Each rule notebook reads the shared multi-policy enrollment table and the source claims/adjudications tables, derives which policy *should* be primary, and flags paid claims where the actual primary/secondary order was reversed.

| # | Rule code | Meaning (from the database documentation) | Notebook |
| --- | --- | --- | --- |
| 1 | `DEPENDENT_NONDEPENDENT` | The member's own subscriber coverage is primary over coverage where they are enrolled as a dependent. | [rule_1](steps/rule_1) |
| 2 | `CHILD_PARENTS_TOGETHER` | Child enrolled under both parents (parents together): the parent with the earlier birthday (month/day) is primary. | [rule_2](steps/rule_2) |
| 3 | `CHILD_PARENTS_SEPARATED` | Parents separated/divorced: the custodial parent's plan is primary. | [rule_3](steps/rule_3) |
| 4 | `ACTIVE_INACTIVE` | Active employee coverage is primary over retiree/inactive coverage (COBRA excluded). | [rule_4](steps/rule_4) |
| 5 | `CONTINUATION_OF_BENEFITS` | Active group coverage is primary over continuation (COBRA) coverage. | [rule_5](steps/rule_5) |
| 6 | `LONGER_SHORTER` | Tie-breaker: the policy with the earlier continuous coverage start date is primary. | [rule_6](steps/rule_6) |

Every rule notebook contains a full markdown explanation at the top: the rule definition, inputs/outputs, and a cell-by-cell walkthrough. The code has been cleaned for readability (consistent SQL formatting, descriptive view names, no dead cells) while keeping the logic of every rule exactly as implemented.

## Orchestration — the `cob` job

The pipeline is automated with a Databricks **Lakeflow Job** named `cob`. Its task graph:

```text
member_with_multiple_policies
        │
        ├── rule_1 ──┐
        ├── rule_2 ──┤
        ├── rule_3 ──┼── combine_rules_and_deliver  →  cob.icob_claims
        ├── rule_4 ──┤
        ├── rule_5 ──┤
        └── rule_6 ──┘
```

- `member_with_multiple_policies` runs first — it builds `cob.multi_policy_memb`, the shared input for all rules.
- The six rule notebooks run **in parallel**, each writing its own `cob.rule_N_claims` Delta table.
- `combine_rules_and_deliver` runs **after all six rules** and unions their results into the final `cob.icob_claims` table.

## How to run

1. **One-time setup (manual):** run `steps/create_tables` to load the synthetic SQLite database into Unity Catalog (raw source tables land in the `workspace.cob` schema).
2. **Pipeline:** run the `cob` job, or run the step notebooks in the order shown in the graph above. The rule notebooks read and write tables in the `cob` schema.

No parameters are needed; every notebook is self-contained.

## Output tables

| Table | Contents |
| --- | --- |
| `cob.multi_policy_memb` | every policy enrollment of members covered by more than one policy |
| `cob.rule_1_claims` … `cob.rule_6_claims` | claims flagged by each rule: `claim_id`, `member_id`, `member_policies`, `cob_rule` |
| `cob.icob_claims` | **final deliverable** — all flagged claims across all six rules |

## Source data

The synthetic database contains 1,020 members, 90 employers, 720 policies, 1,380 policy-member enrollment rows, 240 family relationship rows, 360 claims, 720 adjudication rows, and 360 expected COB outcomes. About 22% of actual claim adjudications are deliberately reversed, which is what the pipeline detects. Full details: `references/COB_Database_Documentation.pdf` and `references/cob_schema.sql`.

> Note: `references/jcode_payment_integrity.sqlite` is an unrelated reference database and is **not** used by the COB pipeline.
