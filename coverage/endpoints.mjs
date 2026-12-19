// Compares the endpoints Bloom's backend defines with the ones the API step definitions call.
// Both are read from source, so a new Bloom endpoint shows up here without any upkeep.

import fs from "node:fs";
import path from "node:path";

const MAX_DEPTH = 6;
/** Stands for a part of a path that is only known while the tests run, such as an id. */
const UNKNOWN = "{}";

/** Lists Bloom's /api endpoints as "METHOD /path". */
export function findBloomEndpoints(bloomDir) {
  const sourceDir = path.join(bloomDir, "backend/src");
  const app = fs.readFileSync(path.join(sourceDir, "app.ts"), "utf8");
  const endpoints = [];
  for (const [, router, file] of app.matchAll(/import (\w+) from "\.\/(routes\/\w+)"/g)) {
    const mount = new RegExp(`app\\.use\\("([^"]+)",[^;]*\\b${router}\\)`).exec(app);
    if (!mount) continue;
    const source = fs.readFileSync(path.join(sourceDir, `${file}.ts`), "utf8");
    for (const [, method, route] of source.matchAll(/router\.(get|post|put|patch|delete)\(\s*"([^"]*)"/g)) {
      endpoints.push(`${method.toUpperCase()} ${mount[1]}${route === "/" ? "" : route}`);
    }
  }
  return endpoints;
}

/** Returns the index just after the bracket that closes the one at `start`, ignoring brackets in strings. */
function findClosing(source, start) {
  let depth = 0;
  for (let index = start; index < source.length; index++) {
    if (source[index] === '"') {
      index++;
      while (source[index] !== '"') index += source[index] === "\\" ? 2 : 1;
    } else if ("({[".includes(source[index])) depth++;
    else if (")}]".includes(source[index]) && --depth === 0) return index + 1;
  }
  return source.length;
}

/** Splits an expression on a separator, ignoring separators inside brackets and strings. */
function splitTopLevel(source, separator) {
  const parts = [];
  let partStart = 0;
  for (let index = 0; index < source.length; index++) {
    if ('"({['.includes(source[index])) {
      index = source[index] === '"' ? skipString(source, index) : findClosing(source, index) - 1;
    } else if (source[index] === separator) {
      parts.push(source.slice(partStart, index));
      partStart = index + 1;
    }
  }
  return [...parts, source.slice(partStart)].map((part) => part.trim()).filter(Boolean);
}

function skipString(source, start) {
  let index = start + 1;
  while (index < source.length && source[index] !== '"') index += source[index] === "\\" ? 2 : 1;
  return index;
}

/** Finds the argument lists of calls matched by `pattern`, which must end at the opening bracket. */
function findCalls(source, pattern) {
  return [...source.matchAll(pattern)].map((match) => {
    const open = match.index + match[0].length - 1;
    return { match, args: source.slice(open + 1, findClosing(source, open) - 1) };
  });
}

function readMethods(source) {
  const declaration = /(?:public|private|protected)\s+(?:static\s+)?(?:<[^>]+>\s+)?[\w<>,?\s[\]]+?\s+(\w+)\(([^)]*)\)\s*\{/g;
  return [...source.matchAll(declaration)].map((match) => {
    const open = match.index + match[0].length - 1;
    return {
      name: match[1],
      params: splitTopLevel(match[2].replace(/<[^>]*>/g, ""), ",").map((param) => param.split(/\s+/).pop()),
      body: source.slice(open, findClosing(source, open)),
    };
  });
}

/** Works out every path an expression can stand for, following variables, helper methods and parameters. */
function resolvePaths(expression, method, methods, depth = 0) {
  if (depth > MAX_DEPTH) return [UNKNOWN];
  const resolve = (next, owner = method) => resolvePaths(next, owner, methods, depth + 1);

  const ternary = /\?\s*("[^"]*")\s*:\s*("[^"]*")$/.exec(expression);
  const parts = splitTopLevel(expression, "+");
  if (parts.length === 1 && ternary) {
    return ternary.slice(1).flatMap((option) => resolve(option));
  }
  if (parts.length > 1) {
    return parts
      .map((part) => resolve(part))
      .reduce((heads, tails) => heads.flatMap((head) => tails.map((tail) => head + tail)));
  }

  const literal = /^"([^"]*)"$/.exec(expression);
  if (literal) return [literal[1]];
  if (expression.startsWith("(") && findClosing(expression, 0) === expression.length) {
    return resolve(expression.slice(1, -1));
  }

  const helperCall = /^(\w+)\(.*\)$/s.exec(expression);
  if (helperCall) {
    const returned = methods
      .filter((candidate) => candidate.name === helperCall[1])
      .map((candidate) => ({ candidate, value: /return\s+([^;]+);/.exec(candidate.body)?.[1] }))
      .find(({ value }) => value?.includes('"/'));
    return returned ? resolve(returned.value, returned.candidate) : [UNKNOWN];
  }

  if (/^\w+$/.test(expression)) {
    const assigned = new RegExp(`String ${expression} = ([^;]+);`).exec(method.body);
    if (assigned) return resolve(assigned[1]);
    const looped = new RegExp(`String ${expression} : List\\.of\\(([^)]*)\\)`).exec(method.body);
    if (looped) return splitTopLevel(looped[1], ",").flatMap((item) => resolve(item));
    const paramIndex = method.params.indexOf(expression);
    if (paramIndex >= 0) {
      const passed = methods.flatMap((caller) =>
        findCalls(caller.body, new RegExp(`(?<![.\\w])${method.name}\\(`, "g"))
          .map(({ args }) => splitTopLevel(args, ","))
          .filter((args) => args.length === method.params.length)
          .flatMap((args) => resolve(args[paramIndex], caller))
      );
      // A step's parameter comes from the feature file, so no Java code passes it.
      return passed.length > 0 ? passed : [UNKNOWN];
    }
  }
  return [UNKNOWN];
}

/** An unknown part of a path only ever matches a route parameter, never a fixed part. */
function matchesEndpoint(call, endpoint) {
  const callParts = call.split(/[ /]/);
  const endpointParts = endpoint.split(/[ /]/);
  return (
    callParts.length === endpointParts.length &&
    endpointParts.every((part, index) => part === callParts[index] || (part.startsWith(":") && callParts[index] !== ""))
  );
}

function findEndpoint(call, endpoints) {
  // Fixed routes win over parameters: /accounts/summary/monthly is not an account's id.
  const matches = endpoints.filter((endpoint) => matchesEndpoint(call, endpoint));
  return matches.sort((a, b) => a.split(":").length - b.split(":").length)[0];
}

/** Finds the endpoints that the step definitions call, and the calls that could not be understood. */
export function findCalledEndpoints(javaDir, endpoints) {
  const config = fs.readFileSync(path.join(javaDir, "config/ApiConfig.java"), "utf8");
  const constants = Object.fromEntries(
    [...config.matchAll(/String (\w+_PATH) = ("[^"]+")/g)].map(([, name, value]) => [name, value])
  );
  const called = new Set();
  const unresolved = new Set();
  const stepsDir = path.join(javaDir, "steps");
  for (const file of fs.readdirSync(stepsDir).filter((name) => name.endsWith(".java"))) {
    const source = fs
      .readFileSync(path.join(stepsDir, file), "utf8")
      .replace(/\/\*[\s\S]*?\*\//g, "")
      .replace(/^\s*\/\/.*$/gm, "")
      .replace(/ApiConfig\.(\w+_PATH)/g, (text, name) => constants[name] ?? text);
    const methods = readMethods(source);
    for (const method of methods) {
      for (const { match, args } of findCalls(method.body, /\.(get|post|put|patch|delete)\(/g)) {
        // Maps, lists and JSON use .get() too. Only requests have a path.
        const paths = resolvePaths(args, method, methods).filter((item) => item.startsWith("/"));
        const verb = match[1].toUpperCase();
        const found = paths.map((item) => findEndpoint(`${verb} ${item.split("?")[0]}`, endpoints));
        found.filter(Boolean).forEach((endpoint) => called.add(endpoint));
        const isRequest = paths.length > 0 || /path|"\//i.test(args);
        if (isRequest && !found.some(Boolean)) unresolved.add(`${file} ${method.name}: ${match[1]}(${args})`);
      }
    }
  }
  return { called: endpoints.filter((endpoint) => called.has(endpoint)), unresolved: [...unresolved] };
}
