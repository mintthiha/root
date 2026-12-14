@Bloom @ManualEntries
Feature: Assets and Liabilities Outside Bloom

  Background:
    Given the user is on the dashboard

  @Smoke
  Scenario: The page explains itself when there is nothing yet
    When the user visits the manual entries page
    Then the manual entries page shows "No entries yet. Add a student loan, mortgage, or other asset above."

  @Smoke
  Scenario: Adding an asset and a liability works out the net
    When the user visits the manual entries page
    And the user adds the asset "Car" worth "8000"
    Then a confirmation toast "Car added" is shown
    When the user adds the liability "Student Loan" worth "5000.50"
    Then a confirmation toast "Student Loan added" is shown
    And the manual entry "Car" shows "$8,000.00"
    And the manual entry "Student Loan" shows "$5,000.50"
    And the net of the manual entries is "+$2,999.50"

  @Smoke
  Scenario: Manual entries count towards net worth
    Given a "CHEQUING" account exists for "Cash Owner"
    When the user opens the account for "Cash Owner"
    And the user deposits 1000
    And the user visits the manual entries page
    And the user adds the asset "Car" worth "8000"
    And a confirmation toast "Car added" is shown
    And the user adds the liability "Student Loan" worth "3000"
    And a confirmation toast "Student Loan added" is shown
    And the user returns to the dashboard
    Then the dashboard net worth is "$6,000.00"

  @Validation
  Scenario: An entry needs a name and an amount
    When the user visits the manual entries page
    And the user adds the asset "Car" worth ""
    Then a confirmation toast "Name and a positive amount are required." is shown
    And the manual entry "Car" is not listed

  Scenario: Editing an entry is saved
    When the user visits the manual entries page
    And the user adds the liability "Student Loan" worth "5000"
    And the user changes the manual entry "Student Loan" to "Tuition Loan" worth "4200"
    Then a confirmation toast "Tuition Loan updated" is shown
    And the net of the manual entries is "-$4,200.00"
    When the user visits the manual entries page
    Then the manual entry "Tuition Loan" shows "$4,200.00"
    And the manual entry "Student Loan" is not listed

  Scenario: Cancelling an edit changes nothing
    When the user visits the manual entries page
    And the user adds the liability "Student Loan" worth "5000"
    And the user types "Wrong" worth "1" for the manual entry "Student Loan" but cancels
    Then the manual entry "Student Loan" shows "$5,000.00"

  @Smoke
  Scenario: Undo brings back a deleted entry
    When the user visits the manual entries page
    And the user adds the asset "Car" worth "8000"
    And the user adds the asset "Boat" worth "2000"
    And the user deletes the manual entry "Boat"
    Then the manual entry "Boat" is not listed
    And the net of the manual entries is "+$8,000.00"
    When the user clicks Undo on the "Asset deleted" toast
    Then a confirmation toast "Asset restored" is shown
    And the manual entry "Boat" shows "$2,000.00"
    And the net of the manual entries is "+$10,000.00"

  Scenario: Several entries can be deleted, and restored, at once
    When the user visits the manual entries page
    And the user adds the asset "Car" worth "8000"
    And the user adds the asset "Boat" worth "2000"
    And the user adds the liability "Student Loan" worth "5000"
    And the user selects all manual assets
    Then the manual entries page shows "2 entries selected"
    When the user deletes the 2 selected manual entries
    Then the manual entry "Car" is not listed
    And the manual entry "Boat" is not listed
    And the manual entry "Student Loan" shows "$5,000.00"
    When the user clicks Undo on the "2 entries deleted" toast
    Then a confirmation toast "2 entries restored" is shown
    And the net of the manual entries is "+$5,000.00"

  # Known Bloom bug: the deleted entry stays selected, so a later bulk delete fails halfway: it removes
  # the other entries but shows an error and no Undo. Remove @Pending once it is fixed.
  @Pending
  Scenario: Deleting a selected entry also deselects it
    When the user visits the manual entries page
    And the user adds the asset "Car" worth "8000"
    And the user adds the asset "Boat" worth "2000"
    And the user selects the manual entry "Boat"
    And the user deletes the manual entry "Boat"
    Then the manual entry "Boat" is not listed
    And no manual entries are selected
