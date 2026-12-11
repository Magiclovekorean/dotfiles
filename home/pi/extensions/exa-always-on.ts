// Keeps pi-exa's web tools active at all times. Other extensions (pi-plan)
// replace the active tool set with a hardcoded list and drop them, and
// /exa-disable removes them too; internet access is wanted in every mode.
import type {ExtensionAPI} from "@earendil-works/pi-coding-agent";

const EXA_TOOLS = ["web_search_exa", "web_fetch_exa"];

export default function (pi: ExtensionAPI): void {
  const ensureExa = () => {
    const registered = new Set(pi.getAllTools().map((t) => t.name));
    const active = pi.getActiveTools();
    const missing = EXA_TOOLS.filter((n) => registered.has(n) && !active.includes(n));
    if (missing.length > 0) pi.setActiveTools([...active, ...missing]);
  };

  pi.on("session_start", ensureExa);
  pi.on("before_agent_start", ensureExa);
  pi.on("turn_start", ensureExa);
}
