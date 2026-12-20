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

  @Smoke
  Scenario: An entry can be changed
    Given a manual entry is added with amount 9000.00 and date "2026-01-15"
    When the manual entry is changed to "Old car" with amount 7500.50 and date "2026-02-01"
    Then the response status is 200
    And the only manual entry is "Old car" with amount 7500.5 and date "2026-02-01"

  @Smoke @Undo
  Scenario: A deleted entry can be restored as it was
    Given a manual entry is added with amount 9000.00 and date "2026-01-15"
    When the manual entry is deleted
    Then the response status is 204
    And there are no manual entries
    When the manual entry is restored
    Then the response status is 204
    And the only manual entry is "Car" with amount 9000.0 and date "2026-01-15"

  @Validation @Undo
  Scenario: An entry that was not deleted cannot be restored
    Given a manual entry is added with amount 9000.00 and date "2026-01-15"
    When the manual entry is restored
    Then the response status is 404

  @RiskManagement
  Scenario: Another user cannot change or delete an entry
    Given a manual entry is added with amount 9000.00 and date "2026-01-15"
    When another user changes the manual entry
    Then the response status is 404
    When another user deletes the manual entry
    Then the response status is 404
    And the only manual entry is "Car" with amount 9000.0 and date "2026-01-15"
