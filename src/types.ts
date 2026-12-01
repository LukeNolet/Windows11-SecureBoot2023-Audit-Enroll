export type NavSection = 'overview' | 'scripts' | 'decoder' | 'simulator' | 'reference';

export interface ScriptIntegrity {
  pureAscii: boolean;
  strictCrlf: boolean;
  zeroBom: boolean;
  bytes: number;
}

export interface ScriptAnchor {
  label: string;
  line: number;
}

export interface ToolkitScript {
  id: string;
  fileName: string;
  relPath: string;
  track: 'main' | 'compat';
  role: 'audit' | 'update';
  title: string;
  targetOs: string;
  summary: string;
  integrity: ScriptIntegrity;
  lineCount: number;
  functionCount: number;
  functions: string[];
  anchors: ScriptAnchor[];
  content: string;
}

export interface ScriptsApiResponse {
  version: string;
  scripts: ToolkitScript[];
}

export interface DocsApiResponse {
  readme: string;
  changelog: string;
}
