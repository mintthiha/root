@UI @Auth @Login @Unauthenticated
Feature: Email Login

  @Smoke
  Scenario: Returning user signs out and back in
    Given a visitor has already registered
    And the visitor is on the login page
    When the visitor signs in with their email and password
    And the user completes onboarding with first name "Maya"
    And the user signs out
    Then the user is redirected to the login page
    When the visitor signs in with their email and password
    Then the dashboard greeting says "Good morning, Maya."

  Scenario: Signing out ends the session
    Given a visitor has already registered
    And the visitor is on the login page
    When the visitor signs in with their email and password
    And the user signs out
    And the user visits the home page
    Then the user is redirected to the login page

  @Validation
  Scenario: A wrong password is rejected
    Given a visitor has already registered
    And the visitor is on the login page
    When the visitor signs in with the wrong password
    Then the login error "Invalid email or password. Please try again." is visible
    And the user is redirected to the login page

  @Validation
  Scenario: An unknown email gets the same message as a wrong password
    Given the visitor is on the login page
    When the visitor signs in with an email that was never registered
    Then the login error "Invalid email or password. Please try again." is visible
    And the user is redirected to the login page

  @Smoke @RememberMe
  Scenario: Remembered user signs back in without a password
    Given a visitor has already registered
    And the visitor is on the login page
    When the visitor signs in and asks to be remembered
    And the user completes onboarding with first name "Noor"
    And the user signs out
    And the visitor continues as the remembered user
    Then the dashboard greeting says "Good morning, Noor."

  @RememberMe
  Scenario: Forgetting a remembered user removes the saved sign-in
    Given a visitor has already registered
    And the visitor is on the login page
    When the visitor signs in and asks to be remembered
    And the user signs out
    And the visitor chooses to forget the remembered user
    Then the remembered user is not offered
    When the visitor reloads the login page
    Then the remembered user is not offered

  Scenario: Signed-in user is sent away from the login page
    Given a visitor has already registered
    And the visitor is on the login page
    When the visitor signs in with their email and password
    And the user opens the login page
    Then the user is taken to the home page

  @Smoke @Demo
  Scenario: Visitor tries the demo without signing in
    Given the visitor is on the login page
    When the visitor starts the demo
    Then the dashboard greeting says "Good morning, Alex."
