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
  'windows11_repair.cmd': 'Main standalone CMD + PowerShell 5.1/7.x repair suite streamlined for Windows 11 25H2 & newer (Build 26200+; auto-hands off to compat script on < 26200).',
  'windows_repair_compat.cmd': 'Compatibility standalone CMD + PowerShell 5.0/5.1/7.x repair suite for Windows 11 24H2 & older and all Windows 10 builds (10240-26100, 1507-22H2 + LTSC).',
  'modular/windows11_repair.cmd': 'Universal modular root orchestrator (23 files, Win 10-11 all builds), WOW64 Sysnative, PS 7 auto-detect, 5 CLI flags & drag-and-drop anti-pause runner.',
  'modular/lib/logging.cmd': 'Write-Log, Write-LogOnly, Get-Prop, Test-IsReparsePoint, Initialize-SessionLog (/NoLog), OS family globals.',
  'modular/lib/sleep_guard.cmd': 'In-process Win32 SetThreadExecutionState(0x80000001) sleep guard with return-value & CLM verification.',
  'modular/lib/quickedit_guard.cmd': 'Session-only Win32 SetConsoleMode QuickEdit anti-pause with CLM/WDAC detection (zero registry edits).',
  'modular/lib/terminal_host.cmd': '$env:WT_SESSION detection, auto-launch wt.exe (/c call + switch forwarding), /NoWT, /AllowScroll, OSC 9;4 progress.',
  'modular/lib/progress_ui.cmd': 'Write-Progress -Id 1 + OS-aware live [XX%] / [PAUSED (XXs)] window title countdown UI.',
  'modular/lib/temp_wim.cmd': 'Temporary split-WIM (%SystemRoot%\\Temp\\dism_usb_source.wim) cleanup helper.',
  'modular/lib/timed_prompts.cmd': 'Clear-ConsoleKeyBuffer, Read-TimedYesNo, Read-TimedIndex, & Wait-SkippableSeconds (with /NonInteractive support).',
  'modular/lib/notice_dialog.cmd': 'Show-RepairNotice 3-tier non-elevated cascade with /NonInteractive fast-exit & cmd.exe metacharacter sanitization.',
  'modular/lib/dism_compat.cmd': 'Test-DismModuleReady, Invoke-DismImageOp & Get-WindowsImageCompat (PS 5/7 Dism module -> native System32\\dism.exe fallback).',
  'modular/lib/dism_errors.cmd': 'Invoke-DismFailure: 15+ OS-aware DISM/CBS HRESULTs (build-gated 0x800f0915) + dism.log tail.',
  'modular/lib/reboot_bitlocker.cmd': 'Test-BitLockerPreBootPin (cmdlet -> Win32_EncryptableVolume CIM -> manage-bde) & Invoke-ScheduledReboot (/r /t 120).',
  'modular/steps/01_check_admin_dir.cmd': 'Checks 1 & 1b: UAC Administrator elevation (/c call + switch forwarding), unsafe launch dir guard, session log & guard init.',
  'modular/steps/02_os_info.cmd': 'OS Name, EditionID, DisplayVersion -> ReleaseId fallback, CurrentBuild, UBR, & OsFamily classification.',
  'modular/steps/03_check_runtime_locks.cmd': 'Checks 2 & 3: WinPE/MiniNT & Safe Mode blocker + active DISM/SFC/TiWorker lock detection.',
  'modular/steps/04_check_disk_reboot.cmd': 'Checks 4 & 5: NTFS DirtyBitSet (null-guarded) + CBS/WU pending reboot detection.',
  'modular/steps/05_discover_media.cmd': 'Check 6: Get-WindowsImageCompat, 15+ EditionID match, Win 10/11 branch & CU guard, .swm export (GetDirectoryName).',
  'modular/steps/06_check_services.cmd': 'Check 7: Get-ServiceStartTypeCompat (Registry/CIM .NET 4.6.0 fallback) for TrustedInstaller/CryptSvc/wuauserv/BITS.',
  'modular/steps/07_check_wsus_ncsi.cmd': 'Checks 8 & 9: Online-only WSUS UseWUServer + RepairContentServerSource=2 & dual-endpoint NCSI probe.',
  'modular/steps/08_check_power_disk.cmd': 'Checks 10 & 11: Multi-battery AC power (Win32_Battery) & free disk >= 5 GB + Invoke-DismImageOp cleanup.',
  'modular/steps/09_dism_health_scan.cmd': 'Steps 1-2: Invoke-DismImageOp CheckHealth -> 30s wait -> ScanHealth -> Healthy skip gate.',
  'modular/steps/10_dism_restore.cmd': 'Step 3: 30s wait -> Invoke-DismImageOp RestoreHealth (Local /Source or Windows Update).',
  'modular/steps/11_sfc_finalize.cmd': 'Step 4: 30s wait -> sfc /scannow, CBS [SR] log tail extraction, and 60s final restart prompt.',
  'modular/README.txt': 'Modular 23-file suite usage, CLI switches, companion split standalone overview, and official Microsoft references.',
  'README.md': 'Primary repository documentation, split standalone matrix, Windows 10/11 builds table, and official Microsoft sources.',
  'CHANGELOG.md': 'Release history from v1.0.0 through v2.0.0.',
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
    res.json({ status: 'ok', version: '2.0.0' });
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
