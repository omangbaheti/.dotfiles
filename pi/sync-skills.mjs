#!/usr/bin/env node
import { existsSync, lstatSync, mkdirSync, readdirSync, readFileSync, readlinkSync, realpathSync, rmSync, statSync, symlinkSync, unlinkSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import { basename, dirname, isAbsolute, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const MANAGED_FILE = ".managed-links.json";
const SYMLINK_TYPE = process.platform === "win32" ? "junction" : "dir";

function expandHome(p) {
  if (!p) return p;
  if (p === "~") return homedir();
  if (p.startsWith("~/") || p.startsWith("~\\")) return join(homedir(), p.slice(2));
  return p;
}

function isDirSafe(p) {
  try { return statSync(p).isDirectory(); } catch { return false; }
}

function hasSkillMd(dir) {
  try { return statSync(join(dir, "SKILL.md")).isFile(); } catch { return false; }
}

function expandSubpathPattern(rootDir, pattern) {
  const parts = pattern.split("/").filter(Boolean);
  let dirs = [rootDir];
  for (const part of parts) {
    const next = [];
    for (const d of dirs) {
      if (part === "*") {
        let entries = [];
        try { entries = readdirSync(d, { withFileTypes: true }); } catch {}
        for (const ent of entries) {
          if (ent.name.startsWith(".")) continue;
          const full = join(d, ent.name);
          if (ent.isDirectory() || (ent.isSymbolicLink() && isDirSafe(full))) next.push(full);
        }
      } else {
        const full = join(d, part);
        if (isDirSafe(full)) next.push(full);
      }
    }
    dirs = next;
  }
  return dirs;
}

function collectFromSkillRoot(dir, outMap, sourceLabel) {
  if (!isDirSafe(dir)) return;
  if (hasSkillMd(dir)) {
    const name = basename(dir);
    if (!outMap.has(name)) outMap.set(name, { target: resolve(dir), source: sourceLabel });
    return;
  }
  let entries = [];
  try { entries = readdirSync(dir, { withFileTypes: true }); } catch {}
  for (const ent of entries) {
    if (ent.name.startsWith(".")) continue;
    const full = join(dir, ent.name);
    if ((ent.isDirectory() || ent.isSymbolicLink()) && hasSkillMd(full)) {
      if (!outMap.has(ent.name)) outMap.set(ent.name, { target: resolve(full), source: sourceLabel });
    }
  }
}

function resolvePiPackageDir(pkgSource, agentDir) {
  if (pkgSource.startsWith("npm:")) {
    const spec = pkgSource.slice(4);
    const name = spec.startsWith("@")
      ? spec.replace(/^(@[^/]+\/[^@]+).*$/, "$1")
      : spec.replace(/^([^@]+).*$/, "$1");
    return join(agentDir, "npm", "node_modules", ...name.split("/"));
  }
  const gitMatch = pkgSource.match(/^(?:git:|https?:\/\/)([^/]+\/[^/]+\/[^/@#]+?)(?:\.git)?(?:[@#].*)?$/);
  if (gitMatch) {
    return join(agentDir, "git", ...gitMatch[1].split("/"));
  }
  const expanded = expandHome(pkgSource);
  return isAbsolute(expanded) ? expanded : resolve(agentDir, expanded);
}

function readRealPathSafe(p) {
  try { return realpathSync(p); } catch { return resolve(p); }
}

export function syncAgentSkills(options = {}) {
  const scriptPath = realpathSync(fileURLToPath(import.meta.url));
  const scriptDir = dirname(scriptPath);
  const agentDir = options.agentDir ?? process.env.PI_CODING_AGENT_DIR ?? join(homedir(), ".pi", "agent");
  const targetDir = options.targetDir ?? join(homedir(), ".agents", "skills");
  const manifestPath = options.manifestPath ?? join(scriptDir, "skills-links.json");

  const manifest = existsSync(manifestPath)
    ? JSON.parse(readFileSync(manifestPath, "utf8"))
    : { includePiPackageSkills: true, localDirs: [], repos: {} };

  const desired = new Map();
  const missingRepos = [];

  for (const rawDir of manifest.localDirs ?? []) {
    const expanded = expandHome(rawDir);
    const resolved = isAbsolute(expanded) ? expanded : resolve(scriptDir, expanded);
    collectFromSkillRoot(resolved, desired, "local");
  }

  for (const [repoKey, entries] of Object.entries(manifest.repos ?? {})) {
    const repoDir = join(agentDir, "git", ...repoKey.split("/"));
    if (!isDirSafe(repoDir)) {
      missingRepos.push(repoKey);
      continue;
    }
    for (const entry of entries) {
      if (typeof entry === "string") {
        for (const dir of expandSubpathPattern(repoDir, entry)) {
          if (hasSkillMd(dir)) {
            const name = basename(dir);
            if (!desired.has(name)) desired.set(name, { target: resolve(dir), source: repoKey });
          }
        }
      } else if (entry && typeof entry === "object" && typeof entry.path === "string") {
        const dir = resolve(repoDir, entry.path);
        const name = entry.name || basename(dir);
        if (hasSkillMd(dir) && !desired.has(name)) {
          desired.set(name, { target: dir, source: repoKey });
        }
      }
    }
  }

  if (manifest.includePiPackageSkills !== false) {
    const settingsPath = join(agentDir, "settings.json");
    if (existsSync(settingsPath)) {
      try {
        const settings = JSON.parse(readFileSync(settingsPath, "utf8"));
        for (const pkg of settings.packages ?? []) {
          const source = typeof pkg === "string" ? pkg : pkg?.source;
          if (!source) continue;
          if (typeof pkg === "object" && Array.isArray(pkg.skills) && pkg.skills.length === 0) continue;
          const pkgDir = resolvePiPackageDir(source, agentDir);
          if (!isDirSafe(pkgDir)) continue;
          const pkgJsonPath = join(pkgDir, "package.json");
          let declared = null;
          if (existsSync(pkgJsonPath)) {
            try {
              const pj = JSON.parse(readFileSync(pkgJsonPath, "utf8"));
              if (Array.isArray(pj?.pi?.skills)) declared = pj.pi.skills;
            } catch {}
          }
          if (declared) {
            for (const rel of declared) {
              const clean = String(rel).replace(/^[+-]/, "").replace(/^\.\//, "");
              if (clean.startsWith("!")) continue;
              for (const dir of expandSubpathPattern(pkgDir, clean)) {
                collectFromSkillRoot(dir, desired, source);
              }
            }
          } else {
            collectFromSkillRoot(join(pkgDir, "skills"), desired, source);
          }
        }
      } catch {}
    }
  }

  mkdirSync(dirname(targetDir), { recursive: true });
  try {
    const st = lstatSync(targetDir);
    if (st.isSymbolicLink()) unlinkSync(targetDir);
  } catch {}
  mkdirSync(targetDir, { recursive: true });

  const managedPath = join(targetDir, MANAGED_FILE);
  let prevManaged = new Set();
  if (existsSync(managedPath)) {
    try {
      const parsed = JSON.parse(readFileSync(managedPath, "utf8"));
      if (Array.isArray(parsed)) prevManaged = new Set(parsed);
    } catch {}
  }

  let added = 0;
  let updated = 0;
  let unchanged = 0;
  let removed = 0;
  const nextManaged = new Set();

  for (const [name, { target }] of desired.entries()) {
    const linkPath = join(targetDir, name);
    const wantReal = readRealPathSafe(target);
    let existing = null;
    try { existing = lstatSync(linkPath); } catch {}
    if (existing) {
      if (existing.isSymbolicLink()) {
        const curTarget = readRealPathSafe(linkPath);
        if (curTarget === wantReal) {
          unchanged++;
          nextManaged.add(name);
          continue;
        }
        rmSync(linkPath, { recursive: true, force: true });
        symlinkSync(target, linkPath, SYMLINK_TYPE);
        updated++;
        nextManaged.add(name);
      } else {
        unchanged++;
      }
    } else {
      symlinkSync(target, linkPath, SYMLINK_TYPE);
      added++;
      nextManaged.add(name);
    }
  }

  for (const oldName of prevManaged) {
    if (desired.has(oldName)) continue;
    const linkPath = join(targetDir, oldName);
    try {
      if (lstatSync(linkPath).isSymbolicLink()) {
        rmSync(linkPath, { recursive: true, force: true });
        removed++;
      }
    } catch {}
  }

  const sortedManaged = [...nextManaged].sort();
  const prevSorted = [...prevManaged].sort();
  if (JSON.stringify(sortedManaged) !== JSON.stringify(prevSorted)) {
    writeFileSync(managedPath, JSON.stringify(sortedManaged, null, 2) + "\n", "utf8");
  }

  return { total: desired.size, added, updated, unchanged, removed, missingRepos, targetDir };
}

const isMain = process.argv[1] && readRealPathSafe(process.argv[1]) === readRealPathSafe(fileURLToPath(import.meta.url));
if (isMain) {
  const res = syncAgentSkills();
  console.log(`Synced ${res.total} skills into ${res.targetDir} (+${res.added} added, ~${res.updated} updated, -${res.removed} removed, =${res.unchanged} unchanged)`);
  if (res.missingRepos.length > 0) {
    console.log(`Not yet cloned by Pi (${res.missingRepos.length}): ${res.missingRepos.join(", ")}`);
  }
}
