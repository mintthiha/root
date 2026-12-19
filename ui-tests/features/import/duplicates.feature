@UI @Import @Duplicates
Feature: CSV Import Duplicates

  @Smoke
  Scenario: Choosing the same file again offers nothing to import
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Wendy Chan"
    When the user opens the account for "Wendy Chan"
    And the user chooses a CSV file with 3 rows to import
    And the user confirms the import
    And the user chooses a CSV file with 3 rows to import
    Then the import preview shows "Everything in this file is already imported"
    And there is nothing to import
    And the available balance shows "$3.00"

  Scenario: An overlapping file imports only the new rows
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Xavier Pelletier"
    When the user opens the account for "Xavier Pelletier"
    And the user chooses a CSV file with 3 rows to import
    And the user confirms the import
    And the user chooses a CSV file with 5 rows to import
    Then the import preview shows "3 already imported"
    And the import button reads "Import 2 transactions"
    When the user confirms the import
    Then the available balance shows "$5.00"

  Scenario: A repeat purchase can be imported anyway
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Zack Morin"
    When the user opens the account for "Zack Morin"
    And the user chooses a CSV file with 1 rows to import
    And the user confirms the import
    And the user chooses a CSV file with 1 rows to import
    And the user chooses to import the duplicate anyway
    Then the import button reads "Import 1 transaction"
    When the user confirms the import
    Then the available balance shows "$2.00"

  Scenario: A duplicate can be skipped after all
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Jonas Weber"
    When the user opens the account for "Jonas Weber"
    And the user chooses a CSV file with 1 rows to import
    And the user confirms the import
    And the user chooses a CSV file with 1 rows to import
    And the user chooses to import the duplicate anyway
    And the user chooses to skip the duplicate after all
    Then there is nothing to import

  Scenario: Duplicates are still skipped when the preview cannot check for them
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Kayla Brooks"
    When the user opens the account for "Kayla Brooks"
    And the user chooses a CSV file with 3 rows to import
    And the user confirms the import
    And the duplicate check is unavailable
    And the user chooses a CSV file with 3 rows to import
    Then the import preview shows "Couldn't check for duplicates — exact repeats are still skipped on import"
    When the user confirms the import
    Then a confirmation toast "Nothing new to import — 3 transactions already imported" is shown
    And the available balance shows "$3.00"
