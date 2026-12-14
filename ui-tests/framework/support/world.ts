import { World, IWorldOptions, setWorldConstructor } from "@cucumber/cucumber";
import { Browser, BrowserContext, Page } from "@playwright/test";

/**
 * BloomWorld extends Cucumber's World class to inject Playwright browser objects
 * into every scenario. Each scenario gets its own instance of this class,
 * so state is fully isolated between scenarios.
 */
export class BloomWorld extends World {
  browser!: Browser;
  context!: BrowserContext;
  page!: Page;
  accountIds: Record<string, string> = {};
  budgetIds: Record<string, string> = {};
  testUser!: {
    id: string;
    name: string;
    email: string;
  };
  registeredUser?: {
    email: string;
    password: string;
  };
  /** Lets a held-back history request finish, and waits for its reply. Set by the step that holds it. */
  releaseHeldHistoryRequest?: () => Promise<void>;
  /** Lets a held-back edit finish saving, and waits for the history reload after it. Set by the step that holds it. */
  releaseHeldEdit?: () => Promise<void>;
  downloadedFile?: {
    name: string;
    contents: string;
  };
  savedProfile?: {
    firstName: string;
    lastName: string;
    username: string;
    email: string;
  };


  constructor(options: IWorldOptions) {
    super(options);
  }
}

setWorldConstructor(BloomWorld);
