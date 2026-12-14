package steps;

import config.ApiConfig;
import context.ScenarioContext;
import io.cucumber.java.en.*;
import io.restassured.RestAssured;
import io.restassured.http.ContentType;
import io.restassured.specification.RequestSpecification;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import static org.hamcrest.MatcherAssert.assertThat;
import static org.hamcrest.Matchers.*;

public class CategorySteps {

    private final ScenarioContext ctx;
    private final String otherUserId = "api-test-" + UUID.randomUUID();

    public CategorySteps(ScenarioContext ctx) {
        this.ctx = ctx;
    }

    @Given("there is a budget for {string}")
    public void thereIsABudgetFor(String category) {
        createBudget(ctx.getUserId(), category);
    }

    @Given("another user has a budget for {string}")
    public void anotherUserHasABudgetFor(String category) {
        createBudget(otherUserId, category);
    }

    @Given("the category {string} has a budget, a recurring payment and an auto-categorize rule")
    public void theCategoryIsUsedEverywhere(String category) {
        createBudget(ctx.getUserId(), category);
        baseRequest(ctx.getUserId())
            .body(Map.of(
                "accountId", ctx.getString("accountId"),
                "name", "Weekly shop",
                "type", "WITHDRAWAL",
                "amount", 50.0,
                "category", category,
                "frequency", "WEEKLY",
                "startDate", Instant.now().plus(7, ChronoUnit.DAYS).truncatedTo(ChronoUnit.MILLIS).toString()))
            .post(ApiConfig.RECURRING_PATH)
            .then().statusCode(201);
        baseRequest(ctx.getUserId())
            .body(Map.of("merchant", "Superstore", "category", category))
            .put(ApiConfig.CATEGORIZATION_RULES_PATH)
            .then().statusCode(anyOf(is(200), is(201)));
    }

    /** Sends the category's color and icon as they are, because Bloom replaces all of its details. */
    @When("the category {string} is renamed to {string}")
    public void theCategoryIsRenamedTo(String name, String newName) {
        Map<String, Object> category = baseRequest(ctx.getUserId())
            .get(ApiConfig.CATEGORIES_PATH)
            .jsonPath().param("name", name).getMap("find { it.name == name }");
        ctx.setLastResponse(
            baseRequest(ctx.getUserId())
                .body(Map.of("name", newName, "color", category.get("color"), "icon", category.get("icon")))
                .patch(ApiConfig.CATEGORIES_PATH + "/" + category.get("id")));
    }

    @Then("the budget, recurring payment and auto-categorize rule use the category {string}")
    public void everythingUsesTheCategory(String category) {
        assertThat(namesUsed(ctx.getUserId(), ApiConfig.BUDGETS_PATH), contains(category));
        assertThat(namesUsed(ctx.getUserId(), ApiConfig.RECURRING_PATH), contains(category));
        assertThat(namesUsed(ctx.getUserId(), ApiConfig.CATEGORIZATION_RULES_PATH), contains(category));
    }

    @Then("the other user still has a budget for {string}")
    public void theOtherUserStillHasABudgetFor(String category) {
        assertThat(namesUsed(otherUserId, ApiConfig.BUDGETS_PATH), contains(category));
    }

    @Then("the category {string} still exists")
    public void theCategoryStillExists(String name) {
        List<String> names = baseRequest(ctx.getUserId()).get(ApiConfig.CATEGORIES_PATH).jsonPath().getList("name");
        assertThat(names, hasItem(name));
    }

    private List<String> namesUsed(String userId, String path) {
        return baseRequest(userId).get(path).jsonPath().getList("category");
    }

    private void createBudget(String userId, String category) {
        baseRequest(userId)
            .body(Map.of("category", category, "monthlyLimit", 300.0))
            .put(ApiConfig.BUDGETS_PATH)
            .then().statusCode(200);
    }

    private RequestSpecification baseRequest(String userId) {
        return RestAssured
            .given()
                .baseUri(ApiConfig.BASE_URL)
                .contentType(ContentType.JSON)
                .header("X-User-Id", userId)
                .header("X-Internal-Secret", ApiConfig.INTERNAL_SECRET);
    }
}
