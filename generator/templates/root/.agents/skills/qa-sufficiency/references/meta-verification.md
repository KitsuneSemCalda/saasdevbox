# Verification of verification

Where warranted, use mutation testing, validate expected results against an independent oracle, positive and negative controls, path coverage and assertion quality, representative fixtures, repeat runs for flakiness, benchmark validity, and a controlled failure to establish that a gate blocks acceptance. A passing test or coverage percentage alone does not establish that the intended defect would be caught. Use controlled, reversible mutations and restore the final implementation.

For example, if equal scores must be ordered by name, checking only the score sequence cannot detect reversed names. Assert the identities in the required order, and check that a representative wrong ordering fails when practical. A check that fails because setup broke does not show that its intended assertion detects the defect.
