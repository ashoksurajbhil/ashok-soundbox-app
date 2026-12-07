import { Download, Send, Volume2 } from 'lucide-react';
import { useEffect, useState } from 'react';
import { downloadTwoFileGitHubZip } from './androidProjectFiles';
import { AndroidPhoneSimulator } from './components/AndroidPhoneSimulator';
import { BuildGuide } from './components/BuildGuide';
import { SourceExplorer } from './components/SourceExplorer';
import {
  buildPaymentSpeech,
  formatDateKey,
  formatDisplayTime,
  formatRupeesDisplay,
  formatSpokenHindiTime,
  isDuplicateWithin45s,
  parseSimulatedNotification,
  parseSimulatedSms,
  SimEventLog,
  SimPaymentRecord,
  SimPermissions,
  SimToggles,
  speakHindiAnnouncement,
  WELCOME_GREETING_TEXT,
} from './lib/soundboxEngine';

type WorkspaceTab = 'simulator' | 'source' | 'build';

const STORAGE_KEY_HISTORY = 'laxman_sim_payment_history_v1';
const STORAGE_KEY_WELCOME_ENABLED = 'ashok_sim_welcome_greeting_enabled_v1';

interface PresetTrigger {
  id: string;
  label: string;
  detail: string;
  kind: 'upi' | 'bank_sms' | 'whatsapp' | 'normal_sms' | 'filter_test';
  packageName?: string;
  senderAddress?: string;
  title?: string;
  body: string;
}

const PRESET_TRIGGERS: PresetTrigger[] = [
  {
    id: 'gpay_1250',
    label: 'Google Pay · ₹1,250',
    detail: 'Amit Kumar paid you ₹1,250',
    kind: 'upi',
    packageName: 'com.google.android.apps.nbu.paisa.user',
    title: 'Amit Kumar paid you ₹1,250',
    body: 'Money received directly in your bank account',
  },
  {
    id: 'phonepe_500',
    label: 'PhonePe Business · ₹500',
    detail: 'Received ₹500 from Rahul Sharma',
    kind: 'upi',
    packageName: 'com.phonepe.app.business',
    title: 'Payment Received',
    body: 'Received ₹500 from Rahul Sharma on PhonePe',
  },
  {
    id: 'sbi_sms_500_dup',
    label: 'Bank SMS (VM-SBIUPI) · ₹500',
    detail: 'Test 45s duplicate guard right after PhonePe ₹500',
    kind: 'bank_sms',
    senderAddress: 'VM-SBIUPI',
    body: 'Dear UPI user A/C X4912 credited by Rs 500.00 on date 06Dec26 trf to RAHUL SHARMA Refno 6340112233.',
  },
  {
    id: 'paytm_85_50',
    label: 'Paytm · ₹85.50',
    detail: 'Received ₹85.50 from Suresh Patel',
    kind: 'upi',
    packageName: 'com.paytm.business',
    title: 'Paytm for Business',
    body: 'Received Rs. 85.50 from Suresh Patel via UPI',
  },
  {
    id: 'hdfc_sms_1750',
    label: 'Bank SMS (AX-HDFCBK) · ₹1,750',
    detail: 'Credited from Manoj Gupta via UPI',
    kind: 'bank_sms',
    senderAddress: 'AX-HDFCBK',
    body: 'INR 1,750.00 credited to HDFC Bank A/c XX8821 by Manoj Gupta via UPI Ref 6340998121.',
  },
  {
    id: 'wa_pay_150',
    label: 'WhatsApp Pay · ₹150',
    detail: 'Rohit Sharma sent you ₹150',
    kind: 'upi',
    packageName: 'com.whatsapp',
    title: 'Rohit Sharma',
    body: 'Rohit Sharma sent you ₹150 via WhatsApp Pay',
  },
  {
    id: 'wa_msg_personal',
    label: 'WhatsApp Message · Personal',
    detail: 'माँ: दुकान से 1 किलो चीनी ले आना (requires toggle ON)',
    kind: 'whatsapp',
    packageName: 'com.whatsapp',
    title: 'माँ',
    body: 'दुकान से 1 किलो चीनी ले आना',
  },
  {
    id: 'wa_msg_call',
    label: 'WhatsApp Call / Summary (Ignored)',
    detail: 'Incoming voice call — always ignored even when toggle ON',
    kind: 'filter_test',
    packageName: 'com.whatsapp',
    title: 'विक्रम',
    body: 'Incoming voice call',
  },
  {
    id: 'normal_sms_personal',
    label: 'Normal SMS · Contact Lookup',
    detail: '+919876543210 → अजय भाई (requires toggle ON)',
    kind: 'normal_sms',
    senderAddress: '+919876543210',
    body: 'शाम 6 बजे दुकान पर मिलना है',
  },
  {
    id: 'filter_debit_otp',
    label: 'Outgoing Debit / OTP (Ignored)',
    detail: 'PhonePe debit & Bank OTP — strictly suppressed',
    kind: 'filter_test',
    packageName: 'com.phonepe.app',
    title: 'Paid ₹250 to Sharma Store',
    body: 'You paid ₹250 using UPI. Do not share OTP 482910.',
  },
];

function loadInitialHistory(): SimPaymentRecord[] {
  try {
    const raw = localStorage.getItem(STORAGE_KEY_HISTORY);
    if (!raw) return [];
    const parsed = JSON.parse(raw);
    return Array.isArray(parsed) ? parsed : [];
  } catch {
    return [];
  }
}

function loadInitialWelcomeEnabled(): boolean {
  try {
    const raw = localStorage.getItem(STORAGE_KEY_WELCOME_ENABLED);
    if (raw === null) return true;
    return raw === 'true';
  } catch {
    return true;
  }
}

export default function App() {
  const [activeTab, setActiveTab] = useState<WorkspaceTab>('simulator');
  const [isZipping, setIsZipping] = useState(false);

  // Android Simulator state
  const [screen, setScreen] = useState<'wizard' | 'dashboard'>('wizard');
  const [permissions, setPermissions] = useState<SimPermissions>({
    notificationAccess: true,
    batteryUnrestricted: true,
    smsAndAlerts: true,
    contacts: true,
  });
  const [toggles, setToggles] = useState<SimToggles>(() => ({
    voicePaymentEnabled: true,
    normalSmsEnabled: false,
    whatsappAnnouncerEnabled: false,
    welcomeGreetingEnabled: loadInitialWelcomeEnabled(),
  }));
  const [history, setHistory] = useState<SimPaymentRecord[]>(loadInitialHistory);
  const [eventLogs, setEventLogs] = useState<SimEventLog[]>([]);
  const [isSpeaking, setIsSpeaking] = useState(false);
  const [activeSpeechText, setActiveSpeechText] = useState<string | null>(null);
  const [volumeBoosted, setVolumeBoosted] = useState(false);
  const [wizardError, setWizardError] = useState<string | null>(null);

  useEffect(() => {
    try {
      localStorage.setItem(STORAGE_KEY_HISTORY, JSON.stringify(history));
    } catch {
      // Ignore storage quota errors
    }
  }, [history]);

  useEffect(() => {
    try {
      localStorage.setItem(
        STORAGE_KEY_WELCOME_ENABLED,
        String(toggles.welcomeGreetingEnabled)
      );
    } catch {
      // Ignore storage quota errors
    }
  }, [toggles.welcomeGreetingEnabled]);

  const appendLog = (log: Omit<SimEventLog, 'id' | 'timestampDisplay'>) => {
    const entry: SimEventLog = {
      ...log,
      id: `${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
      timestampDisplay: formatDisplayTime(),
    };
    setEventLogs((prev) => [entry, ...prev].slice(0, 20));
  };

  const triggerSpeech = (text: string) => {
    setActiveSpeechText(text);
    setVolumeBoosted(true);
    speakHindiAnnouncement(
      text,
      () => {
        setIsSpeaking(true);
        setVolumeBoosted(true);
      },
      () => {
        setIsSpeaking(false);
        setVolumeBoosted(false);
      }
    );
  };

  const handleTogglePermission = (key: keyof SimPermissions) => {
    setWizardError(null);
    setPermissions((prev) => ({ ...prev, [key]: !prev[key] }));
  };

  const handleContinueToDashboard = () => {
    if (!permissions.notificationAccess) {
      setWizardError('आगे बढ़ने के लिए Notification Access चालू करना अनिवार्य है।');
      setScreen('wizard');
      return;
    }
    setWizardError(null);
    setScreen('dashboard');

    if (toggles.welcomeGreetingEnabled) {
      triggerSpeech(WELCOME_GREETING_TEXT);
      appendLog({
        sourceLabel: 'MainActivity · Startup Welcome',
        outcome: 'announced',
        summary: 'Dashboard opened — played ASHOK SOUNDBOX startup welcome greeting.',
        spokenText: WELCOME_GREETING_TEXT,
      });
    } else {
      appendLog({
        sourceLabel: 'MainActivity · Startup Welcome',
        outcome: 'muted',
        summary: 'Dashboard opened — "ऐप खुलने पर वेलकम आवाज़ बोलें" switch is OFF.',
      });
    }
  };

  const handleToggleSwitch = (key: keyof SimToggles) => {
    setToggles((prev) => ({ ...prev, [key]: !prev[key] }));
  };

  const handleTestVoiceDemo = () => {
    const now = Date.now();
    const record: SimPaymentRecord = {
      id: `demo-${now}`,
      amount: 500,
      sender: 'राहुल शर्मा',
      gateway: 'PhonePe',
      timeHindi: formatSpokenHindiTime(now),
      timeDisplay: formatDisplayTime(now),
      timestampMillis: now,
      dateKey: formatDateKey(now),
      sourceType: 'DEMO',
    };

    setHistory((prev) => [record, ...prev].slice(0, 150));
    const spoken = buildPaymentSpeech(
      record.gateway,
      record.sender,
      record.amount,
      record.timeHindi
    );
    triggerSpeech(spoken);
    appendLog({
      sourceLabel: 'Demo Voice Test',
      outcome: 'announced',
      summary: `₹500 Demo recorded and announced via Hindi TTS (0.95x)`,
      spokenText: spoken,
    });
  };

  const handleReplayRecord = (record: SimPaymentRecord) => {
    const spoken = buildPaymentSpeech(
      record.gateway,
      record.sender,
      record.amount,
      record.timeHindi
    );
    triggerSpeech(spoken);
    appendLog({
      sourceLabel: `Replay · ${record.gateway}`,
      outcome: 'announced',
      summary: `Replayed ${formatRupeesDisplay(record.amount)} from ${record.sender}`,
      spokenText: spoken,
    });
  };

  const handleFirePreset = (preset: PresetTrigger) => {
    // Auto-switch simulator to dashboard if notification access is granted
    if (screen === 'wizard' && permissions.notificationAccess) {
      setScreen('dashboard');
    }

    const now = Date.now();

    if (preset.packageName) {
      if (!permissions.notificationAccess) {
        appendLog({
          sourceLabel: preset.label,
          outcome: 'filtered',
          summary: 'Ignored: Notification Listener Access is currently OFF in Simulator.',
        });
        return;
      }

      const parsed = parseSimulatedNotification(
        preset.packageName,
        preset.title ?? '',
        preset.body
      );

      if (parsed.type === 'payment' && parsed.amount && parsed.gateway && parsed.sender) {
        if (isDuplicateWithin45s(history, parsed.amount, now)) {
          appendLog({
            sourceLabel: preset.label,
            outcome: 'deduplicated',
            summary: `Duplicate ${formatRupeesDisplay(parsed.amount)} suppressed within 45-second window.`,
          });
          return;
        }

        const record: SimPaymentRecord = {
          id: `upi-${now}`,
          amount: parsed.amount,
          sender: parsed.sender,
          gateway: parsed.gateway,
          timeHindi: formatSpokenHindiTime(now),
          timeDisplay: formatDisplayTime(now),
          timestampMillis: now,
          dateKey: formatDateKey(now),
          sourceType: 'UPI_NOTIFICATION',
        };
        setHistory((prev) => [record, ...prev].slice(0, 150));

        if (!toggles.voicePaymentEnabled) {
          appendLog({
            sourceLabel: preset.label,
            outcome: 'muted',
            summary: `Saved ${formatRupeesDisplay(record.amount)}, but "पेमेंट बोलकर सुनाएं" switch is OFF.`,
          });
          return;
        }

        const spoken = buildPaymentSpeech(
          record.gateway,
          record.sender,
          record.amount,
          record.timeHindi
        );
        triggerSpeech(spoken);
        appendLog({
          sourceLabel: `${record.gateway} Notification`,
          outcome: 'announced',
          summary: `Parsed ${formatRupeesDisplay(record.amount)} from ${record.sender}`,
          spokenText: spoken,
        });
        return;
      }

      if (parsed.type === 'whatsapp' && parsed.sender && parsed.message) {
        if (!toggles.whatsappAnnouncerEnabled) {
          appendLog({
            sourceLabel: preset.label,
            outcome: 'muted',
            summary: 'WhatsApp Message Announcer switch is OFF — enable it in Dashboard to speak.',
          });
          return;
        }
        const spoken = `${parsed.sender} का व्हाट्सएप संदेश आया है: ${parsed.message}`;
        triggerSpeech(spoken);
        appendLog({
          sourceLabel: 'WhatsApp Notification',
          outcome: 'announced',
          summary: `Personal message from ${parsed.sender}`,
          spokenText: spoken,
        });
        return;
      }

      appendLog({
        sourceLabel: preset.label,
        outcome: 'filtered',
        summary: parsed.reason ?? 'Filtered out by PaymentParser.',
      });
      return;
    }

    if (preset.senderAddress) {
      if (!permissions.smsAndAlerts) {
        appendLog({
          sourceLabel: preset.label,
          outcome: 'filtered',
          summary: 'Ignored: RECEIVE_SMS permission is currently OFF in Simulator.',
        });
        return;
      }

      const parsed = parseSimulatedSms(
        preset.senderAddress,
        preset.body,
        permissions.contacts
      );

      if (parsed.type === 'bank_payment' && parsed.amount && parsed.gateway && parsed.sender) {
        if (isDuplicateWithin45s(history, parsed.amount, now)) {
          appendLog({
            sourceLabel: `SMS · ${preset.senderAddress}`,
            outcome: 'deduplicated',
            summary: `Duplicate ${formatRupeesDisplay(parsed.amount)} Bank SMS suppressed within 45-second window.`,
          });
          return;
        }

        const record: SimPaymentRecord = {
          id: `sms-${now}`,
          amount: parsed.amount,
          sender: parsed.sender,
          gateway: parsed.gateway,
          timeHindi: formatSpokenHindiTime(now),
          timeDisplay: formatDisplayTime(now),
          timestampMillis: now,
          dateKey: formatDateKey(now),
          sourceType: 'BANK_SMS',
        };
        setHistory((prev) => [record, ...prev].slice(0, 150));

        if (!toggles.voicePaymentEnabled) {
          appendLog({
            sourceLabel: `SMS · ${preset.senderAddress}`,
            outcome: 'muted',
            summary: `Saved ${formatRupeesDisplay(record.amount)}, but Voice Payment switch is OFF.`,
          });
          return;
        }

        const spoken = buildPaymentSpeech(
          record.gateway,
          record.sender,
          record.amount,
          record.timeHindi
        );
        triggerSpeech(spoken);
        appendLog({
          sourceLabel: `Bank SMS · ${record.gateway}`,
          outcome: 'announced',
          summary: `Parsed ${formatRupeesDisplay(record.amount)} from ${record.sender}`,
          spokenText: spoken,
        });
        return;
      }

      if (parsed.type === 'normal_sms' && parsed.sender && parsed.message) {
        if (!toggles.normalSmsEnabled) {
          appendLog({
            sourceLabel: `SMS · ${preset.senderAddress}`,
            outcome: 'muted',
            summary: 'Normal SMS Announcer switch is OFF — enable it in Dashboard to speak.',
          });
          return;
        }
        const spoken = `${parsed.sender} का नया संदेश आया है: ${parsed.message}`;
        triggerSpeech(spoken);
        appendLog({
          sourceLabel: 'Normal SMS Receiver',
          outcome: 'announced',
          summary: `Resolved sender "${parsed.sender}" via ContactsContract lookup`,
          spokenText: spoken,
        });
        return;
      }

      appendLog({
        sourceLabel: preset.label,
        outcome: 'filtered',
        summary: parsed.reason ?? 'Filtered out by SmsPaymentReceiver.',
      });
    }
  };

  const handleDownloadZip = async () => {
    setIsZipping(true);
    try {
      await downloadTwoFileGitHubZip();
    } finally {
      setIsZipping(false);
    }
  };

  return (
    <div className="min-h-screen bg-[#F6F8FC] text-slate-900">
      {/* Strict 3-Zone Top Bar Contract */}
      <header className="sticky top-0 z-30 border-b border-slate-200 bg-white/95 backdrop-blur-sm">
        <div className="mx-auto flex max-w-7xl items-center justify-between gap-8 px-6 py-3.5">
          {/* Zone 1: Single-line Brand Wordmark */}
          <button
            type="button"
            onClick={() => setActiveTab('simulator')}
            className="text-lg font-bold tracking-tight text-[#0D47A1] whitespace-nowrap shrink-0"
          >
            ASHOK SOUNDBOX
          </button>

          {/* Zone 2: Clean single-line text nav links */}
          <nav className="flex items-center gap-6 text-sm font-medium text-slate-600">
            <button
              type="button"
              onClick={() => setActiveTab('simulator')}
              className={`border-b-2 py-1 transition-colors whitespace-nowrap shrink-0 ${
                activeTab === 'simulator'
                  ? 'border-[#0D47A1] font-semibold text-slate-900'
                  : 'border-transparent hover:text-slate-900'
              }`}
            >
              Interactive Simulator
            </button>
            <button
              type="button"
              onClick={() => setActiveTab('source')}
              className={`border-b-2 py-1 transition-colors whitespace-nowrap shrink-0 ${
                activeTab === 'source'
                  ? 'border-[#0D47A1] font-semibold text-slate-900'
                  : 'border-transparent hover:text-slate-900'
              }`}
            >
              2-File Pack (setup.sh + YML)
            </button>
            <button
              type="button"
              onClick={() => setActiveTab('build')}
              className={`border-b-2 py-1 transition-colors whitespace-nowrap shrink-0 ${
                activeTab === 'build'
                  ? 'border-[#0D47A1] font-semibold text-slate-900'
                  : 'border-transparent hover:text-slate-900'
              }`}
            >
              Mobile Upload Guide
            </button>
          </nav>

          {/* Zone 3: Single Primary Action */}
          <div className="shrink-0">
            <button
              type="button"
              onClick={handleDownloadZip}
              disabled={isZipping}
              className="inline-flex items-center gap-2 rounded-lg bg-[#0D47A1] px-4 py-2 text-xs font-semibold text-white transition-colors hover:bg-[#0B3B8C] disabled:opacity-60 whitespace-nowrap shrink-0"
            >
              <Download className="h-3.5 w-3.5" />
              {isZipping ? 'Packing...' : 'Download 2-File Pack'}
            </button>
          </div>
        </div>
      </header>

      {/* Main Content */}
      <main className="mx-auto max-w-7xl px-6 py-7">
        {/* Clean Unboxed Project Specification Line */}
        <div className="mb-6 flex flex-wrap items-baseline justify-between gap-3 border-b border-slate-200 pb-4">
          <div>
            <h1 className="text-xl font-bold tracking-tight text-slate-900">
              {activeTab === 'simulator' && 'Interactive Android 10–16 Soundbox Simulator'}
              {activeTab === 'source' && 'Mobile GitHub Upload Pack (setup.sh + build_apk.yml)'}
              {activeTab === 'build' && 'Mobile Browser GitHub Actions APK Guide'}
            </h1>
            <p className="mt-1 text-xs text-slate-500 tabular-nums">
              com.ashok.soundbox · minSdk 29 · targetSdk 35 · Kotlin 2.0 · Material 3 · 2 files for
              mobile GitHub upload
            </p>
          </div>
        </div>

        {activeTab === 'simulator' && (
          <div className="grid grid-cols-1 items-start gap-8 lg:grid-cols-[410px_minmax(0,1fr)]">
            {/* Left Focal Anchor: Live Android Device Simulator */}
            <AndroidPhoneSimulator
              screen={screen}
              permissions={permissions}
              toggles={toggles}
              history={history}
              isSpeaking={isSpeaking}
              activeSpeechText={activeSpeechText}
              volumeBoosted={volumeBoosted}
              wizardError={wizardError}
              onTogglePermission={handleTogglePermission}
              onContinueToDashboard={handleContinueToDashboard}
              onOpenWizard={() => setScreen('wizard')}
              onToggleSwitch={handleToggleSwitch}
              onTestVoiceDemo={handleTestVoiceDemo}
              onReplayRecord={handleReplayRecord}
              onClearHistory={() => setHistory([])}
            />

            {/* Right Column: Live Multi-Source Payment & Message Test Bench */}
            <div className="space-y-6">
              <section className="rounded-xl border border-slate-200 bg-white p-5">
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <div>
                    <h2 className="text-sm font-bold text-slate-900">
                      Simulate Incoming UPI Notifications, Bank SMS &amp; Messages
                    </h2>
                    <p className="mt-0.5 text-xs text-slate-600">
                      Each trigger executes the exact parsing, 45-second duplicate window, filter
                      rules, and Hindi voice format implemented in Kotlin.
                    </p>
                  </div>
                </div>

                <div className="mt-4 grid grid-cols-1 gap-2.5 sm:grid-cols-2">
                  {PRESET_TRIGGERS.map((preset) => (
                    <button
                      key={preset.id}
                      type="button"
                      onClick={() => handleFirePreset(preset)}
                      className="flex items-center justify-between gap-3 rounded-lg border border-slate-200 bg-slate-50/70 px-3.5 py-2.5 text-left transition-colors hover:border-[#0D47A1]/40 hover:bg-[#E8F0FE]/40"
                    >
                      <div className="min-w-0">
                        <p className="truncate text-xs font-semibold text-slate-900">
                          {preset.label}
                        </p>
                        <p className="mt-0.5 truncate text-[11px] text-slate-500">
                          {preset.detail}
                        </p>
                      </div>
                      <Send className="h-3.5 w-3.5 shrink-0 text-[#0D47A1]" />
                    </button>
                  ))}
                </div>
              </section>

              {/* Parser Decision & Speech Output Log */}
              <section className="rounded-xl border border-slate-200 bg-white p-5">
                <div className="flex items-center justify-between">
                  <div className="flex items-center gap-2">
                    <Volume2 className="h-4 w-4 text-[#0D47A1]" />
                    <h2 className="text-sm font-bold text-slate-900">
                      Voice Announcer &amp; Filter Activity
                    </h2>
                  </div>
                  {eventLogs.length > 0 && (
                    <button
                      type="button"
                      onClick={() => setEventLogs([])}
                      className="text-xs font-medium text-slate-500 hover:text-slate-800"
                    >
                      Clear log
                    </button>
                  )}
                </div>

                {eventLogs.length === 0 ? (
                  <p className="mt-3 text-xs text-slate-500">
                    Click any UPI payment, Bank SMS, WhatsApp, or Normal SMS trigger above — or tap
                    &ldquo;🔊 टेस्ट आवाज़ चलाएं (₹500 Demo)&rdquo; on the phone — to hear the live
                    Hindi TTS output and inspect duplicate/spam filtering decisions.
                  </p>
                ) : (
                  <div className="mt-3 divide-y divide-slate-100">
                    {eventLogs.map((log) => (
                      <div key={log.id} className="py-2.5 first:pt-1 last:pb-0">
                        <div className="flex items-center justify-between gap-2 text-xs">
                          <span className="font-semibold text-slate-900">{log.sourceLabel}</span>
                          <span
                            className={`font-medium tabular-nums ${
                              log.outcome === 'announced'
                                ? 'text-emerald-700'
                                : log.outcome === 'deduplicated'
                                  ? 'text-amber-700'
                                  : 'text-slate-500'
                            }`}
                          >
                            {log.outcome === 'announced' && 'Announced'}
                            {log.outcome === 'deduplicated' && '45s Duplicate Blocked'}
                            {log.outcome === 'filtered' && 'Filtered'}
                            {log.outcome === 'muted' && 'Switch Off'} · {log.timestampDisplay}
                          </span>
                        </div>
                        <p className="mt-0.5 text-xs text-slate-600">{log.summary}</p>
                        {log.spokenText && (
                          <p className="mt-1 rounded-md bg-slate-50 px-2.5 py-1.5 text-xs font-medium text-[#0D47A1]">
                            “{log.spokenText}”
                          </p>
                        )}
                      </div>
                    ))}
                  </div>
                )}
              </section>
            </div>
          </div>
        )}

        {activeTab === 'source' && <SourceExplorer />}

        {activeTab === 'build' && (
          <BuildGuide onDownloadZip={handleDownloadZip} isZipping={isZipping} />
        )}
      </main>
    </div>
  );
}
