@Bloom @Auth
Feature: Email and Password Sign-In

  @Smoke @Registration
  Scenario: Register an account and sign in with it
    When a visitor registers with a new email and password "correct-horse-1"
    Then the response status is 201
    And the response identifies the registered user
    And the response does not contain a password
    When the registered user signs in with password "correct-horse-1"
    Then the response status is 200
    And the response identifies the registered user

  @Registration
  Scenario: Email is not case sensitive
    Given a registered user with password "correct-horse-1"
    When the registered user signs in with their email in upper case and password "correct-horse-1"
    Then the response status is 200
    And the response identifies the registered user

  @Registration @Validation
  Scenario: An email can only be registered once
    Given a registered user with password "correct-horse-1"
    When a visitor registers with the same email and password "another-pass-2"
    Then the response status is 409
    And the error message is "An account with this email already exists"

  @Registration @Validation
  Scenario: A password shorter than 8 characters is rejected
    When a visitor registers with a new email and password "short-1"
    Then the response status is 400
    And the error message is "password must be at least 8 characters"

  @Registration @Validation
  Scenario: Registering without an email is rejected
    When a visitor registers without an email
    Then the response status is 400
    And the error message is "email must be a string"

  @Registration @Validation
  Scenario: Registering without a password is rejected
    When a visitor registers without a password
    Then the response status is 400
    And the error message is "password must be a string"

  @Registration @RiskManagement
  Scenario: One visitor cannot keep registering accounts
    Given a visitor has used up their 10 registration attempts
    When a visitor registers with a new email and password "correct-horse-1"
    Then the response status is 429
    And the error message is "Too many accounts created from your network. Please try again later."

  @Smoke @Login @Validation
  Scenario: A wrong password is rejected
    Given a registered user with password "correct-horse-1"
    When the registered user signs in with password "wrong-password"
    Then the response status is 401
    And the error message is "Invalid email or password"

  @Login @Validation
  Scenario: An unknown email gets the same answer as a wrong password
    When someone signs in with an email that was never registered
    Then the response status is 401
    And the error message is "Invalid email or password"

  @Login @RiskManagement
  Scenario: Repeated wrong passwords lock the email, even for the right password
    Given a registered user with password "correct-horse-1"
    When the registered user signs in 10 times with password "wrong-password"
    Then the response status is 401
    When the registered user signs in with password "correct-horse-1"
    Then the response status is 429
    And the error message is "Too many sign-in attempts. Please wait 15 minutes and try again."

  @Login @RiskManagement
  Scenario: Sign-in is refused without the internal secret
    Given a registered user with password "correct-horse-1"
    When the registered user signs in without the internal secret
    Then the response status is 401
    And the error message is "Unauthorized"

  @Smoke @Login @RememberMe
  Scenario: A saved sign-in works without the password
    Given a registered user with password "correct-horse-1"
    When a saved sign-in is requested with password "correct-horse-1"
    Then the response status is 200
    And the saved sign-in lasts about 30 days
    When the saved sign-in is used
    Then the response status is 200
    And the response identifies the registered user

  @Login @RememberMe @Validation
  Scenario: A saved sign-in is not issued for a wrong password
    Given a registered user with password "correct-horse-1"
    When a saved sign-in is requested with password "wrong-password"
    Then the response status is 401
    And the error message is "Invalid email or password"
    And the response does not contain a token

  @Login @RememberMe
  Scenario: A saved sign-in stops working once it is revoked
    Given a registered user with password "correct-horse-1"
    And a saved sign-in is requested with password "correct-horse-1"
    When the saved sign-in is revoked
    Then the response status is 204
    When the saved sign-in is used
    Then the response status is 401
    And the error message is "Saved sign-in has expired"

  @Login @RememberMe @Validation
  Scenario: An unknown saved sign-in is rejected
    When an unknown saved sign-in is used
    Then the response status is 401
    And the error message is "Saved sign-in has expired"

  @Smoke @Demo
  Scenario: The demo signs a visitor into a ready-made account
    When a visitor starts a demo
    Then the response status is 201
    When the saved sign-in is used
    Then the response status is 200
    And the signed-in user has a profile named "Alex"
    And the signed-in user has 3 accounts

  @Registration @Validation
  Scenario Outline: Registering with "<email>" is rejected
    When a visitor registers with the email "<email>"
    Then the response status is 400
    And the error message is "Enter a valid email address"

    Examples:
      | email           |
      | not-an-email    |
      | jane@           |
      | jane@example    |
      | @example.com    |
