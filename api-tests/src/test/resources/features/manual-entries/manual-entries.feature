@Bloom @ManualEntries
Feature: Assets and Liabilities Outside Bloom

  @Validation
  Scenario Outline: An entry dated <date> is rejected
    When a manual entry is added with amount 100.00 and date "<date>"
    Then the response status is 400
    And the error message is "date must be a real date"

    Examples:
      | date       |
      | 2026-13-45 |
      | 2026-02-31 |

  @Validation
  Scenario: An amount too large to store is rejected
    When a manual entry is added with amount 1000000000000000.00 and date "2026-01-15"
    Then the response status is 400
    And the error message is "amount must be at most 1,000,000,000,000"
