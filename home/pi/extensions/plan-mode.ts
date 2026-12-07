// Plan mode for pi: while enabled, the agent can read and research but cannot
// edit files or run shell commands. Toggle with /plan (or /plan on|off|status).
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

// Tools that change state. Everything else (read, grep, find, ls, exa_search...)
// stays available so the agent can still investigate while planning.
const MUTATING_TOOLS = new Set(["edit", "write", "bash"]);

export default function (pi: ExtensionAPI) {
  let planMode = false;

  pi.registerCommand("plan", {
    description: "Toggle plan mode (read-only). Usage: /plan [on|off|status]",
    handler: async (args, ctx) => {
      const arg = (args ?? "").trim().toLowerCase();
      if (arg === "on") planMode = true;
      else if (arg === "off") planMode = false;
      else if (arg === "") planMode = !planMode;
      // "status" falls through and only reports the current state.

      ctx.ui.notify(
        planMode
          ? "Plan mode ON: edits and shell commands are blocked. Use /plan off to exit."
          : "Plan mode OFF: normal editing restored.",
        "info",
      );
    },
  });

  pi.on("tool_call", async (event) => {
    if (planMode && MUTATING_TOOLS.has(event.toolName)) {
      return {
        block: true,
        reason: `Plan mode is on, so "${event.toolName}" is blocked. Describe the plan instead, or ask the user to run /plan off.`,
      };
    }
  });
}
