@Bloom @Transactions
Feature: Editing, Deleting and Splitting Transactions

  Background:
    Given the user is on the dashboard
    And a "CHEQUING" account exists for "Changes Owner"

  @Smoke @TransactionEdit
  Scenario: Editing a transaction updates the balance
    When the user opens the account for "Changes Owner"
    And the user deposits 600 with description "Big pay"
    And the user changes the amount of "Big pay" to "750"
    Then a confirmation toast "Transaction updated" is shown
    And the available balance shows "$750.00"

  @TransactionEdit
  Scenario: Cancelling an edit changes nothing
    When the user opens the account for "Changes Owner"
    And the user deposits 600 with description "Big pay"
    And the user types amount "750" for "Big pay" but cancels
    Then the transaction "Big pay" is listed
    And the available balance shows "$600.00"

  @TransactionEdit
  Scenario: An edit that would overdraw the account shows why it failed
    When the user opens the account for "Changes Owner"
    And the user deposits 600 with description "Big pay"
    And the user withdraws 500 with description "Car repair"
    And the user changes the amount of "Big pay" to "100"
    Then a confirmation toast "This change would overdraw the account" is shown
    And the available balance shows "$100.00"

  # Known Bloom bug: saving an edit drops the seconds, which can move a transaction before the deposit that paid for it. Remove @Pending once it is fixed.
  @Smoke @TransactionEdit @Pending
  Scenario: Editing a transfer updates both accounts
    Given a "CHEQUING" account exists for "Other Owner"
    When the user opens the account for "Changes Owner"
    And the user deposits 600
    And the user transfers 200 to "Other Owner"'s account
    And the user changes the amount of "Transfer" to "350"
    Then the available balance shows "$250.00"
    When the user returns to the dashboard
    And the user opens the account for "Other Owner"
    Then the available balance shows "$350.00"

  # Known Bloom bug: the reload after the save uses the old filter. Remove @Pending once it is fixed.
  @TransactionEdit @Pending
  Scenario: Changing the filter while an edit is saving keeps the new filter's results
    When the user opens the account for "Changes Owner"
    And the user deposits 600 with description "Big pay"
    And the user withdraws 100 with description "Car repair"
    And saving an edit is slow
    And the user changes the amount of "Big pay" to "750"
    And the user filters the history by type "Withdrawal"
    Then the transaction "Big pay" is no longer listed
    When the slow edit finally finishes saving
    Then the available balance shows "$650.00"
    And the transaction "Car repair" is listed
    And the transaction "Big pay" is no longer listed

  # Known Bloom bug: saving an edit clears the description. Remove @Pending once it is fixed.
  @TransactionEdit @Import @Pending
  Scenario: Editing an imported transaction keeps its description
    When the user opens the account for "Changes Owner"
    And the user chooses this CSV file to import:
      """
      date,type,amount,description
      2026-01-10,deposit,100.00,Birthday money
      """
    And the user confirms the import
    And the user changes the amount of "Birthday money" to "120"
    Then the available balance shows "$120.00"
    And the transaction "Birthday money" is listed

  @Smoke @TransactionUndo
  Scenario: Undo brings back a deleted transaction
    When the user opens the account for "Changes Owner"
    And the user deposits 600 with description "Big pay"
    And the user deposits 200 with description "Bonus"
    And the user deletes the transaction "Bonus"
    Then the available balance shows "$600.00"
    When the user clicks Undo on the "Transaction deleted" toast
    Then a confirmation toast "Transaction restored" is shown
    And the transaction "Bonus" is listed
    And the available balance shows "$800.00"

  @Smoke @TransactionUndo
  Scenario: Undo brings back a deleted account with its money
    When the user opens the account for "Changes Owner"
    And the user deposits 600
    And the user deletes the account
    And the user clicks Undo on the "Changes Owner deleted" toast
    Then a confirmation toast "Changes Owner restored" is shown
    When the user opens the account for "Changes Owner"
    Then the available balance shows "$600.00"

  @Smoke @Splits
  Scenario: Splitting a transaction, then removing the split
    When the user opens the account for "Changes Owner"
    And the user deposits 1000
    And the user withdraws 120 with category "Groceries"
    And the user splits "Groceries" into "Groceries" for "80" and "Shopping" for "40"
    And the user saves the split
    Then a confirmation toast "Split into 2 categories" is shown
    And the transaction "Split · 2 categories" is listed
    When the user removes the split from "Split · 2 categories"
    Then a confirmation toast "Split removed" is shown
    And the transaction "Split · 2 categories" is no longer listed

  @Splits
  Scenario: A split that does not add up is refused until it is fixed
    When the user opens the account for "Changes Owner"
    And the user deposits 1000
    And the user withdraws 120 with category "Groceries"
    And the user splits "Groceries" into "Groceries" for "80" and "Shopping" for "30"
    Then the split shows "$10.00 remaining of $120.00"
    When the user saves the split
    Then a confirmation toast "Splits must add up to $120.00" is shown
    When the user fixes the split automatically
    Then the split shows "Fully allocated: $120.00"
    When the user saves the split
    Then a confirmation toast "Split into 2 categories" is shown
