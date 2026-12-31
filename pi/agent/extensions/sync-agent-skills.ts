import { realpathSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

async function runSync() {
  const selfPath = realpathSync(fileURLToPath(import.meta.url));
  const syncPath = join(dirname(selfPath), "..", "..", "sync-skills.mjs");
  const mod = await import(pathToFileURL(syncPath).href);
  return mod.syncAgentSkills();
}

export default function syncAgentSkillsExtension(pi) {
  let ranOnStart = false;
  pi.on("session_start", async () => {
    if (ranOnStart) return;
    ranOnStart = true;
    try { await runSync(); } catch {}
  });
  pi.registerCommand("sync-skills", {
    description: "Sync Pi package skills into ~/.agents/skills",
    handler: async (_args, ctx) => {
      try {
        const res = await runSync();
        const extra = res.missingRepos.length ? ` · ${res.missingRepos.length} repo(s) pending pi update` : "";
        ctx.ui?.notify?.(`Synced ${res.total} skills (+${res.added} ~${res.updated} -${res.removed})${extra}`, "info");
      } catch (err) {
        ctx.ui?.notify?.(`Skill sync failed: ${err instanceof Error ? err.message : String(err)}`, "error");
      }
    },
  });
}
