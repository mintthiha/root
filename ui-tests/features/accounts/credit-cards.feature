@UI @Accounts @CreditCards
Feature: Credit Card Tools

  @Smoke
  Scenario: The payoff planner compares ways to pay off a card
    Given the user is on the dashboard
    And a "CREDIT" account exists for "Lena Cole"
    And the card of "Lena Cole" has these charges:
      | amount | category |
      | 1000   | Shopping |
    When the user opens the account for "Lena Cole"
    And the user plans to pay 100 a month at 12% interest
    Then the payoff plan "Minimum payment" says "Paid off in 4 yr 4 mo · $283.47 total interest"
    And the payoff plan "Your payment" says "Paid off in 11 months · $58.98 total interest"
    And the payoff plan "+$50/month" says "Paid off in 7 months · $40.11 total interest"
    And the payoff planner shows "than the minimum saves $224.49 in interest and gets you debt-free 41 months sooner."

  Scenario: A payment that only covers the interest never pays off the card
    Given the user is on the dashboard
    And a "CREDIT" account exists for "Marco Cole"
    And the card of "Marco Cole" has these charges:
      | amount | category |
      | 3000   | Shopping |
    When the user opens the account for "Marco Cole"
    And the user plans to pay 75 a month at 30% interest
    Then the payoff plan "Your payment" says "Payment is less than monthly interest"
    And the payoff plan "+$50/month" says "Paid off in"

  Scenario: A card without a balance has nothing to pay off
    Given the user is on the dashboard
    And a "CREDIT" account exists for "Nadia Cole"
    When the user opens the account for "Nadia Cole"
    Then the payoff planner shows "No outstanding balance — this card is paid off."

  @Smoke
  Scenario: The rewards estimator counts charges but not payments
    Given the user is on the dashboard
    And a "CREDIT" account exists for "Oscar Cole"
    And the card of "Oscar Cole" has these charges:
      | amount | category  |
      | 100    | Groceries |
      | 50     | Dining    |
      | 20     | Transport |
      | 30     |           |
    And 40 has been paid to the card of "Oscar Cole"
    When the user opens the account for "Oscar Cole"
    And the user opens the rewards estimator
    Then the estimated rewards are "200 pts" for "4 charges · $200.00 spent"
    When the user chooses the card program "Travel Card"
    Then the estimated rewards are "390 pts" for "4 charges · $200.00 spent"
    When the user chooses the card program "Smart Cash Back"
    Then the estimated rewards are "$5.20" for "4 charges · $200.00 spent"

  Scenario: A card program of the user's own is kept, and can be brought back after deleting it
    Given the user is on the dashboard
    And a "CREDIT" account exists for "Petra Cole"
    And the card of "Petra Cole" has these charges:
      | amount | category  |
      | 100    | Groceries |
      | 100    | Dining    |
    When the user opens the account for "Petra Cole"
    And the user opens the rewards estimator
    And the user adds the card program "My Card" with 1 point per dollar and 4 for "Groceries"
    Then the estimated rewards are "500 pts" for "2 charges · $200.00 spent"
    When the user opens the account for "Petra Cole"
    And the user opens the rewards estimator
    And the user chooses the card program "My Card"
    Then the estimated rewards are "500 pts" for "2 charges · $200.00 spent"
    When the user deletes the card program
    Then the estimated rewards are "200 pts" for "2 charges · $200.00 spent"
    When the user clicks Undo on the "Template deleted" toast
    Then the estimated rewards are "500 pts" for "2 charges · $200.00 spent"
