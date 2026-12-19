@UI @Import
Feature: CSV Import Preview

  @Smoke
  Scenario: The category and merchant can be corrected before importing
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Elena Popov"
    When the user opens the account for "Elena Popov"
    And the user chooses this CSV file to import:
      """
      date,type,amount,description,merchant,category
      2026-01-15,deposit,50.00,Cash back,Old Shop,Gift
      """
    And the user changes the merchant of import row 1 to "New Shop"
    And the user changes the category of import row 1 to "Other Income"
    Then import row 1 has type "deposit", merchant "New Shop" and category "Other Income"
    When the user confirms the import
    Then the transaction "New Shop" is listed
    And the transaction category "Other Income" is visible

  Scenario: Cancelling a correction keeps what was in the file
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Farid Amari"
    When the user opens the account for "Farid Amari"
    And the user chooses this CSV file to import:
      """
      date,type,amount,description,merchant,category
      2026-01-15,deposit,50.00,Cash back,Old Shop,Gift
      """
    And the user starts to change the category of import row 1 to "Salary" but cancels
    Then import row 1 has type "deposit", merchant "Old Shop" and category "Gift"

  Scenario: A long file is previewed ten rows at a time and imported whole
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Greta Olsen"
    When the user opens the account for "Greta Olsen"
    And the user chooses a CSV file with 12 rows to import
    Then the import preview lists 10 rows
    And the import preview shows "Page 1 of 2"
    When the user goes to the next page of the import preview
    Then the import preview lists 2 rows
    And the import button reads "Import 12 transactions"
    When the user confirms the import
    Then the available balance shows "$12.00"

  # The AI's answer is faked, because the real one differs from run to run.
  @AutoCategorize
  Scenario: The AI suggests a category for a merchant without one
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Hugo Blanc"
    When the user opens the account for "Hugo Blanc"
    And the AI suggests the category "Shopping" for "Pixel Barn"
    And the user turns on AI category suggestions
    And the user chooses this CSV file to import:
      """
      date,type,amount,description,merchant,category
      2026-01-15,deposit,50.00,Refund,Pixel Barn,
      2026-01-16,deposit,20.00,Cash back,Other Shop,Gift
      """
    Then import row 1 has type "deposit", merchant "Pixel Barn" and category "✦Shopping"
    And import row 2 has type "deposit", merchant "Other Shop" and category "Gift"
    When the user confirms the import
    Then the transaction category "Shopping" is visible

  @AutoCategorize
  Scenario: A file can still be imported when the AI is unavailable
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Iris Nolan"
    When the user opens the account for "Iris Nolan"
    And the AI service is unavailable
    And the user turns on AI category suggestions
    And the user chooses this CSV file to import:
      """
      date,type,amount,description,merchant,category
      2026-01-15,deposit,50.00,Refund,Pixel Barn,
      """
    Then the import preview shows "AI suggestions unavailable"
    When the user confirms the import
    Then the available balance shows "$50.00"
