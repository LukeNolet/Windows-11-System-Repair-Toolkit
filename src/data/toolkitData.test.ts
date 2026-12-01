import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { DEFAULT_SIM_CONFIG, runRepairSimulation } from './toolkitData.ts';

describe('runRepairSimulation v2.0.0 Windows 10 & Windows 11 compatibility layers', () => {
  it('applies Windows 10 1507 (10240) compatibility fallbacks (ReleaseId, .NET 4.6.0 StartType, dual NCSI)', () => {
    const res = runRepairSimulation({
      ...DEFAULT_SIM_CONFIG,
      hostTerminal: 'conhost',
      osBuild: '10240 (Win 10 1507)',
      edition: 'Core',
      imageHealthState: 'Repairable',
      dismOutcome: 'ok',
      sfcOutcome: 'repaired',
    });

    assert.equal(res.exitCode, 0);
    assert.match(res.finalTitle, /Windows 10 System Repair/);

    const osStep = res.steps.find((s) => s.id === 't1-os');
    assert.ok(osStep);
    assert.match(osStep.detail, /ReleaseId fallback/);

    const svcStep = res.steps.find((s) => s.id === 't3-services');
    assert.ok(svcStep);
    assert.match(svcStep.detail, /\.NET 4\.6\.0 compat/);

    const ncsiStep = res.steps.find((s) => s.id === 't3-wsus-ncsi');
    assert.ok(ncsiStep);
    assert.match(ncsiStep.detail, /msftncsi\.com\/ncsi\.txt/);
  });

  it('matches 19041 base WIM on Windows 10 22H2 (19045) shared enablement branch and skips Tier 3 network checks', () => {
    const res = runRepairSimulation({
      ...DEFAULT_SIM_CONFIG,
      osBuild: '19045 (Win 10 22H2)',
      localMedia: 'shared-enablement-19041',
      wsusEnabled: true,
      ncsiOnline: false,
      imageHealthState: 'Repairable',
      dismOutcome: 'ok',
      sfcOutcome: 'clean',
    });

    assert.equal(res.exitCode, 0);
    assert.equal(res.useLocalMedia, true);

    const mediaStep = res.steps.find((s) => s.id === 't2-media');
    assert.ok(mediaStep);
    assert.equal(mediaStep.status, 'pass');
    assert.equal(mediaStep.statusBadge, 'Shared Branch OK');

    const wsusStep = res.steps.find((s) => s.id === 't3-wsus-ncsi');
    assert.ok(wsusStep);
    assert.equal(wsusStep.status, 'skipped');
  });

  it('blocks cross-generation Windows 11 26100 ISO on Windows 10 and falls back to Online WU', () => {
    const res = runRepairSimulation({
      ...DEFAULT_SIM_CONFIG,
      osBuild: '19045 (Win 10 22H2)',
      localMedia: 'mismatched-26100-iso',
      ncsiOnline: true,
      imageHealthState: 'Healthy',
    });

    assert.equal(res.exitCode, 0);
    assert.equal(res.useLocalMedia, false);

    const mediaStep = res.steps.find((s) => s.id === 't2-media');
    assert.ok(mediaStep);
    assert.equal(mediaStep.status, 'warn');
    assert.equal(mediaStep.statusBadge, 'OS Generation Mismatch');
  });

  it('sets explicit statusBadge on ScanHealth for both Repairable (warn) and Healthy (pass/skip)', () => {
    const corrupt = runRepairSimulation({
      ...DEFAULT_SIM_CONFIG,
      imageHealthState: 'Repairable',
    });
    const scanCorrupt = corrupt.steps.find((s) => s.id === 'pipe-health-scan');
    assert.ok(scanCorrupt);
    assert.equal(scanCorrupt.status, 'warn');
    assert.equal(scanCorrupt.statusBadge, 'Corruption Detected — Repairing');

    const healthy = runRepairSimulation({
      ...DEFAULT_SIM_CONFIG,
      imageHealthState: 'Healthy',
      forceRestoreWhenHealthy: false,
    });
    const scanHealthy = healthy.steps.find((s) => s.id === 'pipe-health-scan');
    assert.ok(scanHealthy);
    assert.equal(scanHealthy.status, 'pass');
    assert.equal(scanHealthy.statusBadge, 'Healthy — Skip Gate');
    assert.equal(healthy.steps.find((s) => s.id === 'pipe-restore'), undefined);
  });

  it('uses Home/Core CIM/manage-bde BitLocker fallback note on Code 3010 reboot', () => {
    const res = runRepairSimulation({
      ...DEFAULT_SIM_CONFIG,
      osBuild: '19045 (Win 10 22H2)',
      edition: 'Core',
      dismOutcome: '3010-reboot',
      bitLockerPin: true,
    });

    assert.equal(res.exitCode, 3010);
    assert.equal(res.recommendedStandalone, 'windows_repair_compat.cmd');
    assert.ok(res.noticeLines?.some((l) => l.includes('Win32_EncryptableVolume CIM / manage-bde.exe')));
  });

  it('routes 25H2+ builds to windows11_repair.cmd and 24H2-and-older builds to windows_repair_compat.cmd', () => {
    const res25h2 = runRepairSimulation({
      ...DEFAULT_SIM_CONFIG,
      osBuild: '26200 (Win 11 25H2)',
      hostTerminal: 'wt',
    });
    assert.equal(res25h2.recommendedStandalone, 'windows11_repair.cmd');
    assert.equal(res25h2.steps[0].statusBadge, 'WT Auto-Launch');

    const res24h2 = runRepairSimulation({
      ...DEFAULT_SIM_CONFIG,
      osBuild: '26100 (Win 11 24H2)',
      hostTerminal: 'wt',
    });
    assert.equal(res24h2.recommendedStandalone, 'windows_repair_compat.cmd');
  });
});

