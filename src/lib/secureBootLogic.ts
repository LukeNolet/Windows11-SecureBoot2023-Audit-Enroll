export type TrackId = 'main' | 'compat' | 'unsupported' | 'invalid';

export interface TrackResolution {
  track: TrackId;
  label: string;
  osFamily: string;
  auditScriptId: 'check-main' | 'check-compat' | null;
  updateScriptId: 'update-main' | 'update-compat' | null;
  auditPath: string | null;
  updatePath: string | null;
  winCsFlagsSupported: boolean;
  exitCodeIfWrongTrack: number;
  notes: string;
}

export interface OsPreset {
  label: string;
  version: string;
  build: number;
  editionHint: string;
}

export const OS_BUILD_PRESETS: readonly OsPreset[] = [
  { label: 'Windows 11 26H2', version: '26H2', build: 26300, editionHint: 'Main Track · Modern APIs + WinCsFlags' },
  { label: 'Windows 11 25H2', version: '25H2', build: 26200, editionHint: 'Main Track · Modern APIs + WinCsFlags' },
  { label: 'Windows 11 24H2', version: '24H2', build: 26100, editionHint: 'Compatibility Track · Zero wmic.exe' },
  { label: 'Windows 11 23H2', version: '23H2', build: 22631, editionHint: 'Compatibility Track · Layered fallbacks' },
  { label: 'Windows 10 22H2 / ESU', version: '22H2', build: 19045, editionHint: 'Compatibility Track · ESU / LTSC safe' },
  { label: 'Windows 10 LTSC 2019', version: '1809', build: 17763, editionHint: 'Compatibility Track · ReleaseId fallback' },
  { label: 'Windows 10 1507 (RTM)', version: '1507', build: 10240, editionHint: 'Compatibility Track · Minimum build floor' },
];

export function resolveTrackByBuild(buildInput: string | number): TrackResolution {
  const parsed = typeof buildInput === 'number' ? buildInput : Number(String(buildInput).trim());
  if (!Number.isFinite(parsed) || !Number.isInteger(parsed) || parsed <= 0) {
    return {
      track: 'invalid',
      label: 'Enter a valid numeric Windows OS build',
      osFamily: 'Unknown',
      auditScriptId: null,
      updateScriptId: null,
      auditPath: null,
      updatePath: null,
      winCsFlagsSupported: false,
      exitCodeIfWrongTrack: 11,
      notes: 'Inspect CurrentBuildNumber in HKLM\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion (e.g. 19045, 26100, 26200).',
    };
  }

  if (parsed >= 26200) {
    const approxVer = parsed >= 26300 ? 'Windows 11 26H2 or newer' : 'Windows 11 25H2';
    return {
      track: 'main',
      label: 'Main Standalone Track',
      osFamily: approxVer,
      auditScriptId: 'check-main',
      updateScriptId: 'update-main',
      auditPath: 'Check-SecureBoot2023.cmd',
      updatePath: 'Update-SecureBoot.cmd',
      winCsFlagsSupported: true,
      exitCodeIfWrongTrack: 11,
      notes:
        'Uses streamlined modern APIs (Confirm-SecureBootUEFI, Get-ScheduledTask, Get-Tpm, Win32_EncryptableVolume CIM, Win32_Battery) plus live read-only WinCsFlags.exe /query --key F33E0C8E002 inspection.',
    };
  }

  if (parsed >= 10240) {
    const family = parsed >= 22000 ? 'Windows 11 (21H2–24H2)' : 'Windows 10 (1507–22H2 / LTSC / ESU)';
    return {
      track: 'compat',
      label: 'Compatibility Standalone Track',
      osFamily: family,
      auditScriptId: 'check-compat',
      updateScriptId: 'update-compat',
      auditPath: 'Check-SecureBoot2023-Compat.cmd',
      updatePath: 'Update-SecureBoot-Compat.cmd',
      winCsFlagsSupported: false,
      exitCodeIfWrongTrack: 11,
      notes:
        'Activates tiered official-API fallbacks (ReleaseId/1507, UEFISecureBootEnabled/PEFirmwareType, Win32_Tpm 1.2 vs 2.0, schtasks.exe, Win32_EncryptableVolume, BIOS registry, Defender registry) with zero deprecated wmic.exe calls.',
    };
  }

  return {
    track: 'unsupported',
    label: 'Unsupported Pre-Windows 10 Build',
    osFamily: `Legacy Build ${parsed}`,
    auditScriptId: null,
    updateScriptId: null,
    auditPath: null,
    updatePath: null,
    winCsFlagsSupported: false,
    exitCodeIfWrongTrack: 11,
    notes: 'Builds below 10240 do not support Windows 10/11 UEFI Secure Boot 2023 servicing. Both tracks exit with code 11.',
  };
}

export interface AvailableUpdatesBitDef {
  bit: number;
  hex: string;
  shortName: string;
  category: 'additive' | 'modifier' | 'revocation';
  description: string;
  setByMode1: boolean;
  setByMode2: boolean;
}

export const AVAILABLE_UPDATES_BITS: readonly AvailableUpdatesBitDef[] = [
  {
    bit: 0x0004,
    hex: '0x0004',
    shortName: 'KEK 2K CA 2023',
    category: 'additive',
    description: 'Enroll Microsoft Corporation KEK 2K CA 2023 (requires OEM PK-signed KEK payload).',
    setByMode1: true,
    setByMode2: false,
  },
  {
    bit: 0x0040,
    hex: '0x0040',
    shortName: 'Windows UEFI CA 2023 (db)',
    category: 'additive',
    description: 'Enroll Windows UEFI CA 2023 into the UEFI Signature Database (db).',
    setByMode1: true,
    setByMode2: true,
  },
  {
    bit: 0x0100,
    hex: '0x0100',
    shortName: '2023-Signed Boot Manager',
    category: 'additive',
    description: 'Apply the Windows Boot Manager signed by Windows UEFI CA 2023 (required for WindowsUEFICA2023Capable = 2).',
    setByMode1: true,
    setByMode2: false,
  },
  {
    bit: 0x0800,
    hex: '0x0800',
    shortName: 'Option ROM UEFI CA 2023 (db)',
    category: 'additive',
    description: 'Enroll Microsoft Option ROM UEFI CA 2023 into UEFI db (conditional when 0x4000 is set).',
    setByMode1: true,
    setByMode2: false,
  },
  {
    bit: 0x1000,
    hex: '0x1000',
    shortName: 'Microsoft UEFI CA 2023 (db)',
    category: 'additive',
    description: 'Enroll Microsoft UEFI CA 2023 into UEFI db for third-party UEFI drivers/loaders (conditional when 0x4000 is set).',
    setByMode1: true,
    setByMode2: false,
  },
  {
    bit: 0x4000,
    hex: '0x4000',
    shortName: 'Conditional 3rd-Party Modifier',
    category: 'modifier',
    description: 'Apply 0x0800 and 0x1000 only if Microsoft Corporation UEFI CA 2011 is already present; remains set after completion.',
    setByMode1: true,
    setByMode2: false,
  },
  {
    bit: 0x0002,
    hex: '0x0002',
    shortName: 'DBX Revocation (CVE-2023-24932)',
    category: 'revocation',
    description: 'IRREVERSIBLE: Adds older boot managers to UEFI dbx. Never set by this toolkit.',
    setByMode1: false,
    setByMode2: false,
  },
  {
    bit: 0x0080,
    hex: '0x0080',
    shortName: 'Revoke Production PCA 2011 (dbx)',
    category: 'revocation',
    description: 'IRREVERSIBLE: Revokes Microsoft Windows Production PCA 2011 in dbx. Breaks un-updated recovery/PXE media.',
    setByMode1: false,
    setByMode2: false,
  },
  {
    bit: 0x0200,
    hex: '0x0200',
    shortName: 'SVN Anti-Rollback Enforcement',
    category: 'revocation',
    description: 'IRREVERSIBLE: Advances Boot Manager Security Version Number (SVN) anti-rollback counter.',
    setByMode1: false,
    setByMode2: false,
  },
  {
    bit: 0x0400,
    hex: '0x0400',
    shortName: 'SBAT Policy Update',
    category: 'revocation',
    description: 'IRREVERSIBLE: Applies Secure Boot Advanced Targeting (SBAT) revocation policy.',
    setByMode1: false,
    setByMode2: false,
  },
];

export const REVOCATION_MASK = 0x0002 | 0x0080 | 0x0200 | 0x0400;
export const MODE_1_MASK = 0x5944;
export const MODE_2_MASK = 0x0040;

export interface DecodedBitmask {
  valid: boolean;
  value: number;
  hex: string;
  decimal: string;
  activeBits: AvailableUpdatesBitDef[];
  hasRevocationBits: boolean;
  hasPendingAdditiveBits: boolean;
  unknownBitsMask: number;
  summary: string;
}

export function parseUInt32Input(raw: string | number): number | null {
  if (typeof raw === 'number') {
    if (!Number.isFinite(raw) || !Number.isInteger(raw)) return null;
    return raw >>> 0;
  }
  const trimmed = raw.trim();
  if (trimmed.length === 0) return null;
  if (/^0x[0-9a-fA-F]+$/.test(trimmed)) {
    const val = Number.parseInt(trimmed.slice(2), 16);
    return Number.isFinite(val) ? val >>> 0 : null;
  }
  if (/^-?\d+$/.test(trimmed)) {
    const val = Number.parseInt(trimmed, 10);
    return Number.isFinite(val) ? val >>> 0 : null;
  }
  return null;
}

export function decodeAvailableUpdates(raw: string | number): DecodedBitmask {
  const val = parseUInt32Input(raw);
  if (val === null) {
    return {
      valid: false,
      value: 0,
      hex: '0x0000',
      decimal: '0',
      activeBits: [],
      hasRevocationBits: false,
      hasPendingAdditiveBits: false,
      unknownBitsMask: 0,
      summary: 'Enter a valid hexadecimal (e.g. 0x5944) or decimal DWORD value.',
    };
  }

  const activeBits = AVAILABLE_UPDATES_BITS.filter((b) => (val & b.bit) !== 0);
  const knownMask = AVAILABLE_UPDATES_BITS.reduce((acc, b) => acc | b.bit, 0);
  const unknownBitsMask = (val & ~knownMask) >>> 0;
  const hasRevocationBits = (val & REVOCATION_MASK) !== 0;
  const hasPendingAdditiveBits = (val & 0x1944) !== 0;
  const hex = `0x${val.toString(16).toUpperCase().padStart(4, '0')}`;

  let summary = 'Cleared / No flags queued.';
  if (val !== 0) {
    if (hasRevocationBits) {
      summary = 'Contains irreversible DBX revocation bit(s). Do not deploy until 2023 Boot Manager and all recovery media are verified.';
    } else if (val === MODE_1_MASK) {
      summary = 'Microsoft recommended additive bundle (Mode 1: KEK 2023 + Windows UEFI CA 2023 + conditional 3rd-party CAs + 2023 Boot Manager).';
    } else if (val === MODE_2_MASK) {
      summary = 'Minimal staged additive update (Mode 2: Windows UEFI CA 2023 db only).';
    } else if (hasPendingAdditiveBits) {
      summary = 'Additive 2023 certificate or Boot Manager flags queued (reboot required to commit to UEFI NVRAM).';
    } else if ((val & 0x4000) !== 0 && unknownBitsMask === 0) {
      summary = 'Conditional 3rd-party modifier (0x4000) retained after additive flags completed.';
    } else {
      summary = 'Custom or vendor-specific AvailableUpdates bitmask.';
    }
  }

  return {
    valid: true,
    value: val,
    hex,
    decimal: String(val),
    activeBits,
    hasRevocationBits,
    hasPendingAdditiveBits,
    unknownBitsMask,
    summary,
  };
}

export interface DecodedErrorInfo {
  valid: boolean;
  hex: string;
  severity: 'ok' | 'warning' | 'error' | 'unknown';
  title: string;
  explanation: string;
  remediation: string;
}

const KNOWN_SB_ERRORS: Record<
  string,
  { severity: 'ok' | 'warning' | 'error'; title: string; explanation: string; remediation: string }
> = {
  '0x00000000': {
    severity: 'ok',
    title: 'No Servicing Errors',
    explanation: 'UEFICA2023Error is 0x00000000 (STATUS_SUCCESS).',
    remediation: 'No error remediation needed.',
  },
  '0x80070005': {
    severity: 'error',
    title: 'E_ACCESSDENIED (Access Denied)',
    explanation: 'Registry ACLs, endpoint security Tamper Protection, or UEFI firmware locked Secure Boot variable updates.',
    remediation: 'Verify elevated admin token, check endpoint security tamper protection logs, and inspect OEM BIOS Secure Boot lock settings.',
  },
  '0x80070013': {
    severity: 'error',
    title: 'ERROR_WRITE_PROTECT (Firmware Write-Protected)',
    explanation: 'UEFI firmware rejected the NVRAM write because the firmware store is write-protected or locked.',
    remediation: 'Install the latest OEM BIOS/UEFI firmware update and reboot before re-staging Secure Boot updates.',
  },
  '0x80070032': {
    severity: 'error',
    title: 'ERROR_NOT_SUPPORTED (Unsupported Operation)',
    explanation: 'UEFI firmware does not support the requested Secure Boot variable update or OEM PK-signed KEK payload.',
    remediation: 'Update OEM BIOS/UEFI firmware first; if KEK 2023 is not yet signed by the OEM, test Mode 2 (0x0040) after BIOS update.',
  },
  '0x80070057': {
    severity: 'error',
    title: 'E_INVALIDARG (Invalid Parameter / Payload)',
    explanation: 'Firmware rejected the payload format or an OEM-signed KEK 2023 update is missing for this hardware.',
    remediation: 'Check latest Windows cumulative updates and OEM UEFI BIOS release notes for Secure Boot 2023 KEK support.',
  },
  '0x800705B4': {
    severity: 'warning',
    title: 'ERROR_TIMEOUT (Servicing Timeout)',
    explanation: 'The Secure Boot servicing operation timed out waiting on firmware or NVRAM commit.',
    remediation: 'Perform a full Restart (not Fast Startup Shutdown) while on AC power and re-run the audit script.',
  },
  '0xC0000022': {
    severity: 'error',
    title: 'STATUS_ACCESS_DENIED (Kernel / Firmware)',
    explanation: 'Kernel or UEFI firmware rejected the Secure Boot NVRAM update request.',
    remediation: 'Confirm Secure Boot is in User/Deployed Mode (SetupMode = 0) and apply the latest OEM BIOS update.',
  },
  '0xC000009A': {
    severity: 'error',
    title: 'STATUS_INSUFFICIENT_RESOURCES (NVRAM Space)',
    explanation: 'UEFI NVRAM storage exhausted when attempting to append the 2023 certificate payload.',
    remediation: 'Update OEM BIOS/UEFI firmware to reclaim NVRAM space and clear stale UEFI boot entries if necessary.',
  },
};

export function decodeSecureBootError(raw: string | number): DecodedErrorInfo {
  const val = parseUInt32Input(raw);
  if (val === null) {
    return {
      valid: false,
      hex: 'Invalid',
      severity: 'unknown',
      title: 'Unrecognized Error Format',
      explanation: 'Enter a 32-bit hex code (e.g. 0x80070005) or signed/unsigned decimal DWORD (e.g. -2147024891).',
      remediation: 'Copy the UEFICA2023Error value reported by Check-SecureBoot2023.cmd.',
    };
  }
  const hex = `0x${val.toString(16).toUpperCase().padStart(8, '0')}`;
  const match = KNOWN_SB_ERRORS[hex];
  if (match) {
    return { valid: true, hex, ...match };
  }
  return {
    valid: true,
    hex,
    severity: 'warning',
    title: 'Unmapped HRESULT / NTSTATUS Code',
    explanation: 'Refer to the Microsoft-Windows-TPM-WMI System Event Log (Event IDs 1032, 1795, 1796, 1802, 1803) for OEM-specific firmware details.',
    remediation: 'Inspect the latest TPM-WMI event message and check OEM BIOS update advisories.',
  };
}

export interface TpmWmiEventDef {
  id: number;
  category: 'status' | 'blocker';
  title: string;
  meaning: string;
}

export const TPM_WMI_EVENTS: readonly TpmWmiEventDef[] = [
  { id: 1808, category: 'status', title: '2023 CA Update Completed', meaning: 'Windows confirmed UEFI Secure Boot 2023 certificates and Boot Manager are updated. Supersedes older historical blocker events.' },
  { id: 1801, category: 'status', title: '2023 CA Available / Pending Reboot', meaning: 'Secure Boot 2023 certificate updates are staged and awaiting a full restart to commit to UEFI NVRAM.' },
  { id: 1032, category: 'blocker', title: 'Secure Boot Update Blocked', meaning: 'Servicing blocked due to firmware compatibility or policy constraint.' },
  { id: 1795, category: 'blocker', title: 'Firmware Returned Error on Variable Update', meaning: 'UEFI firmware rejected the signed certificate update (often requires an OEM BIOS update).' },
  { id: 1796, category: 'blocker', title: 'Secure Boot Update Error Encountered', meaning: 'Windows encountered an error staging or committing the Secure Boot update.' },
  { id: 1802, category: 'blocker', title: 'Known Firmware Issue Blocklist', meaning: 'Device firmware is flagged for a known OEM Secure Boot issue; update BIOS first.' },
  { id: 1803, category: 'blocker', title: 'Missing OEM PK-Signed KEK Update', meaning: 'No matching OEM-signed KEK 2K CA 2023 payload was found for this platform.' },
];

export interface GateScenario {
  selectedTrack: 'main' | 'compat';
  osBuild: number;
  firmwareType: 'uefi' | 'legacy';
  secureBootEnabled: boolean;
  setupMode: 0 | 1;
  alreadyFullyCompliant: boolean;
  taskPresent: boolean;
  taskDisabled: boolean;
  payloadBinsPresent: boolean;
  pendingRebootOrBios: boolean;
  deploymentMode: '1' | '2' | 'Q';
  powerSource: 'ac' | 'battery-abort' | 'battery-override';
  bitLockerState: 'off' | 'active-rc2' | 'active-rc0' | 'active-declined';
}

export interface GateStepResult {
  checkNumber: number;
  name: string;
  mutating: boolean;
  status: 'pass' | 'skip' | 'block' | 'not-reached';
  detail: string;
}

export interface GateSimulationResult {
  exitCode: number;
  outcome: 'staged' | 'skipped' | 'blocked' | 'aborted';
  bitLockerTouched: boolean;
  registryTouched: boolean;
  stagedMaskHex: string | null;
  summary: string;
  steps: GateStepResult[];
}

export function simulateEnrollmentGates(s: GateScenario): GateSimulationResult {
  const steps: GateStepResult[] = [];
  const trackMismatch =
    (s.selectedTrack === 'main' && s.osBuild < 26200) ||
    (s.selectedTrack === 'compat' && (s.osBuild >= 26200 || s.osBuild < 10240));

  const pushUnreached = (fromCheck: number) => {
    const names: Record<number, { name: string; mutating: boolean }> = {
      1: { name: 'UEFI Secure Boot & 2023 Compliance', mutating: false },
      2: { name: 'Servicing Task & 2023 .bin Payloads', mutating: false },
      3: { name: 'Pending OS / UEFI Firmware Restarts', mutating: false },
      4: { name: 'Deployment Mode Selection', mutating: false },
      5: { name: 'Power source (battery needs CONTINUE)', mutating: false },
      6: { name: 'BitLocker Recovery Key & Suspension', mutating: true },
      7: { name: 'Additive AvailableUpdates Staging', mutating: true },
    };
    for (let c = fromCheck; c <= 7; c++) {
      steps.push({
        checkNumber: c,
        name: names[c].name,
        mutating: names[c].mutating,
        status: 'not-reached',
        detail: 'Skipped because execution exited cleanly at an earlier gate.',
      });
    }
  };

  if (trackMismatch) {
    pushUnreached(1);
    return {
      exitCode: 11,
      outcome: 'blocked',
      bitLockerTouched: false,
      registryTouched: false,
      stagedMaskHex: null,
      summary: `OS Track Boundary Guard triggered (Exit 11): Build ${s.osBuild} does not match the ${s.selectedTrack === 'main' ? 'Main (26200+)' : 'Compatibility (10240–26199)'} track.`,
      steps,
    };
  }

  // Check 1/7 (Read-only)
  if (s.firmwareType === 'legacy') {
    steps.push({
      checkNumber: 1,
      name: 'UEFI Secure Boot & 2023 Compliance',
      mutating: false,
      status: 'block',
      detail: 'Legacy BIOS / CSM detected. UEFI Native mode is required (Exit 3).',
    });
    pushUnreached(2);
    return {
      exitCode: 3,
      outcome: 'blocked',
      bitLockerTouched: false,
      registryTouched: false,
      stagedMaskHex: null,
      summary: 'Blocked at Check 1/7 (Exit 3): System is not running in UEFI mode. BitLocker was untouched.',
      steps,
    };
  }
  if (!s.secureBootEnabled) {
    steps.push({
      checkNumber: 1,
      name: 'UEFI Secure Boot & 2023 Compliance',
      mutating: false,
      status: 'block',
      detail: 'Secure Boot is disabled in UEFI firmware (Exit 4).',
    });
    pushUnreached(2);
    return {
      exitCode: 4,
      outcome: 'blocked',
      bitLockerTouched: false,
      registryTouched: false,
      stagedMaskHex: null,
      summary: 'Blocked at Check 1/7 (Exit 4): Enable Secure Boot in UEFI settings first. BitLocker was untouched.',
      steps,
    };
  }
  if (s.setupMode === 1) {
    steps.push({
      checkNumber: 1,
      name: 'UEFI Secure Boot & 2023 Compliance',
      mutating: false,
      status: 'block',
      detail: 'UEFI SetupMode = 1 (no Platform Key enrolled). Restore factory keys first (Exit 8).',
    });
    pushUnreached(2);
    return {
      exitCode: 8,
      outcome: 'blocked',
      bitLockerTouched: false,
      registryTouched: false,
      stagedMaskHex: null,
      summary: 'Blocked at Check 1/7 (Exit 8): Firmware is in Setup Mode. BitLocker was untouched.',
      steps,
    };
  }
  if (s.alreadyFullyCompliant) {
    steps.push({
      checkNumber: 1,
      name: 'UEFI Secure Boot & 2023 Compliance',
      mutating: false,
      status: 'skip',
      detail: 'Windows UEFI CA 2023, KEK 2023, and 2023 Boot Manager are already active (Exit 0).',
    });
    pushUnreached(2);
    return {
      exitCode: 0,
      outcome: 'skipped',
      bitLockerTouched: false,
      registryTouched: false,
      stagedMaskHex: null,
      summary: 'Already compliant at Check 1/7 (Exit 0): Skipped cleanly without touching BitLocker or the registry.',
      steps,
    };
  }
  steps.push({
    checkNumber: 1,
    name: 'UEFI Secure Boot & 2023 Compliance',
    mutating: false,
    status: 'pass',
    detail: 'UEFI Secure Boot Enabled, SetupMode = 0 (User/Deployed Mode); 2023 enrollment required.',
  });

  // Check 2/7 (Read-only)
  if (!s.taskPresent || !s.payloadBinsPresent) {
    steps.push({
      checkNumber: 2,
      name: 'Servicing Task & 2023 .bin Payloads',
      mutating: false,
      status: 'block',
      detail: !s.taskPresent
        ? 'Missing \\Microsoft\\Windows\\PI\\Secure-Boot-Update scheduled task (Exit 9).'
        : 'Missing non-DBX 2023 CA .bin payloads under System32\\SecureBootUpdates (Exit 9).',
    });
    pushUnreached(3);
    return {
      exitCode: 9,
      outcome: 'blocked',
      bitLockerTouched: false,
      registryTouched: false,
      stagedMaskHex: null,
      summary: 'Blocked at Check 2/7 (Exit 9): Install latest Windows cumulative updates first. BitLocker was untouched.',
      steps,
    };
  }
  if (s.taskDisabled) {
    steps.push({
      checkNumber: 2,
      name: 'Servicing Task & 2023 .bin Payloads',
      mutating: false,
      status: 'block',
      detail: 'Scheduled task Secure-Boot-Update is Disabled (Exit 12).',
    });
    pushUnreached(3);
    return {
      exitCode: 12,
      outcome: 'blocked',
      bitLockerTouched: false,
      registryTouched: false,
      stagedMaskHex: null,
      summary: 'Blocked at Check 2/7 (Exit 12): Re-enable Secure-Boot-Update task before running. BitLocker was untouched.',
      steps,
    };
  }
  steps.push({
    checkNumber: 2,
    name: 'Servicing Task & 2023 .bin Payloads',
    mutating: false,
    status: 'pass',
    detail: 'Scheduled task ready and non-DBX 2023 CA .bin payloads verified.',
  });

  // Check 3/7 (Read-only)
  if (s.pendingRebootOrBios) {
    steps.push({
      checkNumber: 3,
      name: 'Pending OS / UEFI Firmware Restarts',
      mutating: false,
      status: 'block',
      detail: 'Pending OS reboot or OEM BIOS/UEFI capsule flash detected (ConfigManagerErrorCode = 14) (Exit 5).',
    });
    pushUnreached(4);
    return {
      exitCode: 5,
      outcome: 'blocked',
      bitLockerTouched: false,
      registryTouched: false,
      stagedMaskHex: null,
      summary: 'Blocked at Check 3/7 (Exit 5): Never combine OEM BIOS flashes with Secure Boot NVRAM updates. BitLocker was untouched.',
      steps,
    };
  }
  steps.push({
    checkNumber: 3,
    name: 'Pending OS / UEFI Firmware Restarts',
    mutating: false,
    status: 'pass',
    detail: 'No pending OS restart or queued OEM BIOS/UEFI firmware flash.',
  });

  // Check 4/7 (Read-only)
  if (s.deploymentMode === 'Q') {
    steps.push({
      checkNumber: 4,
      name: 'Deployment Mode Selection',
      mutating: false,
      status: 'block',
      detail: 'Operator selected [Q] Cancel before BitLocker or registry changes (Exit 6).',
    });
    pushUnreached(5);
    return {
      exitCode: 6,
      outcome: 'aborted',
      bitLockerTouched: false,
      registryTouched: false,
      stagedMaskHex: null,
      summary: 'Aborted at Check 4/7 (Exit 6): Operator cancelled cleanly without touching BitLocker.',
      steps,
    };
  }
  const maskHex = s.deploymentMode === '1' ? '0x5944' : '0x0040';
  steps.push({
    checkNumber: 4,
    name: 'Deployment Mode Selection',
    mutating: false,
    status: 'pass',
    detail:
      s.deploymentMode === '1'
        ? 'Mode 1 selected: Full additive 2023 CA + KEK + Boot Manager (0x5944).'
        : 'Mode 2 selected: Windows UEFI CA 2023 db only (0x0040).',
  });

  // Check 5/7 (Read-only Power Source check BEFORE BitLocker)
  if (s.powerSource === 'battery-abort') {
    steps.push({
      checkNumber: 5,
      name: 'Power source (battery needs CONTINUE)',
      mutating: false,
      status: 'block',
      detail: 'Get-ToolkitPowerSource reported battery power; the operator did not type CONTINUE (Exit 6).',
    });
    pushUnreached(6);
    return {
      exitCode: 6,
      outcome: 'aborted',
      bitLockerTouched: false,
      registryTouched: false,
      stagedMaskHex: null,
      summary: 'Aborted safely at Check 5/7 (Exit 6): Battery abort occurred BEFORE Check 6/7, so BitLocker was never suspended.',
      steps,
    };
  }
  steps.push({
    checkNumber: 5,
    name: 'Power source (battery needs CONTINUE)',
    mutating: false,
    status: 'pass',
    detail:
      s.powerSource === 'ac'
        ? 'Get-ToolkitPowerSource reported AC power or no battery; the check passes without a question.'
        : 'Battery power detected; the operator typed CONTINUE to go on.',
  });

  // Check 6/7 (First mutating step: BitLocker Safety Gate)
  if (s.bitLockerState === 'active-declined') {
    steps.push({
      checkNumber: 6,
      name: 'BitLocker Recovery Key & Suspension',
      mutating: true,
      status: 'block',
      detail: 'Recovery Key backup declined; BitLocker left active (Exit 2). Choosing Q at the suspension mode instead cancels with Exit 6.',
    });
    pushUnreached(7);
    return {
      exitCode: 2,
      outcome: 'aborted',
      bitLockerTouched: false,
      registryTouched: false,
      stagedMaskHex: null,
      summary: 'Aborted at Check 6/7 (Exit 2): BitLocker was left active and AvailableUpdates was not modified.',
      steps,
    };
  }
  const bitLockerTouched = s.bitLockerState === 'active-rc2' || s.bitLockerState === 'active-rc0';
  steps.push({
    checkNumber: 6,
    name: 'BitLocker Recovery Key & Suspension',
    mutating: true,
    status: 'pass',
    detail:
      s.bitLockerState === 'off'
        ? 'BitLocker / Device Encryption is already OFF or SUSPENDED.'
        : s.bitLockerState === 'active-rc2'
          ? 'Recovery key backup confirmed and SUSPEND typed after APPLY; suspended via DisableCount=2 / -rc 2 (auto-resumes after 2 reboots).'
          : 'Recovery key backup confirmed and SUSPEND typed after APPLY; suspended via DisableCount=0 / -rc 0 (manual re-enable required).',
  });

  // Check 7/7 (Staging)
  steps.push({
    checkNumber: 7,
    name: 'Additive AvailableUpdates Staging',
    mutating: true,
    status: 'pass',
    detail: `Merged ${maskHex} via unsigned [uint32] -bor (zero DBX revocation bits), triggered Secure-Boot-Update task, waited 10s for status report.`,
  });

  return {
    exitCode: 0,
    outcome: 'staged',
    bitLockerTouched,
    registryTouched: true,
    stagedMaskHex: maskHex,
    summary: `Staged ${maskHex} cleanly (Exit 0). Perform 1–2 full restarts on AC power, then run the matching audit script.`,
    steps,
  };
}
