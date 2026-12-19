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
import java.util.UUID;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.CyclicBarrier;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;
import java.util.stream.IntStream;

import static org.hamcrest.MatcherAssert.assertThat;
import static org.hamcrest.Matchers.closeTo;
import static org.hamcrest.Matchers.hasItem;
import static org.hamcrest.Matchers.is;
import static org.hamcrest.Matchers.notNullValue;
import static org.hamcrest.Matchers.oneOf;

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
        ctx.set("deletedBudgetId", ctx.getString("budgetId"));
        Response response = RestAssured
            .given(baseRequest())
            .when()
                .delete(ApiConfig.BUDGETS_PATH + "/" + ctx.getString("budgetId"))
            .then()
                .extract().response();
        ctx.setLastResponse(response);
    }

    @When("the deleted budget is restored")
    public void theDeletedBudgetIsRestored() {
        ctx.setLastResponse(RestAssured
            .given(baseRequest())
            .when()
                .post(ApiConfig.BUDGETS_PATH + "/" + ctx.getString("deletedBudgetId") + "/restore")
            .then()
                .extract().response());
    }

    @When("rollover is turned {word} for the {string} budget")
    public void rolloverIsTurned(String state, String category) {
        assertThat(state, is(oneOf("on", "off")));
        setRollover(category, state.equals("on"));
        assertThat(ctx.getLastResponse().statusCode(), is(200));
    }

    @When("rollover is set to {string} for the {string} budget")
    public void rolloverIsSetToText(String value, String category) {
        setRollover(category, value);
    }

    @When("{double} is moved from the {string} budget to the {string} budget")
    public void moneyIsMoved(double amount, String from, String to) {
        ctx.setLastResponse(moveMoney(moveBody(budgetId(from), budgetId(to), amount)));
    }

    @When("{double} is moved from the {string} budget to the {string} budget in {string}")
    public void moneyIsMovedInMonth(double amount, String from, String to, String month) {
        Map<String, Object> body = moveBody(budgetId(from), budgetId(to), amount);
        body.put("month", month);
        ctx.setLastResponse(moveMoney(body));
    }

    @When("{double} is moved from the {string} budget to another user's budget")
    public void moneyIsMovedToAnotherUsersBudget(double amount, String from) {
        String otherBudgetId = RestAssured
            .given()
                .baseUri(ApiConfig.BASE_URL)
                .contentType(ContentType.JSON)
                .header("X-User-Id", "api-test-" + UUID.randomUUID())
                .header("X-Internal-Secret", ApiConfig.INTERNAL_SECRET)
                .body(Map.of("category", "Groceries", "monthlyLimit", 100.0))
            .when()
                .put(ApiConfig.BUDGETS_PATH)
            .then()
                .statusCode(200)
                .extract().path("id");
        ctx.setLastResponse(moveMoney(moveBody(budgetId(from), otherBudgetId, amount)));
    }

    /**
     * Two tabs, or a double click. Each thread opens its connection first and then waits for the others,
     * because slow first connections would spread the moves out and hide a race.
     */
    @When("{int} moves of {double} from the {string} budget to the {string} budget are made at once")
    public void movesAreMadeAtOnce(int count, double amount, String from, String to) {
        Map<String, Object> body = moveBody(budgetId(from), budgetId(to), amount);
        CyclicBarrier everyoneReady = new CyclicBarrier(count);
        ExecutorService pool = Executors.newFixedThreadPool(count);
        try {
            List<CompletableFuture<Integer>> moves = IntStream.range(0, count)
                .mapToObj(i -> CompletableFuture.supplyAsync(() -> {
                    RestAssured.given(baseRequest()).get(ApiConfig.BUDGETS_PATH);
                    awaitOthers(everyoneReady);
                    return moveMoney(body).statusCode();
                }, pool))
                .toList();
            ctx.set("moveStatuses", moves.stream().map(CompletableFuture::join).toList());
        } finally {
            pool.shutdown();
        }
    }

    @Then("only {int} of the moves succeeded")
    public void onlySomeMovesSucceeded(int expected) {
        List<Integer> statuses = ctx.get("moveStatuses");
        assertThat("Statuses were " + statuses, statuses.stream().filter(status -> status == 200).count(), is((long) expected));
    }

    /** Each row is a field of the listed budget and the value it should have. */
    @Then("the {string} budget shows:")
    public void theBudgetShows(String category, DataTable table) {
        Map<String, Object> budget = ctx.getLastResponse().jsonPath()
            .param("category", category).getMap("find { it.category == category }");
        assertThat("Budget " + category + " is not listed", budget, is(notNullValue()));
        for (List<String> row : table.asLists()) {
            Object actual = budget.get(row.get(0));
            if (actual instanceof Number number) {
                assertThat(category + " " + row.get(0), number.doubleValue(), closeTo(Double.parseDouble(row.get(1)), 0.001));
            } else {
                assertThat(category + " " + row.get(0), String.valueOf(actual), is(row.get(1)));
            }
        }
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

    private static void awaitOthers(CyclicBarrier barrier) {
        try {
            barrier.await(30, TimeUnit.SECONDS);
        } catch (Exception e) {
            throw new IllegalStateException("The moves could not be started together", e);
        }
    }

    private String budgetId(String category) {
        String id = RestAssured.given(baseRequest()).get(ApiConfig.BUDGETS_PATH)
            .jsonPath().param("category", category).getString("find { it.category == category }.id");
        assertThat("No budget for " + category, id, is(notNullValue()));
        return id;
    }

    private void setRollover(String category, Object enabled) {
        ctx.setLastResponse(RestAssured
            .given(baseRequest())
                .body(Map.of("enabled", enabled))
            .when()
                .patch(ApiConfig.BUDGETS_PATH + "/" + budgetId(category) + "/rollover")
            .then()
                .extract().response());
    }

    private Map<String, Object> moveBody(String fromBudgetId, String toBudgetId, double amount) {
        Map<String, Object> body = new HashMap<>();
        body.put("fromBudgetId", fromBudgetId);
        body.put("toBudgetId", toBudgetId);
        body.put("amount", amount);
        return body;
    }

    private Response moveMoney(Map<String, Object> body) {
        return RestAssured
            .given(baseRequest())
                .body(body)
            .when()
                .post(ApiConfig.BUDGETS_PATH + "/move")
            .then()
                .extract().response();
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
