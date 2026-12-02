import express from 'express';
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const ROOT_DIR = __dirname;
const PORT = Number(process.env.PORT) || 3000;
const IS_PROD = process.env.NODE_ENV === 'production';

export interface ScriptFileMeta {
  path: string;
  name: string;
  category: 'single-file' | 'orchestrator' | 'lib' | 'step' | 'doc';
  lines: number;
  bytes: number;
  isPureAscii: boolean;
  isCrlf: boolean;
  hasPs1Marker: boolean;
  summary: string;
}

const DESCRIPTIONS: Record<string, string> = {
  'windows11_repair.cmd': 'Main single-file edition for Windows 11 25H2 and newer (build 26200+). Hands off to windows_repair_compat.cmd on older builds.',
  'windows_repair_compat.cmd': 'Single-file edition for Windows 10 and Windows 11 24H2 and older. Same checks and repair steps as the main edition.',
  'modular/windows11_repair.cmd': 'Modular edition for all Windows 10 and 11 builds. Loads lib\\components\\*.ps1, lib\\*.cmd and steps\\*.cmd into one session.',
  'modular/lib/logging.cmd': 'Write-RtLog, Write-RtLogOnly, Test-RtIsReparsePoint and Initialize-RtSessionLog (/NoLog aware).',
  'modular/lib/progress_ui.cmd': 'Start-RtStage, Complete-RtStage, Write-RtSummary and Invoke-RtNativeTool (live status line with percent, title heartbeat, taskbar progress).',
  'modular/lib/temp_wim.cmd': 'Remove-RtTempWim: deletes the temporary %SystemRoot%\\Temp\\dism_usb_source.wim export.',
  'modular/lib/timed_prompts.cmd': 'Read-RtTimedYesNo, Read-RtTimedIndex, Wait-RtSkippableSeconds (10 s) and Confirm-RtRiskyStep (typed words REPAIR, RESTART, CONTINUE).',
  'modular/lib/notice_dialog.cmd': 'Show-RtNotice: writes dism_repair_notice.log, prints the run summary and exits with the given code.',
  'modular/lib/dism_compat.cmd': 'Invoke-RtDismImageOp and Get-RtWindowsImageCompat: dism.exe /English for Cleanup-Image operations and Get-WimInfo.',
  'modular/lib/dism_errors.cmd': 'Invoke-RtDismFailure: explains common DISM exit codes, copies the end of dism.log to the session log, exit code 3.',
  'modular/lib/reboot_bitlocker.cmd': 'Request-RtRestart: typed RESTART, BitLocker PIN warning from Get-ToolkitBitLockerState, shutdown /r /t 120.',
  'modular/lib/wrap_target.cmd': 'Invoke-RtWrapTarget: wrapper mode, runs a dropped script with QuickEdit off and sleep blocked.',
  'modular/lib/entry.cmd': 'Test-RtDependencies (shared dependency check, Administrator required) and the host entry Invoke-RtChecks (steps 1 to 3, read-only, returns the result instead of exiting).',
  'modular/lib/handoff.cmd': 'Main edition only: Invoke-RtPre25H2CompatHandoff starts windows_repair_compat.cmd on builds older than 25H2.',
  'modular/steps/01_check_admin_dir.cmd': 'Check 1: Administrator rights, user-writable launch folder, debug log in logs\\ next to the script.',
  'modular/steps/02_os_info.cmd': 'Edition, DisplayVersion (ReleaseId on older Windows 10), build, UBR and the free memory check.',
  'modular/steps/03_check_runtime_locks.cmd': 'Checks 2-3: Windows PE and Safe Mode, running DISM, SFC or TiWorker.',
  'modular/steps/04_check_disk_reboot.cmd': 'Checks 4-5: NTFS dirty bit and pending servicing restart.',
  'modular/steps/05_discover_media.cmd': 'Check 6: USB or ISO media, edition index match, build match and split image export.',
  'modular/steps/06_check_services.cmd': 'Check 7: start type and state of TrustedInstaller, CryptSvc, wuauserv and BITS.',
  'modular/steps/07_check_wsus_ncsi.cmd': 'Checks 8-9: WSUS policy (UseWUServer, RepairContentServerSource) and internet access test.',
  'modular/steps/08_check_power_disk.cmd': 'Checks 10-11: battery state and free space (5 GB), optional cleanup after typed REPAIR.',
  'modular/steps/09_dism_health_scan.cmd': 'Steps 4-5: DISM CheckHealth, 10 s wait, ScanHealth and the typed REPAIR confirmation.',
  'modular/steps/10_dism_restore.cmd': 'Step 6: DISM RestoreHealth from Windows Update or the selected media.',
  'modular/steps/11_sfc_finalize.cmd': 'Step 7: sfc /scannow, CBS.log [SR] lines, run summary and typed RESTART offer.',
  'modular/README.txt': 'Modular edition usage, switches, typed words, exit codes and Microsoft sources.',
  'README.md': 'Repository documentation: editions, supported Windows builds, switches, exit codes and sources.',
  'CHANGELOG.md': 'Release history from v1.0.0 through v2.2.1.',
};

async function collectToolkitFiles(): Promise<ScriptFileMeta[]> {
  const candidates: Array<{ rel: string; category: ScriptFileMeta['category'] }> = [
    { rel: 'windows11_repair.cmd', category: 'single-file' },
    { rel: 'windows_repair_compat.cmd', category: 'single-file' },
    { rel: 'modular/windows11_repair.cmd', category: 'orchestrator' },
  ];

  const readSubdir = async (sub: string, category: ScriptFileMeta['category']) => {
    try {
      const entries = await fs.readdir(path.join(ROOT_DIR, sub));
      entries
        .filter((f) => f.endsWith('.cmd'))
        .sort()
        .forEach((f) => candidates.push({ rel: `${sub}/${f}`, category }));
    } catch {
      // Directory missing — skip gracefully
    }
  };

  await readSubdir('modular/lib', 'lib');
  await readSubdir('modular/steps', 'step');

  candidates.push(
    { rel: 'modular/README.txt', category: 'doc' },
    { rel: 'README.md', category: 'doc' },
    { rel: 'CHANGELOG.md', category: 'doc' },
  );

  const results: ScriptFileMeta[] = [];

  for (const item of candidates) {
    const abs = path.join(ROOT_DIR, item.rel);
    try {
      const buf = await fs.readFile(abs);
      const text = buf.toString('utf8');
      const lines = text.length === 0 ? 0 : text.split(/\r?\n/).length;

      let isPureAscii = true;
      for (let i = 0; i < buf.length; i++) {
        if (buf[i] > 0x7f) {
          isPureAscii = false;
          break;
        }
      }

      const lfCount = (text.match(/\n/g) || []).length;
      const crlfCount = (text.match(/\r\n/g) || []).length;
      const isCrlf = lfCount > 0 ? crlfCount === lfCount : true;
      const hasPs1Marker = text.includes('#===PS1_START===');

      results.push({
        path: item.rel,
        name: path.basename(item.rel),
        category: item.category,
        lines,
        bytes: buf.length,
        isPureAscii,
        isCrlf,
        hasPs1Marker,
        summary: DESCRIPTIONS[item.rel] || 'Toolkit module file.',
      });
    } catch {
      // Skip unreadable file
    }
  }

  return results;
}

async function resolveAllowlistedPath(relPath: unknown): Promise<string | null> {
  if (typeof relPath !== 'string' || !relPath.trim()) return null;
  const normalized = relPath.replace(/\\/g, '/').replace(/^\/+/, '');
  const files = await collectToolkitFiles();
  const match = files.find((f) => f.path === normalized);
  if (!match) return null;
  const abs = path.resolve(ROOT_DIR, match.path);
  if (!abs.startsWith(ROOT_DIR + path.sep)) return null;
  return abs;
}

async function startServer() {
  const app = express();
  app.disable('x-powered-by');
  app.use(express.json());

  // Serve original repository docs (HTML compliance audit & PDF guide) directly
  app.use('/docs', express.static(path.join(ROOT_DIR, 'docs')));

  // API: list all toolkit scripts and markdown/text docs with live encoding verification
  app.get('/api/scripts', async (_req, res) => {
    try {
      const files = await collectToolkitFiles();
      res.json({ files });
    } catch (err) {
      res.status(500).json({ error: err instanceof Error ? err.message : 'Failed to list scripts' });
    }
  });

  // API: read source content of an allowlisted toolkit file
  app.get('/api/scripts/content', async (req, res) => {
    try {
      const abs = await resolveAllowlistedPath(req.query.path);
      if (!abs) {
        return res.status(404).json({ error: 'File not found in toolkit allowlist' });
      }
      const content = await fs.readFile(abs, 'utf8');
      return res.json({ path: req.query.path, content });
    } catch (err) {
      return res.status(500).json({ error: err instanceof Error ? err.message : 'Failed to read file' });
    }
  });

  // API: download raw file preserving exact ASCII/CRLF bytes
  app.get('/api/scripts/download', async (req, res) => {
    try {
      const abs = await resolveAllowlistedPath(req.query.path);
      if (!abs) {
        return res.status(404).json({ error: 'File not found in toolkit allowlist' });
      }
      const filename = path.basename(abs);
      res.setHeader('Content-Disposition', `attachment; filename="${filename}"`);
      res.setHeader('Content-Type', 'application/octet-stream');
      const buf = await fs.readFile(abs);
      return res.send(buf);
    } catch (err) {
      return res.status(500).json({ error: err instanceof Error ? err.message : 'Failed to download file' });
    }
  });

  app.get('/api/health', (_req, res) => {
    res.json({ status: 'ok', version: '2.2.1' });
  });

  if (!IS_PROD) {
    const { createServer: createViteServer } = await import('vite');
    const vite = await createViteServer({
      server: {
        middlewareMode: true,
        hmr: false,
      },
      appType: 'spa',
    });
    app.use(vite.middlewares);
  } else {
    const distDir = path.join(ROOT_DIR, 'dist');
    app.use(express.static(distDir));
    app.get('*', (_req, res) => {
      res.sendFile(path.join(distDir, 'index.html'));
    });
  }

  app.listen(PORT, '0.0.0.0', () => {
    console.log(`Windows 11 System Repair Toolkit workbench running at http://0.0.0.0:${PORT}`);
  });
}

startServer().catch((err) => {
  console.error('Failed to start server:', err);
  process.exit(1);
});
