@UI @Import @ImportUndo
Feature: CSV Import Undo

  @Smoke
  Scenario: Undo an import
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Alma Fortin"
    When the user opens the account for "Alma Fortin"
    And the user deposits 200
    And the user chooses a CSV file with 3 rows to import
    And the user confirms the import
    Then the available balance shows "$203.00"
    And the transaction "Generated 1" is listed
    When the user undoes the import
    Then a confirmation toast "Import undone — 3 transactions removed" is shown
    And the available balance shows "$200.00"
    And the transaction "Generated 1" is no longer listed
    And the recent imports list is gone

  Scenario: Cancelling an undo keeps the import
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Bruno Leclerc"
    When the user opens the account for "Bruno Leclerc"
    And the user chooses a CSV file with 3 rows to import
    And the user confirms the import
    And the user starts to undo the import but cancels
    Then the available balance shows "$3.00"
    And the recent imports list shows "3 transactions"
