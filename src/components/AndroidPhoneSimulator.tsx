import { Bell, BatteryCharging, Info, MessageSquare, RotateCcw, Trash2, Volume2 } from 'lucide-react';
import {
  formatDateKey,
  formatRupeesDisplay,
  SimPaymentRecord,
  SimPermissions,
  SimToggles,
} from '../lib/soundboxEngine';
import { SoundboxIcon } from './SoundboxIcon';

interface AndroidPhoneSimulatorProps {
  screen: 'wizard' | 'dashboard';
  permissions: SimPermissions;
  toggles: SimToggles;
  history: SimPaymentRecord[];
  isSpeaking: boolean;
  activeSpeechText: string | null;
  volumeBoosted: boolean;
  wizardError: string | null;
  onTogglePermission: (key: keyof SimPermissions) => void;
  onContinueToDashboard: () => void;
  onOpenWizard: () => void;
  onToggleSwitch: (key: keyof SimToggles) => void;
  onTestVoiceDemo: () => void;
  onReplayRecord: (record: SimPaymentRecord) => void;
  onClearHistory: () => void;
}

export function AndroidPhoneSimulator({
  screen,
  permissions,
  toggles,
  history,
  isSpeaking,
  activeSpeechText,
  volumeBoosted,
  wizardError,
  onTogglePermission,
  onContinueToDashboard,
  onOpenWizard,
  onToggleSwitch,
  onTestVoiceDemo,
  onReplayRecord,
  onClearHistory,
}: AndroidPhoneSimulatorProps) {
  const todayKey = formatDateKey();
  const todayRecords = history.filter((r) => r.dateKey === todayKey);
  const todayTotal = todayRecords.reduce((sum, item) => sum + item.amount, 0);

  return (
    <div className="mx-auto w-full max-w-[392px]">
      {/* Screen Switcher Bar above device */}
      <div className="mb-3 flex items-center justify-between text-xs text-slate-600">
        <span className="font-medium text-slate-700">
          {screen === 'wizard' ? 'SetupWizardActivity' : 'MainActivity'}
        </span>
        <div className="flex items-center gap-1 rounded-lg bg-slate-200/70 p-0.5">
          <button
            type="button"
            onClick={onOpenWizard}
            className={`rounded-md px-2.5 py-1 text-xs font-medium transition-colors whitespace-nowrap shrink-0 ${
              screen === 'wizard'
                ? 'bg-white text-slate-900 shadow-xs'
                : 'text-slate-600 hover:text-slate-900'
            }`}
          >
            Setup Wizard
          </button>
          <button
            type="button"
            onClick={onContinueToDashboard}
            className={`rounded-md px-2.5 py-1 text-xs font-medium transition-colors whitespace-nowrap shrink-0 ${
              screen === 'dashboard'
                ? 'bg-white text-slate-900 shadow-xs'
                : 'text-slate-600 hover:text-slate-900'
            }`}
          >
            Open Dashboard
          </button>
        </div>
      </div>

      {/* Android 15 Hardware Frame */}
      <div className="overflow-hidden rounded-[34px] border-[8px] border-slate-900 bg-[#F6F8FC] shadow-xl">
        {/* Android Status Bar */}
        <div className="flex items-center justify-between bg-[#0D47A1] px-5 py-2 text-[11px] font-medium text-white">
          <span className="tabular-nums">11:15</span>
          <div className="h-3.5 w-16 rounded-full bg-slate-950/60" aria-hidden="true" />
          <span className="tabular-nums">
            {volumeBoosted ? 'VOL 85%' : 'VOL 50%'} · 5G
          </span>
        </div>

        {/* Live Voice Announcement Banner inside device when speaking */}
        {isSpeaking && activeSpeechText && (
          <div className="border-b border-blue-200 bg-[#E8F0FE] px-4 py-2.5">
            <div className="flex items-center gap-2 text-xs font-semibold text-[#0D47A1]">
              <Volume2 className="h-4 w-4 shrink-0" />
              <span>STREAM_MUSIC 85% · बोल रहा है...</span>
            </div>
            <p className="mt-1 text-xs leading-relaxed text-slate-800">{activeSpeechText}</p>
          </div>
        )}

        {/* Scrollable Android Screen Viewport */}
        <div className="h-[640px] overflow-y-auto px-4 py-4">
          {screen === 'wizard' ? (
            <div className="space-y-3">
              {/* Wizard Header */}
              <div className="flex items-center gap-3 pb-1">
                <SoundboxIcon size={48} className="shrink-0" />
                <div className="min-w-0">
                  <h2 className="text-base font-bold text-slate-900">ASHOK SOUNDBOX सेटअप</h2>
                  <p className="text-xs leading-snug text-slate-600">
                    पेमेंट की आवाज़ सुनने के लिए 3 अनुमतियाँ चालू करें
                  </p>
                </div>
              </div>

              {/* Card 1: Notification Access */}
              <div
                className={`rounded-2xl border bg-white p-3.5 transition-colors ${
                  permissions.notificationAccess ? 'border-emerald-200' : 'border-red-200'
                }`}
              >
                <div className="flex items-start gap-2.5">
                  <Bell className="mt-0.5 h-4 w-4 shrink-0 text-[#0D47A1]" />
                  <div className="min-w-0 flex-1">
                    <p className="text-[13px] font-bold text-slate-900">
                      1. Notification Access (अनिवार्य)
                    </p>
                    <p className="mt-0.5 text-[11.5px] leading-snug text-slate-600">
                      GPay, PhonePe, Paytm, BHIM, Amazon Pay और WhatsApp पढ़ने के लिए ज़रूरी
                    </p>
                  </div>
                </div>
                <div className="mt-3 flex items-center justify-between gap-2">
                  <span
                    className={`text-xs font-semibold ${
                      permissions.notificationAccess ? 'text-emerald-700' : 'text-red-600'
                    }`}
                  >
                    {permissions.notificationAccess ? '✅ अनुमति चालू है' : '⚠️ अनुमति आवश्यक है'}
                  </span>
                  <button
                    type="button"
                    onClick={() => onTogglePermission('notificationAccess')}
                    className={`rounded-lg px-3 py-1.5 text-xs font-semibold transition-colors whitespace-nowrap shrink-0 ${
                      permissions.notificationAccess
                        ? 'bg-emerald-50 text-emerald-800 hover:bg-emerald-100'
                        : 'bg-[#E8F0FE] text-[#0D47A1] hover:bg-blue-100'
                    }`}
                  >
                    {permissions.notificationAccess ? 'बंद करें (Test)' : 'अनुमति चालू करें'}
                  </button>
                </div>
              </div>

              {/* Card 2: Battery Optimization */}
              <div
                className={`rounded-2xl border bg-white p-3.5 transition-colors ${
                  permissions.batteryUnrestricted ? 'border-emerald-200' : 'border-slate-200'
                }`}
              >
                <div className="flex items-start gap-2.5">
                  <BatteryCharging className="mt-0.5 h-4 w-4 shrink-0 text-[#0D47A1]" />
                  <div className="min-w-0 flex-1">
                    <p className="text-[13px] font-bold text-slate-900">
                      2. Battery Optimization Unrestricted
                    </p>
                    <p className="mt-0.5 text-[11.5px] leading-snug text-slate-600">
                      स्क्रीन लॉक होने पर भी वॉइस अनाउंसमेंट बिना रुके चलता रहे
                    </p>
                  </div>
                </div>
                <div className="mt-3 flex items-center justify-between gap-2">
                  <span
                    className={`text-xs font-semibold ${
                      permissions.batteryUnrestricted ? 'text-emerald-700' : 'text-amber-700'
                    }`}
                  >
                    {permissions.batteryUnrestricted ? '✅ अनुमति चालू है' : 'अनुमति दें (सुझावित)'}
                  </span>
                  <button
                    type="button"
                    onClick={() => onTogglePermission('batteryUnrestricted')}
                    className={`rounded-lg px-3 py-1.5 text-xs font-semibold transition-colors whitespace-nowrap shrink-0 ${
                      permissions.batteryUnrestricted
                        ? 'bg-emerald-50 text-emerald-800 hover:bg-emerald-100'
                        : 'bg-[#E8F0FE] text-[#0D47A1] hover:bg-blue-100'
                    }`}
                  >
                    {permissions.batteryUnrestricted ? 'पूर्ण हुआ' : 'अनुमति चालू करें'}
                  </button>
                </div>
              </div>

              {/* Card 3: SMS & Alerts + Contacts */}
              <div
                className={`rounded-2xl border bg-white p-3.5 transition-colors ${
                  permissions.smsAndAlerts ? 'border-emerald-200' : 'border-slate-200'
                }`}
              >
                <div className="flex items-start gap-2.5">
                  <MessageSquare className="mt-0.5 h-4 w-4 shrink-0 text-[#0D47A1]" />
                  <div className="min-w-0 flex-1">
                    <p className="text-[13px] font-bold text-slate-900">
                      3. SMS और Alert Permissions
                    </p>
                    <p className="mt-0.5 text-[11.5px] leading-snug text-slate-600">
                      RECEIVE_SMS, READ_SMS, POST_NOTIFICATIONS और वैकल्पिक READ_CONTACTS
                    </p>
                  </div>
                </div>
                <div className="mt-3 flex items-center justify-between gap-2">
                  <span
                    className={`text-xs font-semibold ${
                      permissions.smsAndAlerts ? 'text-emerald-700' : 'text-amber-700'
                    }`}
                  >
                    {permissions.smsAndAlerts
                      ? permissions.contacts
                        ? '✅ SMS, Alerts व Contacts चालू'
                        : '✅ SMS व Alerts चालू'
                      : 'अनुमति दें (सुझावित)'}
                  </span>
                  <button
                    type="button"
                    onClick={() => {
                      if (!permissions.smsAndAlerts) {
                        onTogglePermission('smsAndAlerts');
                        if (!permissions.contacts) onTogglePermission('contacts');
                      } else {
                        onTogglePermission('smsAndAlerts');
                      }
                    }}
                    className={`rounded-lg px-3 py-1.5 text-xs font-semibold transition-colors whitespace-nowrap shrink-0 ${
                      permissions.smsAndAlerts
                        ? 'bg-emerald-50 text-emerald-800 hover:bg-emerald-100'
                        : 'bg-[#E8F0FE] text-[#0D47A1] hover:bg-blue-100'
                    }`}
                  >
                    {permissions.smsAndAlerts ? 'पूर्ण हुआ' : 'अनुमति चालू करें'}
                  </button>
                </div>
              </div>

              {/* Android 13+ Tip Card */}
              <div className="rounded-xl border border-amber-200 bg-amber-50 p-3.5">
                <div className="flex items-center gap-2 text-xs font-bold text-amber-800">
                  <Info className="h-4 w-4 shrink-0" />
                  <span>Android 13+ टिप: Restricted Settings</span>
                </div>
                <p className="mt-1.5 text-[11.5px] leading-relaxed text-slate-800">
                  अगर Notification या SMS अनुमति ग्रे (बंद) दिखे, तो App Info → ऊपर 3 डॉट (⋮) →
                  &ldquo;Allow restricted settings&rdquo; चालू करें, फिर वापस आकर अनुमति दें।
                </p>
              </div>

              {wizardError && (
                <div className="rounded-xl border border-red-200 bg-red-50 px-3 py-2 text-xs font-medium text-red-700">
                  {wizardError}
                </div>
              )}

              <button
                type="button"
                onClick={onContinueToDashboard}
                className={`w-full rounded-xl py-3.5 text-sm font-bold text-white transition-all ${
                  permissions.notificationAccess
                    ? 'bg-[#0D47A1] hover:bg-[#0B3B8C]'
                    : 'bg-[#0D47A1]/70 hover:bg-[#0D47A1]/85'
                }`}
              >
                आगे बढ़ें (डैशबोर्ड खोलें)
              </button>
            </div>
          ) : (
            <div className="space-y-3.5">
              {/* Dashboard Header */}
              <div className="flex items-center justify-between gap-2">
                <div className="flex items-center gap-2.5">
                  <SoundboxIcon size={40} className="shrink-0" />
                  <div>
                    <h2 className="text-base font-bold leading-tight text-slate-900">
                      ASHOK SOUNDBOX
                    </h2>
                    <p className="text-[11px] text-slate-500">UPI, Bank SMS व WhatsApp</p>
                  </div>
                </div>
                <button
                  type="button"
                  onClick={onOpenWizard}
                  className="inline-flex items-center gap-1 rounded-lg border border-slate-200 bg-white px-2.5 py-1.5 text-[11px] font-medium text-slate-700 hover:bg-slate-50 whitespace-nowrap shrink-0"
                >
                  <RotateCcw className="h-3 w-3" />
                  Setup
                </button>
              </div>

              {/* Live Green/Red Notification Listener Service Status Indicator */}
              <button
                type="button"
                onClick={() => onTogglePermission('notificationAccess')}
                className={`flex w-full items-center gap-3 rounded-xl border p-3 text-left transition-colors ${
                  permissions.notificationAccess
                    ? 'border-emerald-200 bg-emerald-50/90'
                    : 'border-red-200 bg-red-50/90'
                }`}
              >
                <span
                  className={`h-3 w-3 shrink-0 rounded-full ${
                    permissions.notificationAccess ? 'bg-emerald-600' : 'bg-red-600'
                  }`}
                  aria-hidden="true"
                />
                <div className="min-w-0 flex-1">
                  <p
                    className={`text-xs font-bold ${
                      permissions.notificationAccess ? 'text-emerald-800' : 'text-red-700'
                    }`}
                  >
                    {permissions.notificationAccess
                      ? 'साउंडबॉक्स सेवा सक्रिय है'
                      : 'साउंडबॉक्स सेवा बंद है'}
                  </p>
                  <p className="text-[11px] text-slate-600">
                    {permissions.notificationAccess
                      ? 'Notification Listener जुड़ा हुआ है (बंद टेस्ट हेतु टैप करें)'
                      : 'पेमेंट सुनने के लिए Notification Access चालू करें'}
                  </p>
                </div>
              </button>

              {/* Today's Total Collection Hero Card */}
              <div className="rounded-2xl bg-[#0D47A1] p-4 text-white">
                <p className="text-xs text-blue-100">आज की कुल कमाई (Today&apos;s Collection)</p>
                <p className="mt-1 text-3xl font-bold tracking-tight tabular-nums">
                  {formatRupeesDisplay(todayTotal)}
                </p>
                <p className="mt-1 text-xs text-blue-100/90 tabular-nums">
                  आज {todayRecords.length} पेमेंट प्राप्त हुए
                </p>
              </div>

              {/* Test Voice Demo Button */}
              <button
                type="button"
                onClick={onTestVoiceDemo}
                className="flex w-full items-center justify-center gap-2 rounded-xl bg-[#1565C0] px-4 py-3 text-xs font-bold text-white transition-colors hover:bg-[#0D47A1]"
              >
                <span>🔊 टेस्ट आवाज़ चलाएं (₹500 Demo)</span>
              </button>

              {/* 3 Independent Material 3 Switches */}
              <div>
                <p className="mb-1.5 text-xs font-bold text-slate-800">वॉइस अनाउंसमेंट सेटिंग्स</p>
                <div className="divide-y divide-slate-100 rounded-2xl border border-slate-200 bg-white px-3.5">
                  <SwitchRow
                    label="पेमेंट बोलकर सुनाएं"
                    description="UPI ऐप्स और बैंक SMS पेमेंट"
                    checked={toggles.voicePaymentEnabled}
                    onChange={() => onToggleSwitch('voicePaymentEnabled')}
                  />
                  <SwitchRow
                    label="ऐप खुलने पर वेलकम आवाज़ बोलें"
                    description="डैशबोर्ड खुलते ही स्वागत संदेश सुनाएं"
                    checked={toggles.welcomeGreetingEnabled}
                    onChange={() => onToggleSwitch('welcomeGreetingEnabled')}
                  />
                  <SwitchRow
                    label="नॉर्मल SMS भी बोलकर सुनाएं"
                    description="OTP/बैंक स्पैम छोड़कर पर्सनल SMS"
                    checked={toggles.normalSmsEnabled}
                    onChange={() => onToggleSwitch('normalSmsEnabled')}
                  />
                  <SwitchRow
                    label="WhatsApp मैसेज भी बोलकर सुनाएं"
                    description="पर्सनल संदेश पढ़ें (कॉल/समरी नहीं)"
                    checked={toggles.whatsappAnnouncerEnabled}
                    onChange={() => onToggleSwitch('whatsappAnnouncerEnabled')}
                  />
                </div>
              </div>

              {/* Quick Action Buttons */}
              <div className="grid grid-cols-2 gap-2">
                <button
                  type="button"
                  onClick={onOpenWizard}
                  className="rounded-xl border border-slate-200 bg-white px-3 py-2 text-[11.5px] font-semibold text-slate-700 hover:bg-slate-50 whitespace-nowrap truncate"
                >
                  Notification Access
                </button>
                <button
                  type="button"
                  onClick={() => onTogglePermission('batteryUnrestricted')}
                  className="rounded-xl border border-slate-200 bg-white px-3 py-2 text-[11.5px] font-semibold text-slate-700 hover:bg-slate-50 whitespace-nowrap truncate"
                >
                  Battery: {permissions.batteryUnrestricted ? 'Unrestricted' : 'Restricted'}
                </button>
              </div>

              {/* Recent Payments History */}
              <div>
                <div className="mb-2 flex items-center justify-between">
                  <p className="text-xs font-bold text-slate-800">हाल के पेमेंट (Recent Payments)</p>
                  {history.length > 0 && (
                    <button
                      type="button"
                      onClick={onClearHistory}
                      className="inline-flex items-center gap-1 text-[11px] font-semibold text-red-600 hover:text-red-700"
                    >
                      <Trash2 className="h-3 w-3" />
                      साफ़ करें
                    </button>
                  )}
                </div>

                {history.length === 0 ? (
                  <div className="rounded-xl border border-slate-200 bg-white p-5 text-center">
                    <p className="text-xs font-semibold text-slate-800">
                      अभी तक कोई पेमेंट दर्ज नहीं हुआ
                    </p>
                    <p className="mt-1 text-[11px] text-slate-500">
                      टेस्ट करने के लिए ऊपर Demo बटन दबाएं या दाईं ओर से UPI/SMS भेजें।
                    </p>
                  </div>
                ) : (
                  <div className="space-y-2">
                    {history.map((item) => (
                      <button
                        key={item.id}
                        type="button"
                        onClick={() => onReplayRecord(item)}
                        className="flex w-full items-center justify-between rounded-xl border border-slate-200 bg-white px-3.5 py-2.5 text-left transition-colors hover:border-blue-200 hover:bg-blue-50/30"
                        title="दोबारा आवाज़ सुनने के लिए टैप करें"
                      >
                        <div className="min-w-0 pr-2">
                          <p className="truncate text-xs font-bold text-slate-900">{item.sender}</p>
                          <p className="mt-0.5 truncate text-[11px] text-slate-500 tabular-nums">
                            {item.gateway} · {item.timeDisplay}
                          </p>
                        </div>
                        <span className="shrink-0 text-sm font-bold text-emerald-700 tabular-nums">
                          +{formatRupeesDisplay(item.amount)}
                        </span>
                      </button>
                    ))}
                  </div>
                )}
              </div>
            </div>
          )}
        </div>

        {/* Android Gesture Handle */}
        <div className="flex justify-center bg-[#F6F8FC] py-2">
          <div className="h-1 w-24 rounded-full bg-slate-300" aria-hidden="true" />
        </div>
      </div>
    </div>
  );
}

interface SwitchRowProps {
  label: string;
  description: string;
  checked: boolean;
  onChange: () => void;
}

function SwitchRow({ label, description, checked, onChange }: SwitchRowProps) {
  return (
    <div className="flex items-center justify-between gap-3 py-2.5">
      <div className="min-w-0">
        <p className="text-xs font-bold text-slate-900">{label}</p>
        <p className="text-[11px] text-slate-500">{description}</p>
      </div>
      <button
        type="button"
        role="switch"
        aria-checked={checked}
        onClick={onChange}
        className={`relative inline-flex h-6 w-11 shrink-0 items-center rounded-full transition-colors ${
          checked ? 'bg-[#0D47A1]' : 'bg-slate-300'
        }`}
      >
        <span
          className={`inline-block h-4 w-4 transform rounded-full bg-white transition-transform ${
            checked ? 'translate-x-6' : 'translate-x-1'
          }`}
        />
      </button>
    </div>
  );
}
