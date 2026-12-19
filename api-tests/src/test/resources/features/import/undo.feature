@Bloom @Import @ImportUndo
Feature: CSV Import Undo

  @Smoke
  Scenario: Undoing an import removes only that import
    Given a chequing account exists for "Alma Fortin"
    And the account has been funded with 200.00
    And 3 generated transactions have been imported
    When the recent imports are fetched
    Then the only recent import has 3 transactions
    When the last import is undone
    Then the response status is 200
    And 3 transactions were removed
    When the account is fetched by ID
    Then the account balance is 200.0
    When the transaction history is fetched
    Then there are 1 transactions
    When the recent imports are fetched
    Then there are no recent imports

  Scenario: An undone import can be imported again
    Given a chequing account exists for "Bruno Leclerc"
    And 3 generated transactions have been imported
    When the last import is undone
    And 3 generated transactions are imported
    Then the response status is 200
    And 3 transactions were imported and 0 were skipped as duplicates

  Scenario: An import cannot be undone twice
    Given a chequing account exists for "Carla Diaz"
    And 1 generated transactions have been imported
    When the last import is undone
    And the last import is undone
    Then the response status is 404
    And the error message is "Import not found"

  @RiskManagement
  Scenario: Another user cannot undo the import
    Given a chequing account exists for "Derek Poirier"
    And 1 generated transactions have been imported
    When another user undoes the last import
    Then the response status is 404
    When the account is fetched by ID
    Then the account balance is 1.0

  Scenario: Only the five latest imports are listed, newest first
    Given a chequing account exists for "Oscar Dube"
    And imports of these sizes have been made:
      | 1 | 2 | 3 | 4 | 5 | 6 |
    When the recent imports are fetched
    Then the recent imports have these sizes:
      | 6 | 5 | 4 | 3 | 2 |

  Scenario: Undoing an import skips a transaction that was already deleted
    Given a chequing account exists for "Priya Nair"
    And 3 generated transactions have been imported
    When the transaction "Generated 1" is deleted
    And the recent imports are fetched
    Then the only recent import has 2 transactions
    When the last import is undone
    Then 2 transactions were removed
    When the account is fetched by ID
    Then the account balance is 0.0

  @Validation
  Scenario: An import with an invalid id cannot be undone
    Given a chequing account exists for "Rafael Costa"
    When the import "not-an-id" is undone
    Then the response status is 400
    And the error message is "importBatchId must be a valid import id"

  @RiskManagement
  Scenario: Another user cannot see the recent imports
    Given a chequing account exists for "Sofia Rossi"
    And 1 generated transactions have been imported
    When another user fetches the recent imports
    Then the response status is 404

  # Bloom bug: months that only the undone import covered keep their old net worth.
  @Pending
  Scenario: Undoing an import also undoes its net worth history
    Given a chequing account exists for "Theo Martin"
    And 1 generated transactions have been imported
    When the last import is undone
    Then the net worth of "2024-01" is 0.0
