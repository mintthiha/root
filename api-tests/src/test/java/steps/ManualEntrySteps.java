package steps;

import config.ApiConfig;
import context.ScenarioContext;
import io.cucumber.java.en.When;
import io.restassured.RestAssured;
import io.restassured.http.ContentType;

import java.util.Map;

public class ManualEntrySteps {

    private final ScenarioContext ctx;

    public ManualEntrySteps(ScenarioContext ctx) {
        this.ctx = ctx;
    }

    @When("a manual entry is added with amount {double} and date {string}")
    public void aManualEntryIsAdded(double amount, String date) {
        ctx.setLastResponse(
            RestAssured
                .given()
                    .baseUri(ApiConfig.BASE_URL)
                    .contentType(ContentType.JSON)
                    .header("X-User-Id", ctx.getUserId())
                    .header("X-Internal-Secret", ApiConfig.INTERNAL_SECRET)
                    .body(Map.of("name", "Car", "type", "ASSET", "amount", amount, "date", date))
                .when()
                    .post(ApiConfig.MANUAL_ENTRIES_PATH)
                .then()
                    .extract().response());
    }
}
