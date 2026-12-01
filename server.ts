import express from 'express';
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const ROOT_DIR = __dirname;
const PORT = Number(process.env.PORT) || 3000;
const IS_PROD = process.env.NODE_ENV === 'production';

interface ScriptEntry {
  id: string;
  fileName: string;
  relPath: string;
  track: 'main' | 'compat';
  role: 'audit' | 'update';
  title: string;
  targetOs: string;
  summary: string;
}

const SCRIPT_ALLOWLIST: readonly ScriptEntry[] = [
  {
    id: 'check-main',
    fileName: 'Check-SecureBoot2023.cmd',
    relPath: 'scripts/Check-SecureBoot2023.cmd',
    track: 'main',
    role: 'audit',
    title: 'Windows 11 25H2+ Readiness Audit',
    targetOs: 'Windows 11 25H2 / 26H2+ (Build 26200+)',
    summary:
      'Read-only audit inspecting UEFI db/KEK 2023 certificates, WindowsUEFICA2023Capable, live WinCsFlags.exe status, TPM-WMI events, inline UEFICA2023Error decoding, and BitLocker protection.',
  },
  {
    id: 'update-main',
    fileName: 'Update-SecureBoot.cmd',
    relPath: 'scripts/Update-SecureBoot.cmd',
    track: 'main',
    role: 'update',
    title: 'Windows 11 25H2+ Certificate Enrollment',
    targetOs: 'Windows 11 25H2 / 26H2+ (Build 26200+)',
    summary:
      'Interactive 7-check orchestrator running 5 read-only gates (UEFI, payloads, pending reboot/BIOS, mode, Win32_Battery AC power) before BitLocker suspension (-rc 2 or -rc 0) and additive AvailableUpdates staging.',
  },
  {
    id: 'check-compat',
    fileName: 'Check-SecureBoot2023-Compat.cmd',
    relPath: 'scripts/compat/Check-SecureBoot2023-Compat.cmd',
    track: 'compat',
    role: 'audit',
    title: 'Windows 10 & 11 (<= 24H2) Compatibility Audit',
    targetOs: 'Windows 10 1507–22H2 / LTSC / ESU & Win11 21H2–24H2 (Builds 10240–26199)',
    summary:
      'Read-only compatibility audit with tiered official-API fallbacks (ReleaseId/1507, UEFISecureBootEnabled, Win32_Tpm 1.2/2.0, schtasks.exe, manage-bde.exe, BIOS registry, Defender registry).',
  },
  {
    id: 'update-compat',
    fileName: 'Update-SecureBoot-Compat.cmd',
    relPath: 'scripts/compat/Update-SecureBoot-Compat.cmd',
    track: 'compat',
    role: 'update',
    title: 'Windows 10 & 11 (<= 24H2) Compatibility Enrollment',
    targetOs: 'Windows 10 1507–22H2 / LTSC / ESU & Win11 21H2–24H2 (Builds 10240–26199)',
    summary:
      'Compatibility enrollment orchestrator with full Win10/Win11 fallback layers, Checks 1–5 read-only pre-flight verification, Win32_Battery power telemetry, and -rc 2 / -rc 0 BitLocker safety gate.',
  },
];

interface ScriptAnchor {
  label: string;
  line: number;
}

function inspectBufferIntegrity(buf: Buffer) {
  const hasBom = buf.length >= 3 && buf[0] === 0xef && buf[1] === 0xbb && buf[2] === 0xbf;
  let nonAsciiCount = 0;
  let bareLfCount = 0;
  let bareCrCount = 0;

  for (let i = 0; i < buf.length; i++) {
    const b = buf[i];
    if (b > 127) nonAsciiCount++;
    if (b === 0x0a && (i === 0 || buf[i - 1] !== 0x0d)) bareLfCount++;
    if (b === 0x0d && (i + 1 >= buf.length || buf[i + 1] !== 0x0a)) bareCrCount++;
  }

  return {
    pureAscii: nonAsciiCount === 0,
    strictCrlf: bareLfCount === 0 && bareCrCount === 0,
    zeroBom: !hasBom,
    bytes: buf.length,
  };
}

function extractScriptMetadata(content: string) {
  const normalized = content.replace(/\r\n/g, '\n');
  const lines = normalized.split('\n');
  const functions: string[] = [];
  const anchors: ScriptAnchor[] = [{ label: 'CMD Header & Auto-WT', line: 1 }];

  for (let idx = 0; idx < lines.length; idx++) {
    const ln = lines[idx];
    const lineNo = idx + 1;
    const fnMatch = ln.match(/^\s*function\s+([A-Za-z0-9_-]+)\s*\{/);
    if (fnMatch) {
      functions.push(fnMatch[1]);
    }
    if (ln.trim() === '::___PS_BEGIN___') {
      anchors.push({ label: 'PowerShell Payload', line: lineNo });
    } else if (fnMatch && fnMatch[1] === 'Wait-ExitConfirmation') {
      anchors.push({ label: 'Exit Wait Guard', line: lineNo });
    } else if (fnMatch && fnMatch[1] === 'Get-PowerSourceStatus') {
      anchors.push({ label: 'Power Telemetry', line: lineNo });
    } else if (fnMatch && (fnMatch[1] === 'Get-BitLockerStatusFromCim' || fnMatch[1] === 'Invoke-BitLockerSafetyGate' || fnMatch[1] === 'Invoke-BitLockerSafetyGateCompat')) {
      if (!anchors.some((a) => a.label === 'BitLocker Safety')) {
        anchors.push({ label: 'BitLocker Safety', line: lineNo });
      }
    } else if (fnMatch && fnMatch[1].startsWith('Invoke-SecureBoot')) {
      anchors.push({ label: 'Main Orchestrator', line: lineNo });
    }
  }

  return {
    lineCount: lines.length,
    functionCount: functions.length,
    functions,
    anchors,
    content: normalized,
  };
}

async function createApp() {
  const app = express();
  app.disable('x-powered-by');

  app.get('/api/scripts', async (_req, res) => {
    try {
      const results = await Promise.all(
        SCRIPT_ALLOWLIST.map(async (entry) => {
          const fullPath = path.join(ROOT_DIR, entry.relPath);
          const buf = await fs.readFile(fullPath);
          const integrity = inspectBufferIntegrity(buf);
          const meta = extractScriptMetadata(buf.toString('utf8'));
          return {
            ...entry,
            integrity,
            ...meta,
          };
        }),
      );
      res.json({ version: '3.1.0', scripts: results });
    } catch {
      res.status(500).json({ error: 'Unable to read toolkit scripts from workspace.' });
    }
  });

  app.get('/api/scripts/:id/download', async (req, res) => {
    const entry = SCRIPT_ALLOWLIST.find((s) => s.id === req.params.id);
    if (!entry) {
      res.status(404).json({ error: 'Script not found.' });
      return;
    }
    try {
      const fullPath = path.join(ROOT_DIR, entry.relPath);
      const buf = await fs.readFile(fullPath);
      res.setHeader('Content-Type', 'application/octet-stream');
      res.setHeader('Content-Disposition', `attachment; filename="${entry.fileName}"`);
      res.setHeader('X-Content-Type-Options', 'nosniff');
      res.send(buf);
    } catch {
      res.status(500).json({ error: 'Unable to download requested script.' });
    }
  });

  app.get('/api/docs', async (_req, res) => {
    try {
      const [readme, changelog] = await Promise.all([
        fs.readFile(path.join(ROOT_DIR, 'README.md'), 'utf8'),
        fs.readFile(path.join(ROOT_DIR, 'CHANGELOG.md'), 'utf8'),
      ]);
      res.json({ readme, changelog });
    } catch {
      res.status(500).json({ error: 'Unable to read repository documentation.' });
    }
  });

  if (IS_PROD) {
    const distDir = path.join(ROOT_DIR, 'dist');
    app.use(express.static(distDir));
    app.get('*', (_req, res) => {
      res.sendFile(path.join(distDir, 'index.html'));
    });
  } else {
    const { createServer: createViteServer } = await import('vite');
    const vite = await createViteServer({
      server: { middlewareMode: true, hmr: false },
      appType: 'spa',
    });
    app.use(vite.middlewares);
  }

  app.listen(PORT, '0.0.0.0', () => {
    console.log(`Secure Boot 2023 Toolkit preview listening on http://localhost:${PORT}`);
  });
}

createApp().catch((err) => {
  console.error('Failed to start server:', err);
  process.exit(1);
});
