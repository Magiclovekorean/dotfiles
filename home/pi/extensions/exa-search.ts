// Gives pi internet access through the Exa search API.
// Requires EXA_API_KEY in the environment (get one at https://dashboard.exa.ai).
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Type } from "typebox";

const EXA_URL = "https://api.exa.ai/search";

export default function (pi: ExtensionAPI) {
  pi.registerTool({
    name: "exa_search",
    label: "Exa Search",
    description:
      "Search the live web with Exa and return titles, URLs and text excerpts. Use it for current docs, news, or anything outside the local repo.",
    promptSnippet: "exa_search: search the web for up-to-date information",
    parameters: Type.Object({
      query: Type.String({ description: "The search query" }),
      numResults: Type.Optional(
        Type.Number({ description: "Number of results (1-10)", default: 5 }),
      ),
    }),
    async execute(_toolCallId, params, signal) {
      const apiKey = process.env.EXA_API_KEY;
      if (!apiKey) {
        throw new Error("EXA_API_KEY is not set; export it before starting pi.");
      }

      const numResults = Math.min(Math.max(params.numResults ?? 5, 1), 10);
      const res = await fetch(EXA_URL, {
        method: "POST",
        headers: {
          "x-api-key": apiKey,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          query: params.query,
          numResults,
          contents: { text: { maxCharacters: 1500 } },
        }),
        signal,
      });

      if (!res.ok) {
        throw new Error(`Exa search failed: HTTP ${res.status} ${await res.text()}`);
      }

      const data = (await res.json()) as {
        results?: { title?: string; url: string; text?: string }[];
      };
      const results = data.results ?? [];
      const text =
        results.length === 0
          ? "No results."
          : results
              .map(
                (r, i) =>
                  `${i + 1}. ${r.title ?? "(untitled)"}\n   ${r.url}\n${r.text ? `   ${r.text.replace(/\s+/g, " ").trim()}` : ""}`,
              )
              .join("\n\n");

      return { content: [{ type: "text", text }], details: { count: results.length } };
    },
  });
}
