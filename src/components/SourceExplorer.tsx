import { Check, Copy, Download, FileCode2 } from 'lucide-react';
import { useMemo, useState } from 'react';
import {
  downloadSingleFile,
  MOBILE_GITHUB_FILES,
  MobileUploadFile,
} from '../androidProjectFiles';

export function SourceExplorer() {
  const [selectedPath, setSelectedPath] = useState<string>(MOBILE_GITHUB_FILES[0].path);
  const [copiedPath, setCopiedPath] = useState<string | null>(null);

  const activeFile: MobileUploadFile = useMemo(() => {
    return (
      MOBILE_GITHUB_FILES.find((f) => f.path === selectedPath) ?? MOBILE_GITHUB_FILES[0]
    );
  }, [selectedPath]);

  const lines = useMemo(() => activeFile.content.split('\n'), [activeFile.content]);

  const handleCopy = async (file: MobileUploadFile) => {
    try {
      await navigator.clipboard.writeText(file.content);
      setCopiedPath(file.path);
      globalThis.setTimeout(() => setCopiedPath(null), 1800);
    } catch {
      // Fallback ignored
    }
  };

  return (
    <div className="space-y-5">
      {/* 2-File Selector Strip */}
      <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
        {MOBILE_GITHUB_FILES.map((file, idx) => {
          const isActive = file.path === activeFile.path;
          return (
            <div
              key={file.path}
              className={`rounded-xl border bg-white p-4 transition-colors ${
                isActive ? 'border-[#0D47A1]' : 'border-slate-200'
              }`}
            >
              <div className="flex items-start justify-between gap-3">
                <button
                  type="button"
                  onClick={() => setSelectedPath(file.path)}
                  className="min-w-0 flex-1 text-left"
                >
                  <div className="flex items-center gap-2">
                    <FileCode2 className="h-4 w-4 shrink-0 text-[#0D47A1]" />
                    <span className="truncate font-mono text-xs font-bold text-slate-900">
                      0{idx + 1}. {file.path}
                    </span>
                  </div>
                  <p className="mt-1 text-xs leading-relaxed text-slate-600">{file.summary}</p>
                </button>

                <div className="flex items-center gap-1.5 shrink-0">
                  <button
                    type="button"
                    onClick={() => handleCopy(file)}
                    className="inline-flex items-center gap-1 rounded-lg border border-slate-200 bg-white px-2.5 py-1.5 text-xs font-medium text-slate-700 hover:bg-slate-50 whitespace-nowrap shrink-0"
                  >
                    {copiedPath === file.path ? (
                      <>
                        <Check className="h-3.5 w-3.5 text-emerald-600" />
                        Copied
                      </>
                    ) : (
                      <>
                        <Copy className="h-3.5 w-3.5" />
                        Copy
                      </>
                    )}
                  </button>
                  <button
                    type="button"
                    onClick={() => downloadSingleFile(file.name, file.content)}
                    className="inline-flex items-center gap-1 rounded-lg bg-[#0D47A1] px-2.5 py-1.5 text-xs font-medium text-white hover:bg-[#0B3B8C] whitespace-nowrap shrink-0"
                  >
                    <Download className="h-3.5 w-3.5" />
                    Save
                  </button>
                </div>
              </div>
            </div>
          );
        })}
      </div>

      {/* Full File Viewer */}
      <section className="flex min-w-0 flex-col overflow-hidden rounded-xl border border-slate-200 bg-white">
        <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-200 px-4 py-3">
          <div className="min-w-0">
            <p className="truncate font-mono text-xs font-semibold text-slate-900">
              {activeFile.path}
            </p>
            <p className="mt-0.5 text-xs text-slate-500 tabular-nums">
              {lines.length} lines · Copy-paste directly into GitHub mobile browser
            </p>
          </div>
          <div className="flex items-center gap-2 shrink-0">
            <button
              type="button"
              onClick={() => handleCopy(activeFile)}
              className="inline-flex items-center gap-1.5 rounded-lg border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 transition-colors hover:bg-slate-50 whitespace-nowrap shrink-0"
            >
              {copiedPath === activeFile.path ? (
                <>
                  <Check className="h-3.5 w-3.5 text-emerald-600" />
                  Copied
                </>
              ) : (
                <>
                  <Copy className="h-3.5 w-3.5" />
                  Copy Full File
                </>
              )}
            </button>
            <button
              type="button"
              onClick={() => downloadSingleFile(activeFile.name, activeFile.content)}
              className="inline-flex items-center gap-1.5 rounded-lg bg-[#0D47A1] px-3 py-1.5 text-xs font-medium text-white transition-colors hover:bg-[#0B3B8C] whitespace-nowrap shrink-0"
            >
              <Download className="h-3.5 w-3.5" />
              Download {activeFile.name}
            </button>
          </div>
        </div>

        <div className="max-h-[680px] overflow-auto bg-[#0F172A] p-4 text-xs leading-6 text-slate-100">
          <pre className="font-mono">
            {lines.map((line, index) => (
              <div key={index} className="flex">
                <span className="mr-4 w-10 shrink-0 select-none text-right text-slate-500 tabular-nums">
                  {index + 1}
                </span>
                <span className="whitespace-pre text-slate-100">{line || ' '}</span>
              </div>
            ))}
          </pre>
        </div>
      </section>
    </div>
  );
}
