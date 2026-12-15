package steps;

import config.ApiConfig;
import context.ScenarioContext;
import io.cucumber.datatable.DataTable;
import io.cucumber.java.en.Then;
import io.cucumber.java.en.When;
import io.restassured.RestAssured;
import io.restassured.path.json.JsonPath;
import io.restassured.response.Response;

import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import java.util.function.Function;

import static org.hamcrest.MatcherAssert.assertThat;
import static org.hamcrest.Matchers.is;

public class ActivitySteps {

    private static final int MAX_ATTEMPTS = 20;

    private final ScenarioContext ctx;

    public ActivitySteps(ScenarioContext ctx) {
        this.ctx = ctx;
    }

    @When("the activity log is opened with {string}")
    public void theActivityLogIsOpenedWith(String query) {
        ctx.setLastResponse(fetch(ctx.getUserId(), query));
    }

    /** Each row is the type and the description of an event, in the order they are listed. */
    @Then("the activity log {string} shows:")
    public void theActivityLogShows(String query, DataTable table) {
        assertEventually(query, this::readEvents, table.asLists());
    }

    @Then("the activity log {string} counts {int} events in all")
    public void theActivityLogCounts(String query, int count) {
        // Wait for the background's events first, or a filter could be checked before they are all logged.
        assertEventually("search=budget for Dining", json -> json.getInt("total"), 1);
        assertEventually(query, json -> json.getInt("total"), count);
    }

    @Then("another user's activity log is empty")
    public void anotherUsersActivityLogIsEmpty() {
        assertThat(fetch("api-test-" + UUID.randomUUID(), "").jsonPath().getInt("total"), is(0));
    }

    /** Bloom writes the log after it has answered, so an event can take a moment to show up. */
    private <T> void assertEventually(String query, Function<JsonPath, T> read, T expected) {
        T actual = null;
        for (int attempt = 0; attempt < MAX_ATTEMPTS; attempt++) {
            Response response = fetch(ctx.getUserId(), query);
            assertThat(response.asString(), response.statusCode(), is(200));
            actual = read.apply(response.jsonPath());
            if (expected.equals(actual)) return;
            pause();
        }
        assertThat("activity log with \"" + query + "\"", actual, is(expected));
    }

    private List<List<String>> readEvents(JsonPath json) {
        List<String> types = json.getList("logs.type");
        List<String> descriptions = json.getList("logs.description");
        List<List<String>> events = new ArrayList<>();
        for (int index = 0; index < types.size(); index++) {
            events.add(List.of(types.get(index), descriptions.get(index)));
        }
        return events;
    }

    private void pause() {
        try {
            Thread.sleep(100);
        } catch (InterruptedException interrupted) {
            Thread.currentThread().interrupt();
        }
    }

    private Response fetch(String userId, String query) {
        return RestAssured
            .given()
                .baseUri(ApiConfig.BASE_URL)
                .header("X-User-Id", userId)
                .header("X-Internal-Secret", ApiConfig.INTERNAL_SECRET)
                .get(ApiConfig.ACTIVITY_PATH + (query.isEmpty() ? "" : "?" + query));
    }
}
