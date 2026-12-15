package steps;

import config.ApiConfig;
import context.ScenarioContext;
import io.cucumber.datatable.DataTable;
import io.cucumber.java.en.Then;
import io.cucumber.java.en.When;
import io.restassured.RestAssured;
import io.restassured.http.ContentType;
import io.restassured.response.Response;
import io.restassured.specification.RequestSpecification;

import java.time.YearMonth;
import java.time.ZoneId;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.hamcrest.MatcherAssert.assertThat;
import static org.hamcrest.Matchers.closeTo;
import static org.hamcrest.Matchers.hasItem;
import static org.hamcrest.Matchers.is;

public class BudgetSteps {

    private final ScenarioContext ctx;

    public BudgetSteps(ScenarioContext ctx) {
        this.ctx = ctx;
    }

    @When("a {string} budget is saved with monthly limit {double}")
    public void aBudgetIsSavedWithMonthlyLimit(String category, double monthlyLimit) {
        Response response = saveBudget(category, monthlyLimit);
        ctx.setLastResponse(response);
        if (response.statusCode() == 200) {
            ctx.set("budgetId", response.jsonPath().getString("id"));
        }
    }

    @When("all budgets are listed")
    public void allBudgetsAreListed() {
        Response response = RestAssured
            .given(baseRequest())
            .when()
                .get(ApiConfig.BUDGETS_PATH)
            .then()
                .extract().response();
        ctx.setLastResponse(response);
    }

    @When("the budgets of {string} are listed from {string}")
    public void theBudgetsOfAreListedFrom(String month, String timeZone) {
        ctx.setLastResponse(RestAssured
            .given(monthRequest(month, timeZone))
            .when()
                .get(ApiConfig.BUDGETS_PATH)
            .then()
                .extract().response());
    }

    @When("the budgets are listed from {string}")
    public void theBudgetsAreListedFrom(String timeZone) {
        ctx.setLastResponse(RestAssured
            .given(baseRequest())
                .queryParam("timeZone", timeZone)
            .when()
                .get(ApiConfig.BUDGETS_PATH)
            .then()
                .extract().response());
    }

    @When("the {string} budget activity of {string} is opened from {string}")
    public void theBudgetActivityIsOpenedFrom(String category, String month, String timeZone) {
        theBudgetsOfAreListedFrom(month, timeZone);
        String budgetId = ctx.getLastResponse().jsonPath()
            .getString("find { it.category == '" + category + "' }.id");
        ctx.setLastResponse(RestAssured
            .given(monthRequest(month, timeZone))
            .when()
                .get(ApiConfig.BUDGETS_PATH + "/" + budgetId + "/activity")
            .then()
                .extract().response());
    }

    @Then("the budget activity shows:")
    public void theBudgetActivityShows(DataTable table) {
        assertThat(ctx.getLastResponse().statusCode(), is(200));
        for (List<String> row : table.asLists()) {
            Object actual = ctx.getLastResponse().jsonPath().get(row.get(0));
            if (actual instanceof Number number) {
                assertThat(row.get(0), number.doubleValue(), closeTo(Double.parseDouble(row.get(1)), 0.001));
            } else {
                assertThat(row.get(0), String.valueOf(actual), is(row.get(1)));
            }
        }
    }

    @When("a budget is saved without a category")
    public void aBudgetIsSavedWithoutACategory() {
        Map<String, Object> body = new HashMap<>();
        body.put("monthlyLimit", 100.0);
        Response response = RestAssured
            .given(baseRequest())
                .body(body)
            .when()
                .put(ApiConfig.BUDGETS_PATH)
            .then()
                .extract().response();
        ctx.setLastResponse(response);
    }

    @When("a budget is saved without a monthly limit")
    public void aBudgetIsSavedWithoutAMonthlyLimit() {
        Map<String, Object> body = new HashMap<>();
        body.put("category", "Groceries");
        Response response = RestAssured
            .given(baseRequest())
                .body(body)
            .when()
                .put(ApiConfig.BUDGETS_PATH)
            .then()
                .extract().response();
        ctx.setLastResponse(response);
    }

    @When("the saved budget is deleted")
    public void theSavedBudgetIsDeleted() {
        Response response = RestAssured
            .given(baseRequest())
            .when()
                .delete(ApiConfig.BUDGETS_PATH + "/" + ctx.getString("budgetId"))
            .then()
                .extract().response();
        ctx.setLastResponse(response);
    }

    @Then("the budget category is {string}")
    public void theBudgetCategoryIs(String category) {
        assertThat(ctx.getLastResponse().jsonPath().getString("category"), is(category));
    }

    @Then("the budget monthly limit is {double}")
    public void theBudgetMonthlyLimitIs(double monthlyLimit) {
        assertThat(ctx.getLastResponse().jsonPath().getDouble("monthlyLimit"), is(monthlyLimit));
    }

    @Then("the budget list includes category {string}")
    public void theBudgetListIncludesCategory(String category) {
        List<String> categories = ctx.getLastResponse().jsonPath().getList("category");
        assertThat(categories, hasItem(category));
    }

    @Then("the budget list has {int} budget")
    public void theBudgetListHasBudget(int count) {
        assertThat(ctx.getLastResponse().jsonPath().getList("$").size(), is(count));
    }

    @Then("the {string} budget current spending is {double}")
    public void theBudgetCurrentSpendingIs(String category, double expectedSpending) {
        List<Map<String, Object>> budgets = ctx.getLastResponse().jsonPath().getList("$");
        boolean match = budgets.stream().anyMatch(budget ->
            category.equals(budget.get("category")) &&
            Double.compare(((Number) budget.get("currentSpending")).doubleValue(), expectedSpending) == 0
        );
        assertThat("Expected budget current spending was not found", match, is(true));
    }

    private Response saveBudget(String category, double monthlyLimit) {
        Map<String, Object> body = new HashMap<>();
        body.put("category", category);
        body.put("monthlyLimit", monthlyLimit);

        return RestAssured
            .given(baseRequest())
                .body(body)
            .when()
                .put(ApiConfig.BUDGETS_PATH)
            .then()
                .extract().response();
    }

    /** A request for one month, as someone in the given time zone sees it: from their midnight to their midnight. */
    private RequestSpecification monthRequest(String month, String timeZone) {
        ZoneId zone = ZoneId.of(timeZone);
        YearMonth yearMonth = YearMonth.parse(month);
        return RestAssured
            .given(baseRequest())
                .queryParam("start", yearMonth.atDay(1).atStartOfDay(zone).toInstant().toString())
                .queryParam("end", yearMonth.plusMonths(1).atDay(1).atStartOfDay(zone).toInstant().toString())
                .queryParam("timeZone", timeZone);
    }

    private RequestSpecification baseRequest() {
        return RestAssured
            .given()
                .baseUri(ApiConfig.BASE_URL)
                .contentType(ContentType.JSON)
                .header("X-User-Id", ctx.getUserId())
                .header("X-Internal-Secret", ApiConfig.INTERNAL_SECRET);
    }
}
