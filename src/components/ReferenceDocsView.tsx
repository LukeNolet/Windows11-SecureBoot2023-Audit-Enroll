import { ExternalLink } from 'lucide-react';
import type { DocsApiResponse } from '../types';

interface ReferenceDocsViewProps {
  docs: DocsApiResponse | null;
  loading: boolean;
}

const EXIT_CODES = [
  { code: '0', audit: 'Fully Ready (2023 DB, KEK 2023 & 2023 BootMgr active)', update: 'Completed staging (or already fully compliant / skipped)' },
  { code: '1', audit: 'UAC declined/failed or Legacy BIOS / CSM mode', update: 'UAC elevation declined, timed out, or failed' },
  { code: '2', audit: '—', update: 'BitLocker backup/suspension declined or failed' },
  { code: '3', audit: 'Error reading UEFI db variable', update: 'Secure Boot unsupported / Legacy BIOS / CSM mode' },
  { code: '4', audit: 'Hardware/firmware blocker (Secure Boot off or SetupMode = 1)', update: 'Secure Boot disabled in UEFI firmware' },
  { code: '5', audit: '—', update: 'Pending OS reboot or OEM BIOS/UEFI firmware update conflict' },
  { code: '6', audit: '—', update: 'Cancelled at mode selection or AC power confirmation' },
  { code: '7', audit: '—', update: 'Registry write blocked (ACL or endpoint Tamper Protection)' },
  { code: '8', audit: '—', update: 'UEFI firmware in SetupMode = 1 (restore factory keys first)' },
  { code: '9', audit: '—', update: 'Missing Secure-Boot-Update task or 2023 CA .bin payloads' },
  { code: '10', audit: 'Action Needed (missing Windows UEFI CA 2023 or partial rollout)', update: '—' },
  { code: '11', audit: 'Wrong OS track (25H2+ vs <= 24H2 / pre-Win10)', update: 'Wrong OS track (25H2+ vs <= 24H2 / pre-Win10)' },
  { code: '12', audit: '—', update: '\\Microsoft\\Windows\\PI\\Secure-Boot-Update task is disabled' },
  { code: '20', audit: 'Update Staged / Reboot Required (InProgress / PendingReboot)', update: '—' },
  { code: '99', audit: 'Embedded PowerShell payload marker not found', update: 'Embedded PowerShell payload marker not found' },
];

const FALLBACK_LAYERS = [
  { capability: 'Admin Check', primary: '%SYS_DIR%\\fltmc.exe', fallback: '%SYS_DIR%\\whoami.exe /groups (S-1-16-12288, High integrity)', degradation: 'Prompted signed System32\\cmd.exe UAC elevation (60s, No)' },
  { capability: 'OS Version', primary: 'CurrentVersion\\DisplayVersion', fallback: 'CurrentVersion\\ReleaseId (Win10 1507–2004)', degradation: '[Environment]::OSVersion.Version.Build + 1507 floor' },
  { capability: 'Secure Boot', primary: 'Confirm-SecureBootUEFI', fallback: 'SecureBoot\\State\\UEFISecureBootEnabled', degradation: 'PEFirmwareType (2 = UEFI) -> Legacy BIOS blocker' },
  { capability: 'TPM 1.2 / 2.0', primary: 'Get-Tpm + Win32_Tpm.SpecVersion', fallback: 'Win32_Tpm IsEnabled/IsActivated', degradation: 'Advisory only on Win10 (never mislabels TPM 1.2)' },
  { capability: 'BitLocker', primary: 'State: Win32_EncryptableVolume (shared Get-ToolkitBitLockerState); suspend: Suspend-BitLocker', fallback: 'State: Get-BitLockerVolume; suspend: Win32_EncryptableVolume.DisableKeyProtectors', degradation: 'Unknown state asks the operator; suspend falls back to manage-bde -protectors -disable -rc 2|0' },
  { capability: 'Scheduled Task', primary: 'Get-ScheduledTask / Start-ScheduledTask', fallback: 'schtasks.exe (/query /fo LIST / /run)', degradation: 'Remediation guidance to install cumulative/ESU update' },
  { capability: 'Console Host', primary: 'Auto Windows Terminal (wt.exe -w new)', fallback: 'conhost.exe (suppresses OSC 9;4)', degradation: '250 ms key-flushed ENTER/ESC wait (skips if redirected)' },
];

const MICROSOFT_DOCS = [
  { title: 'Windows Secure Boot Key Creation and Management Guidance', url: 'https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/windows-secure-boot-key-creation-and-management-guidance' },
  { title: 'Registry Key Updates for Secure Boot (IT-Managed Devices)', url: 'https://support.microsoft.com/en-us/topic/registry-key-updates-for-secure-boot-windows-devices-with-it-managed-updates-a7be69c9-4634-42e1-9ca1-df06f43f360d' },
  { title: 'Win32_EncryptableVolume::DisableKeyProtectors (DisableCount)', url: 'https://learn.microsoft.com/en-us/windows/win32/secprov/disablekeyprotectors-win32-encryptablevolume' },
  { title: 'manage-bde protectors Command-Line Reference (-rc)', url: 'https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/manage-bde-protectors' },
  { title: 'Win32_Battery Class (BatteryStatus Values)', url: 'https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-battery' },
  { title: 'Well-Known Security Identifiers (S-1-16-12288 High Mandatory Level)', url: 'https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/manage/understand-security-identifiers' },
];

export function ReferenceDocsView({ docs, loading }: ReferenceDocsViewProps) {
  const latestChangelogSection = docs?.changelog
    ? docs.changelog.split('\n## [3.0.0]')[0].trim()
    : '';

  return (
    <div className="space-y-6">
      <div className="flex flex-col gap-1">
        <h1 className="text-2xl font-bold tracking-tight text-slate-900">Reference &amp; Changelog</h1>
        <p className="text-sm text-slate-600">
          Complete exit code contract, Compatibility track fallback chain, official Microsoft Learn references, and live v4.1.0 release notes.
        </p>
      </div>

      {/* Exit Codes */}
      <section className="bg-white border border-slate-200 rounded-lg p-6 space-y-4">
        <h2 className="text-base font-semibold text-slate-900">Exit Code Reference</h2>
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse text-xs">
            <thead>
              <tr className="border-b border-slate-200 font-semibold text-slate-500">
                <th className="py-2 pr-3 w-20">Exit Code</th>
                <th className="py-2 px-3">Audit Scripts (Check-*)</th>
                <th className="py-2 pl-3">Enrollment Scripts (Update-*)</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {EXIT_CODES.map((row) => (
                <tr key={row.code} className="hover:bg-slate-50/70">
                  <td className="py-2 pr-3 font-mono font-semibold text-slate-900 tabular-nums">{row.code}</td>
                  <td className="py-2 px-3 text-slate-700">{row.audit}</td>
                  <td className="py-2 pl-3 text-slate-700">{row.update}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      {/* Compatibility Fallback Chain */}
      <section className="bg-white border border-slate-200 rounded-lg p-6 space-y-4">
        <h2 className="text-base font-semibold text-slate-900">Compatibility Track Fallback Layers (-Compat scripts)</h2>
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse text-xs">
            <thead>
              <tr className="border-b border-slate-200 font-semibold text-slate-500">
                <th className="py-2 pr-3">Capability</th>
                <th className="py-2 px-3">Layer 1 (Primary)</th>
                <th className="py-2 px-3">Layer 2 (Fallback)</th>
                <th className="py-2 pl-3">Layer 3 / Safe Degradation</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {FALLBACK_LAYERS.map((row) => (
                <tr key={row.capability} className="hover:bg-slate-50/70">
                  <td className="py-2.5 pr-3 font-medium text-slate-900 whitespace-nowrap">{row.capability}</td>
                  <td className="py-2.5 px-3 font-mono text-slate-700">{row.primary}</td>
                  <td className="py-2.5 px-3 font-mono text-slate-700">{row.fallback}</td>
                  <td className="py-2.5 pl-3 text-slate-600">{row.degradation}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      {/* Live v4.1.0 Changelog + Official Microsoft Learn References */}
      <div className="grid grid-cols-1 xl:grid-cols-12 gap-6 items-start">
        <section className="xl:col-span-7 bg-white border border-slate-200 rounded-lg p-6 space-y-3">
          <h2 className="text-base font-semibold text-slate-900">CHANGELOG.md (v4.1.0)</h2>
          {loading ? (
            <div className="h-48 bg-slate-100 rounded animate-pulse" />
          ) : (
            <pre className="text-xs font-mono text-slate-700 bg-slate-50 border border-slate-200 rounded-md p-4 overflow-x-auto whitespace-pre-wrap leading-relaxed max-h-96">
              {latestChangelogSection || 'Unable to load CHANGELOG.md.'}
            </pre>
          )}
        </section>

        <section className="xl:col-span-5 bg-white border border-slate-200 rounded-lg p-6 space-y-3">
          <h2 className="text-base font-semibold text-slate-900">Official Microsoft Documentation</h2>
          <ul className="divide-y divide-slate-100 text-xs">
            {MICROSOFT_DOCS.map((doc) => (
              <li key={doc.url} className="py-2.5 first:pt-0 last:pb-0">
                <a
                  href={doc.url}
                  target="_blank"
                  rel="noreferrer"
                  className="inline-flex items-start justify-between gap-2 w-full text-slate-700 hover:text-[#0067B8] transition-colors"
                >
                  <span className="leading-relaxed font-medium">{doc.title}</span>
                  <ExternalLink className="w-3.5 h-3.5 shrink-0 mt-0.5 text-slate-400" aria-hidden="true" />
                </a>
              </li>
            ))}
          </ul>
        </section>
      </div>
    </div>
  );
}
