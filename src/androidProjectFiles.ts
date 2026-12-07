import JSZip from 'jszip';

import setupShRaw from '../setup.sh?raw';
import githubWorkflowRaw from '../.github/workflows/build_apk.yml?raw';

export interface MobileUploadFile {
  path: string;
  name: string;
  language: 'bash' | 'yaml';
  summary: string;
  content: string;
}

export const MOBILE_GITHUB_FILES: MobileUploadFile[] = [
  {
    path: 'setup.sh',
    name: 'setup.sh',
    language: 'bash',
    summary:
      'Self-contained script generating the entire ASHOK SOUNDBOX (com.ashok.soundbox) Android Kotlin project with zero placeholders',
    content: setupShRaw,
  },
  {
    path: '.github/workflows/build_apk.yml',
    name: 'build_apk.yml',
    language: 'yaml',
    summary:
      'GitHub Actions workflow running setup.sh, auto-generating/decoding keystore, building with Gradle 8.7, and uploading ASHOK-SOUNDBOX-Release-APK',
    content: githubWorkflowRaw,
  },
];

export function downloadSingleFile(filename: string, content: string): void {
  const blob = new Blob([content], { type: 'text/plain;charset=utf-8' });
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = filename;
  document.body.appendChild(link);
  link.click();
  document.body.removeChild(link);
  URL.revokeObjectURL(url);
}

export async function downloadTwoFileGitHubZip(): Promise<void> {
  const zip = new JSZip();
  zip.file('setup.sh', setupShRaw);
  zip.file('.github/workflows/build_apk.yml', githubWorkflowRaw);

  const blob = await zip.generateAsync({ type: 'blob' });
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = 'ASHOK-SOUNDBOX-2-File-GitHub-Pack.zip';
  document.body.appendChild(link);
  link.click();
  document.body.removeChild(link);
  URL.revokeObjectURL(url);
}
