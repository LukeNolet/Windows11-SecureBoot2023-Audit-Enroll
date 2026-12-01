import { useEffect, useState } from 'react';
import {
  BookOpen,
  Cpu,
  FileCode2,
  LayoutDashboard,
  Menu,
  Shield,
  SlidersHorizontal,
  X,
} from 'lucide-react';
import { BitmaskErrorView } from './components/BitmaskErrorView';
import { GateSimulatorView } from './components/GateSimulatorView';
import { OverviewView } from './components/OverviewView';
import { ReferenceDocsView } from './components/ReferenceDocsView';
import { ScriptInspectorView } from './components/ScriptInspectorView';
import type { DocsApiResponse, NavSection, ScriptsApiResponse, ToolkitScript } from './types';

const NAV_ITEMS: { id: NavSection; label: string; icon: typeof LayoutDashboard }[] = [
  { id: 'overview', label: 'Overview & Tracks', icon: LayoutDashboard },
  { id: 'scripts', label: 'Script Inspector', icon: FileCode2 },
  { id: 'decoder', label: 'Bitmask & Errors', icon: Cpu },
  { id: 'simulator', label: 'Gate Simulator', icon: SlidersHorizontal },
  { id: 'reference', label: 'Reference & Docs', icon: BookOpen },
];

export function App() {
  const [section, setSection] = useState<NavSection>('overview');
  const [selectedScriptId, setSelectedScriptId] = useState<string>('check-main');
  const [scripts, setScripts] = useState<ToolkitScript[]>([]);
  const [docs, setDocs] = useState<DocsApiResponse | null>(null);
  const [loadingScripts, setLoadingScripts] = useState(true);
  const [loadingDocs, setLoadingDocs] = useState(true);
  const [scriptsError, setScriptsError] = useState<string | null>(null);
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);

  useEffect(() => {
    let cancelled = false;
    async function loadWorkspace() {
      try {
        const res = await fetch('/api/scripts');
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const data = (await res.json()) as ScriptsApiResponse;
        if (!cancelled) {
          setScripts(data.scripts);
          setScriptsError(null);
        }
      } catch {
        if (!cancelled) {
          setScriptsError('Failed to load toolkit scripts from /api/scripts.');
        }
      } finally {
        if (!cancelled) setLoadingScripts(false);
      }

      try {
        const res = await fetch('/api/docs');
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const data = (await res.json()) as DocsApiResponse;
        if (!cancelled) setDocs(data);
      } catch {
        if (!cancelled) setDocs(null);
      } finally {
        if (!cancelled) setLoadingDocs(false);
      }
    }
    void loadWorkspace();
    return () => {
      cancelled = true;
    };
  }, []);

  const currentNav = NAV_ITEMS.find((item) => item.id === section) ?? NAV_ITEMS[0];

  const handleInspectScript = (scriptId: string) => {
    setSelectedScriptId(scriptId);
    setSection('scripts');
    setMobileMenuOpen(false);
  };

  const handleSelectNav = (next: NavSection) => {
    setSection(next);
    setMobileMenuOpen(false);
  };

  return (
    <div className="min-h-screen flex bg-[#F8FAFC] text-[#0F172A]">
      {/* Desktop Sidebar */}
      <aside className="hidden lg:flex lg:flex-col lg:w-64 lg:shrink-0 bg-white border-r border-slate-200">
        <div className="h-14 px-5 flex items-center gap-2.5 border-b border-slate-200">
          <Shield className="w-5 h-5 text-[#0067B8] shrink-0" aria-hidden="true" />
          <span className="font-semibold text-sm tracking-tight text-slate-900 whitespace-nowrap">
            Secure Boot 2023
          </span>
        </div>

        <nav className="flex-1 p-3 space-y-1" aria-label="Primary navigation">
          {NAV_ITEMS.map((item) => {
            const Icon = item.icon;
            const active = section === item.id;
            return (
              <button
                key={item.id}
                type="button"
                onClick={() => handleSelectNav(item.id)}
                className={`w-full flex items-center gap-2.5 px-3 py-2 text-sm font-medium rounded-md transition-colors whitespace-nowrap cursor-pointer ${
                  active
                    ? 'bg-[#0067B8]/10 text-[#0067B8]'
                    : 'text-slate-600 hover:bg-slate-100 hover:text-slate-900'
                }`}
              >
                <Icon className="w-4 h-4 shrink-0" aria-hidden="true" />
                <span>{item.label}</span>
              </button>
            );
          })}
        </nav>

        <div className="p-4 border-t border-slate-200 text-xs text-slate-500 space-y-1">
          <div className="font-medium text-slate-700">Toolkit v4.0.0</div>
          <div>PowerShell 5.1 · StrictMode 2.0</div>
        </div>
      </aside>

      {/* Mobile Navigation Drawer */}
      {mobileMenuOpen && (
        <div className="fixed inset-0 z-40 lg:hidden flex">
          <div
            className="fixed inset-0 bg-slate-900/40"
            onClick={() => setMobileMenuOpen(false)}
            aria-hidden="true"
          />
          <aside className="relative z-50 w-64 max-w-[80vw] bg-white border-r border-slate-200 flex flex-col">
            <div className="h-14 px-4 flex items-center justify-between border-b border-slate-200">
              <div className="flex items-center gap-2">
                <Shield className="w-5 h-5 text-[#0067B8] shrink-0" aria-hidden="true" />
                <span className="font-semibold text-sm text-slate-900 whitespace-nowrap">
                  Secure Boot 2023
                </span>
              </div>
              <button
                type="button"
                aria-label="Close navigation menu"
                onClick={() => setMobileMenuOpen(false)}
                className="p-1.5 text-slate-500 hover:text-slate-900 rounded-md cursor-pointer"
              >
                <X className="w-5 h-5" aria-hidden="true" />
              </button>
            </div>
            <nav className="flex-1 p-3 space-y-1" aria-label="Mobile navigation">
              {NAV_ITEMS.map((item) => {
                const Icon = item.icon;
                const active = section === item.id;
                return (
                  <button
                    key={item.id}
                    type="button"
                    onClick={() => handleSelectNav(item.id)}
                    className={`w-full flex items-center gap-2.5 px-3 py-2.5 text-sm font-medium rounded-md transition-colors whitespace-nowrap cursor-pointer ${
                      active
                        ? 'bg-[#0067B8]/10 text-[#0067B8]'
                        : 'text-slate-600 hover:bg-slate-100 hover:text-slate-900'
                    }`}
                  >
                    <Icon className="w-4 h-4 shrink-0" aria-hidden="true" />
                    <span>{item.label}</span>
                  </button>
                );
              })}
            </nav>
          </aside>
        </div>
      )}

      {/* Main Content Shell */}
      <div className="flex-1 min-w-0 flex flex-col">
        {/* Top Bar Contract: Contextual breadcrumb left + 1 primary action right */}
        <header className="h-14 bg-white border-b border-slate-200 px-4 sm:px-6 flex items-center justify-between gap-4 sticky top-0 z-20">
          <div className="flex items-center gap-3 min-w-0">
            <button
              type="button"
              aria-label="Open navigation menu"
              onClick={() => setMobileMenuOpen(true)}
              className="lg:hidden p-1.5 -ml-1.5 text-slate-600 hover:text-slate-900 rounded-md cursor-pointer"
            >
              <Menu className="w-5 h-5" aria-hidden="true" />
            </button>
            <div className="flex items-center gap-2 text-sm min-w-0">
              <span className="text-slate-500 whitespace-nowrap hidden sm:inline">
                Secure Boot 2023 Toolkit
              </span>
              <span className="text-slate-300 hidden sm:inline" aria-hidden="true">/</span>
              <span className="font-semibold text-slate-900 truncate">{currentNav.label}</span>
            </div>
          </div>

          {section === 'scripts' ? (
            <a
              href={`/api/scripts/${selectedScriptId}/download`}
              className="px-3.5 py-2 text-xs font-medium text-white bg-[#0067B8] hover:bg-[#005599] rounded-md transition-colors whitespace-nowrap shrink-0"
            >
              Download Active .cmd
            </a>
          ) : (
            <button
              type="button"
              onClick={() => handleInspectScript(selectedScriptId)}
              className="px-3.5 py-2 text-xs font-medium text-white bg-[#0067B8] hover:bg-[#005599] rounded-md transition-colors whitespace-nowrap shrink-0 cursor-pointer"
            >
              Inspect Live Scripts
            </button>
          )}
        </header>

        <main className="flex-1 p-4 sm:p-6 lg:p-8 max-w-7xl w-full mx-auto">
          {section === 'overview' && (
            <OverviewView
              scripts={scripts}
              loading={loadingScripts}
              onInspectScript={handleInspectScript}
              onNavigateSimulator={() => handleSelectNav('simulator')}
            />
          )}
          {section === 'scripts' && (
            <ScriptInspectorView
              scripts={scripts}
              loading={loadingScripts}
              error={scriptsError}
              selectedScriptId={selectedScriptId}
              onSelectScript={setSelectedScriptId}
            />
          )}
          {section === 'decoder' && <BitmaskErrorView />}
          {section === 'simulator' && <GateSimulatorView />}
          {section === 'reference' && <ReferenceDocsView docs={docs} loading={loadingDocs} />}
        </main>
      </div>
    </div>
  );
}

export default App;
