@Bloom @Transactions
Feature: Editing, Deleting and Splitting Transactions

  @Smoke @TransactionEdit
  Scenario: Editing an amount updates the balance and everything after it
    Given a chequing account exists for "Edit Owner"
    And 500.00 is deposited into the account with description "Pay"
    And 100.00 is withdrawn from the account with description "Shop"
    When the transaction "Pay" is changed to amount 800.00
    Then the response status is 200
    And the account balance is 700.0
    When the transaction history is fetched
    Then the balance after "Pay" is 800.0
    And the balance after "Shop" is 700.0

  @TransactionEdit
  Scenario: Editing the category, merchant and date
    Given a chequing account exists for "Edit Details Owner"
    And 500.00 is deposited into the account with description "Pay"
    When the transaction "Pay" is changed to category "Gift", merchant "Grandma" and date "2026-01-15T12:00:00.000Z"
    Then the response status is 200
    When the transaction history is fetched
    Then the transaction "Pay" has category "Gift", merchant "Grandma" and date "2026-01-15T12:00:00.000Z"

  @TransactionEdit @RiskManagement
  Scenario: An edit that would overdraw the account is rejected
    Given a chequing account exists for "Edit Overdraw Owner"
    And 500.00 is deposited into the account with description "Pay"
    And 400.00 is withdrawn from the account with description "Rent"
    When the transaction "Pay" is changed to amount 300.00
    Then the response status is 400
    And the error message is "This change would overdraw the account"
    When the account is fetched by ID
    Then the account balance is 100.0

  @TransactionEdit @Validation
  Scenario: A transaction cannot be changed to zero
    Given a chequing account exists for "Edit Zero Owner"
    And 500.00 is deposited into the account with description "Pay"
    When the transaction "Pay" is changed to amount 0.00
    Then the response status is 400
    And the error message is "amount must be positive"

  @TransactionEdit @TransactionUndo @RiskManagement
  Scenario: Another user cannot change or delete a transaction
    Given a chequing account exists for "Private Owner"
    And 500.00 is deposited into the account with description "Pay"
    When another user changes the transaction "Pay" to amount 900.00
    Then the response status is 404
    When another user deletes the transaction "Pay"
    Then the response status is 404
    When the account is fetched by ID
    Then the account balance is 500.0

  @Smoke @TransactionEdit
  Scenario: Editing a transfer updates both accounts
    Given a chequing account exists for "Transfer Edit Source"
    And a second chequing account exists for "Transfer Edit Target"
    And the account has been funded with 1000.00
    When 200.00 is transferred to the second account
    And the transfer is changed to amount 350.00
    Then the response status is 200
    And the account balance is 650.0
    And the second account's balance is 350.0

  @TransactionEdit @RiskManagement
  Scenario: A transfer cannot be changed once its other account is deleted
    Given a chequing account exists for "One Sided Source"
    And a second chequing account exists for "One Sided Target"
    And the account has been funded with 1000.00
    When 200.00 is transferred to the second account
    And the second account is deleted
    And the transfer is changed to amount 350.00
    Then the response status is 400
    And the error message is "This transfer can't be changed because its other account was deleted"
    When the transfer is deleted
    Then the response status is 400
    And the error message is "This transfer can't be changed because its other account was deleted"
    When the account is fetched by ID
    Then the account balance is 800.0

  @TransactionEdit @Import
  Scenario: Transactions can be edited when imported history dips below zero
    Given a chequing account exists for "Imported Dip Owner"
    And these transactions have been imported:
      | date       | type       | amount | description |
      | 2026-01-05 | withdrawal | 25.00  | Bank fee    |
      | 2026-01-10 | deposit    | 100.00 | Pay         |
    When the transaction "Pay" is changed to category "Salary"
    Then the response status is 200
    When the transaction "Bank fee" is changed to amount 20.00
    Then the response status is 200
    And the account balance is 80.0

  @TransactionEdit @Import @RiskManagement
  Scenario: A change cannot push imported history further below zero
    Given a chequing account exists for "Deeper Dip Owner"
    And these transactions have been imported:
      | date       | type       | amount | description |
      | 2026-01-05 | withdrawal | 25.00  | Bank fee    |
      | 2026-01-10 | deposit    | 100.00 | Pay         |
    When the transaction "Bank fee" is changed to amount 30.00
    Then the response status is 400
    And the error message is "This change would overdraw the account"
    When the transaction "Pay" is deleted
    Then the response status is 400
    And the error message is "This change would overdraw the account"
    When the account is fetched by ID
    Then the account balance is 75.0

  @Smoke @TransactionUndo
  Scenario: A deleted transaction can be restored
    Given a chequing account exists for "Undo Owner"
    And 500.00 is deposited into the account with description "Pay"
    And 100.00 is deposited into the account with description "Bonus"
    When the transaction "Bonus" is deleted
    Then the response status is 204
    When the account is fetched by ID
    Then the account balance is 500.0
    When the deleted transaction is restored
    Then the response status is 200
    And the account balance is 600.0
    When the transaction history is fetched
    Then there are 2 transactions

  @TransactionUndo
  Scenario: Deleting and restoring a transfer changes both accounts
    Given a chequing account exists for "Transfer Undo Source"
    And a second chequing account exists for "Transfer Undo Target"
    And the account has been funded with 1000.00
    When 200.00 is transferred to the second account
    And the transfer is deleted
    Then the response status is 204
    And the second account's balance is 0.0
    When the account is fetched by ID
    Then the account balance is 1000.0
    When the deleted transaction is restored
    Then the response status is 200
    And the account balance is 800.0
    And the second account's balance is 200.0

  @TransactionUndo @RiskManagement
  Scenario: A transaction cannot be restored once the money has been spent
    Given a chequing account exists for "Undo Overdraw Owner"
    And 100.00 is deposited into the account with description "Pay"
    And 80.00 is withdrawn from the account with description "Shop"
    When the transaction "Shop" is deleted
    And 90.00 is withdrawn from the account
    And the deleted transaction is restored
    Then the response status is 409
    And the error message is "Restoring this transaction would overdraw the account"
    When the account is fetched by ID
    Then the account balance is 10.0

  @Smoke @Splits
  Scenario: A split transaction counts towards each of its categories
    Given a chequing account exists for "Split Owner"
    And the account has been funded with 1000.00
    And 120.00 is withdrawn from the account with description "Superstore"
    When the transaction "Superstore" is split into:
      | Groceries | 80.00 |
      | Household | 40.00 |
    Then the response status is 200
    And the account balance is 880.0
    When the monthly summary is fetched
    Then the monthly summary spending is 120.0
    And the monthly summary includes category "Groceries" with spending 80.0
    And the monthly summary includes category "Household" with spending 40.0

  @Splits
  Scenario: Removing a split goes back to the transaction's own category
    Given a chequing account exists for "Unsplit Owner"
    And the account has been funded with 1000.00
    And 120.00 is withdrawn from the account with category "Shopping"
    When the withdrawal is split into:
      | Groceries | 80.00 |
      | Household | 40.00 |
    And the withdrawal's split is removed
    Then the response status is 200
    When the monthly summary is fetched
    Then the monthly summary includes category "Shopping" with spending 120.0
    And the monthly summary spending is 120.0

  @Splits @Validation
  Scenario: A split must add up to the transaction
    Given a chequing account exists for "Bad Split Owner"
    And the account has been funded with 1000.00
    And 120.00 is withdrawn from the account with description "Superstore"
    When the transaction "Superstore" is split into:
      | Groceries | 80.00 |
      | Household | 30.00 |
    Then the response status is 400
    And the error message is "Split amounts must add up to the transaction total"

  @Splits @Validation
  Scenario: A split needs at least two categories
    Given a chequing account exists for "Single Split Owner"
    And the account has been funded with 1000.00
    And 120.00 is withdrawn from the account with description "Superstore"
    When the transaction "Superstore" is split into:
      | Groceries | 120.00 |
    Then the response status is 400
    And the error message is "A split needs at least two categories"

  @Splits @TransactionEdit
  Scenario: A split transaction's amount cannot change until its split is removed
    Given a chequing account exists for "Split Edit Owner"
    And the account has been funded with 1000.00
    And 120.00 is withdrawn from the account with description "Superstore"
    When the transaction "Superstore" is split into:
      | Groceries | 80.00 |
      | Household | 40.00 |
    And the transaction "Superstore" is changed to amount 200.00
    Then the response status is 400
    And the error message is "Remove this transaction's split before changing its amount"
    When the withdrawal's split is removed
    And the transaction "Superstore" is changed to amount 200.00
    Then the response status is 200
    When the monthly summary is fetched
    Then the monthly summary spending is 200.0
