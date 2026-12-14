@Bloom @UserData
Feature: Data Export and Account Deletion

  @Smoke @Export
  Scenario: An export contains every part of the user's data
    Given the user has data in every part of Bloom
    When the user exports their data
    Then the response status is 200
    And the exported profile has first name "Export"
    And the export contains:
      | section               | count | field        | values                                          |
      | accounts              | 2     | ownerName    | Export Chequing, Export Savings                 |
      | transactions          | 4     | type         | DEPOSIT, WITHDRAWAL, TRANSFER_OUT, TRANSFER_IN  |
      | budgets               | 1     | category     | Groceries                                       |
      | savingsGoals          | 1     | name         | Emergency Fund                                  |
      | recurringTransactions | 1     | name         | Rent                                            |
      | manualEntries         | 1     | name         | Car                                             |
      | categorizationRules   | 1     | merchant     | Loblaws                                         |
      | customCategories      | 1     | name         | Pet Care                                        |
      | netWorthSnapshots     | 1     | totalAssets  | 5900                                            |

  @Export
  Scenario: Exported amounts and dates are plain values
    Given the user has data in every part of Bloom
    When the user exports their data
    Then the exported balance of "Export Chequing" is 700.0
    And the exported "WITHDRAWAL" is 100.0 at "Loblaws" in category "Groceries"
    And the exported manual entry "Car" is 5000.0 dated "2026-01-31"

  @Export
  Scenario: A new user's export is empty
    When the user exports their data
    Then the response status is 200
    And the export is empty

  @Export
  Scenario: Deleted items are left out of the export
    Given the user has data in every part of Bloom
    And the user deletes their budget and their savings account
    When the user exports their data
    Then the export section "budgets" has 0 items
    And the export section "accounts" has 1 items

  @Export @RiskManagement
  Scenario: An export never contains another user's data
    Given the user has data in every part of Bloom
    And another user has data in every part of Bloom
    When the user exports their data
    Then the export has none of the other user's accounts or details

  @Validation
  Scenario Outline: The user's data cannot be <action> without signing in
    When the user's data is <action> without signing in
    Then the response status is 401

    Examples:
      | action   |
      | exported |
      | deleted  |

  @Smoke @AccountDeletion
  Scenario: Deleting an account erases all of its data
    Given the user has data in every part of Bloom
    When the user deletes their account
    Then the response status is 204
    And nothing is left of the user's data
    When the user exports their data
    Then the export is empty

  # Known Bloom bug: deletion skips the MonthlyReview table. Remove @Pending once it is fixed.
  @AccountDeletion @Pending
  Scenario: Deleting an account erases completed monthly reviews
    Given the user has completed the monthly review for "2026-01"
    When the user deletes their account
    Then the response status is 204
    And the monthly review for "2026-01" is not completed

  @AccountDeletion
  Scenario: A bank account deleted earlier cannot be restored afterwards
    Given the user has data in every part of Bloom
    And the user deletes their budget and their savings account
    When the user deletes their account
    And the user tries to restore their savings account
    Then the response status is 404

  @Smoke @AccountDeletion @RiskManagement
  Scenario: Deleting an account leaves other users' data alone
    Given the user has data in every part of Bloom
    And another user has data in every part of Bloom
    When the user deletes their account
    Then the response status is 204
    And the other user's data is unchanged

  @AccountDeletion
  Scenario: Deleting an account with no data succeeds
    When the user deletes their account
    Then the response status is 204
    When the user deletes their account
    Then the response status is 204

  @Smoke @AccountDeletion @Login
  Scenario: A deleted user can no longer sign in
    Given a registered user with password "correct-horse-1"
    When the registered user deletes their account
    Then the response status is 204
    When the registered user signs in with password "correct-horse-1"
    Then the response status is 401

  @AccountDeletion @RememberMe
  Scenario: A deleted user's saved sign-in stops working
    Given a registered user with password "correct-horse-1"
    When a saved sign-in is requested with password "correct-horse-1"
    Then the response status is 200
    When the registered user deletes their account
    And the saved sign-in is used
    Then the response status is 401

  @AccountDeletion @Registration
  Scenario: A deleted user's email can be registered again
    Given a registered user with password "correct-horse-1"
    When the registered user deletes their account
    And a visitor registers with the same email and password "brand-new-pass-2"
    Then the response status is 201
    When the registered user signs in with password "correct-horse-1"
    Then the response status is 401
    When the registered user signs in with password "brand-new-pass-2"
    Then the response status is 200
