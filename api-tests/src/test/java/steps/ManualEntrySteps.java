package steps;

import config.ApiConfig;
import context.ScenarioContext;
import io.cucumber.java.en.*;
import io.restassured.RestAssured;
import io.restassured.http.ContentType;
import io.restassured.path.json.JsonPath;
import io.restassured.response.Response;
import io.restassured.specification.RequestSpecification;

import java.util.Map;
import java.util.UUID;

import static org.hamcrest.MatcherAssert.assertThat;
import static org.hamcrest.Matchers.*;

public class ManualEntrySteps {

    private final ScenarioContext ctx;

    public ManualEntrySteps(ScenarioContext ctx) {
        this.ctx = ctx;
    }

    @When("a manual entry is added with amount {double} and date {string}")
    public void aManualEntryIsAdded(double amount, String date) {
        Response response = baseRequest(ctx.getUserId())
            .body(Map.of("name", "Car", "type", "ASSET", "amount", amount, "date", date))
            .post(ApiConfig.MANUAL_ENTRIES_PATH);
        ctx.setLastResponse(response);
        if (response.statusCode() == 201) {
            ctx.set("manualEntryId", response.jsonPath().getString("id"));
        }
    }

    @When("the manual entry is changed to {string} with amount {double} and date {string}")
    public void theManualEntryIsChanged(String name, double amount, String date) {
        ctx.setLastResponse(changeEntry(ctx.getUserId(), name, amount, date));
    }

    @When("another user changes the manual entry")
    public void anotherUserChangesTheManualEntry() {
        ctx.setLastResponse(changeEntry(anotherUserId(), "Stolen car", 1.0, "2026-01-01"));
    }

    @When("the manual entry is deleted")
    public void theManualEntryIsDeleted() {
        ctx.setLastResponse(deleteEntry(ctx.getUserId()));
    }

    @When("another user deletes the manual entry")
    public void anotherUserDeletesTheManualEntry() {
        ctx.setLastResponse(deleteEntry(anotherUserId()));
    }

    @When("the manual entry is restored")
    public void theManualEntryIsRestored() {
        ctx.setLastResponse(baseRequest(ctx.getUserId())
            .post(ApiConfig.MANUAL_ENTRIES_PATH + "/" + ctx.getString("manualEntryId") + "/restore"));
    }

    @Then("the only manual entry is {string} with amount {double} and date {string}")
    public void theOnlyManualEntryIs(String name, double amount, String date) {
        JsonPath entries = listEntries();
        assertThat(entries.getList("name"), contains(name));
        assertThat(entries.getDouble("[0].amount"), is(amount));
        assertThat(entries.getString("[0].date"), is(date));
    }

    @Then("there are no manual entries")
    public void thereAreNoManualEntries() {
        assertThat(listEntries().getList("$"), is(empty()));
    }

    private JsonPath listEntries() {
        Response response = baseRequest(ctx.getUserId()).get(ApiConfig.MANUAL_ENTRIES_PATH);
        assertThat(response.statusCode(), is(200));
        return response.jsonPath();
    }

    private Response changeEntry(String userId, String name, double amount, String date) {
        return baseRequest(userId)
            .body(Map.of("name", name, "amount", amount, "date", date))
            .patch(ApiConfig.MANUAL_ENTRIES_PATH + "/" + ctx.getString("manualEntryId"));
    }

    private Response deleteEntry(String userId) {
        return baseRequest(userId).delete(ApiConfig.MANUAL_ENTRIES_PATH + "/" + ctx.getString("manualEntryId"));
    }

    private String anotherUserId() {
        return "api-test-" + UUID.randomUUID();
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
