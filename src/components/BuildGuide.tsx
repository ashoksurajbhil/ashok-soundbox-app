import { Download, ShieldCheck, Smartphone } from 'lucide-react';
import { downloadSingleFile, MOBILE_GITHUB_FILES } from '../androidProjectFiles';

interface BuildGuideProps {
  onDownloadZip: () => void;
  isZipping: boolean;
}

export function BuildGuide({ onDownloadZip, isZipping }: BuildGuideProps) {
  const setupFile = MOBILE_GITHUB_FILES[0];
  const workflowFile = MOBILE_GITHUB_FILES[1];

  return (
    <div className="mx-auto max-w-4xl space-y-6">
      <div className="rounded-xl border border-slate-200 bg-white p-6">
        <div className="flex items-center gap-2">
          <Smartphone className="h-4 w-4 text-[#0D47A1]" />
          <h2 className="text-lg font-bold text-slate-900">
            Mobile Browser 2-File GitHub Upload Guide
          </h2>
        </div>
        <p className="mt-1.5 text-sm leading-relaxed text-slate-600">
          Create a fresh GitHub repository from your phone and add only{' '}
          <strong className="font-semibold text-slate-900">two files</strong>. GitHub Actions runs{' '}
          <code className="font-mono text-xs text-slate-800">bash setup.sh</code> to create all
          folders and Kotlin/XML sources automatically, then compiles and signs{' '}
          <code className="font-mono text-xs text-slate-800">app-release.apk</code>.
        </p>

        <div className="mt-5 grid grid-cols-1 gap-4 border-t border-slate-100 pt-5 md:grid-cols-3">
          <div>
            <p className="text-xs font-semibold text-slate-900">01. Add setup.sh at Repo Root</p>
            <p className="mt-1 text-xs leading-relaxed text-slate-600">
              In your new GitHub repo tap <strong>Add file → Create new file</strong>, name it{' '}
              <code className="font-mono">setup.sh</code>, paste or upload the script, and commit to{' '}
              <code className="font-mono">main</code>.
            </p>
          </div>
          <div>
            <p className="text-xs font-semibold text-slate-900">
              02. Add .github/workflows/build_apk.yml
            </p>
            <p className="mt-1 text-xs leading-relaxed text-slate-600">
              Tap <strong>Add file → Create new file</strong>, type{' '}
              <code className="font-mono">.github/workflows/build_apk.yml</code> (GitHub creates the
              folders automatically), paste the workflow, and commit.
            </p>
          </div>
          <div>
            <p className="text-xs font-semibold text-slate-900">03. Download Signed APK</p>
            <p className="mt-1 text-xs leading-relaxed text-slate-600">
              Open the <strong>Actions</strong> tab → wait ~2–3 minutes → download artifact{' '}
              <code className="font-mono">ASHOK-SOUNDBOX-Release-APK</code> containing{' '}
              <code className="font-mono">app-release.apk</code>.
            </p>
          </div>
        </div>

        <div className="mt-6 flex flex-wrap items-center gap-3">
          <button
            type="button"
            onClick={() => downloadSingleFile(setupFile.name, setupFile.content)}
            className="inline-flex items-center gap-2 rounded-lg bg-[#0D47A1] px-4 py-2.5 text-xs font-semibold text-white transition-colors hover:bg-[#0B3B8C] whitespace-nowrap shrink-0"
          >
            <Download className="h-4 w-4" />
            Download setup.sh
          </button>
          <button
            type="button"
            onClick={() => downloadSingleFile(workflowFile.name, workflowFile.content)}
            className="inline-flex items-center gap-2 rounded-lg border border-slate-200 bg-white px-4 py-2.5 text-xs font-semibold text-slate-800 transition-colors hover:bg-slate-50 whitespace-nowrap shrink-0"
          >
            <Download className="h-4 w-4" />
            Download build_apk.yml
          </button>
          <button
            type="button"
            onClick={onDownloadZip}
            disabled={isZipping}
            className="inline-flex items-center gap-2 rounded-lg border border-slate-200 bg-white px-4 py-2.5 text-xs font-semibold text-slate-700 transition-colors hover:bg-slate-50 disabled:opacity-60 whitespace-nowrap shrink-0"
          >
            <Download className="h-4 w-4" />
            {isZipping ? 'Packing...' : 'Download Both (.zip)'}
          </button>
        </div>
      </div>

      {/* Optional Signing Secret */}
      <div className="rounded-xl border border-slate-200 bg-white p-6">
        <div className="flex items-center gap-2">
          <ShieldCheck className="h-4 w-4 text-[#0D47A1]" />
          <h3 className="text-sm font-bold text-slate-900">
            Optional Signing Secrets (Auto-Keystore Enabled by Default)
          </h3>
        </div>
        <p className="mt-1 text-xs text-slate-600">
          If you do not add any secrets, GitHub Actions automatically generates a valid 2048-bit RSA
          release keystore so the APK installs cleanly. To reuse your own signing certificate across
          updates, add these secrets under Settings → Secrets and variables → Actions:
        </p>

        <div className="mt-4 overflow-x-auto">
          <table className="w-full border-collapse text-left text-xs">
            <thead>
              <tr className="border-b border-slate-200 text-slate-500">
                <th className="py-2 pr-4 font-semibold">Secret Name</th>
                <th className="py-2 font-semibold">Purpose</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100 text-slate-700">
              <tr>
                <td className="py-2.5 pr-4 font-mono font-medium text-slate-900">SIGNING_KEY</td>
                <td className="py-2.5">Base64-encoded keystore file (triggers custom signing when set)</td>
              </tr>
              <tr>
                <td className="py-2.5 pr-4 font-mono font-medium text-slate-900">KEY_STORE_PASSWORD</td>
                <td className="py-2.5">Keystore password</td>
              </tr>
              <tr>
                <td className="py-2.5 pr-4 font-mono font-medium text-slate-900">ALIAS</td>
                <td className="py-2.5">Signing key alias inside the keystore</td>
              </tr>
              <tr>
                <td className="py-2.5 pr-4 font-mono font-medium text-slate-900">KEY_PASSWORD</td>
                <td className="py-2.5">Private key password for the signing alias</td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
