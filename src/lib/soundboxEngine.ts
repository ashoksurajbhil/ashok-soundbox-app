export interface SimPaymentRecord {
  id: string;
  amount: number;
  sender: string;
  gateway: string;
  timeHindi: string;
  timeDisplay: string;
  timestampMillis: number;
  dateKey: string;
  sourceType: 'UPI_NOTIFICATION' | 'BANK_SMS' | 'DEMO';
}

export interface SimEventLog {
  id: string;
  timestampDisplay: string;
  sourceLabel: string;
  outcome: 'announced' | 'deduplicated' | 'filtered' | 'muted';
  summary: string;
  spokenText?: string;
}

export interface SimPermissions {
  notificationAccess: boolean;
  batteryUnrestricted: boolean;
  smsAndAlerts: boolean;
  contacts: boolean;
}

export interface SimToggles {
  voicePaymentEnabled: boolean;
  normalSmsEnabled: boolean;
  whatsappAnnouncerEnabled: boolean;
  welcomeGreetingEnabled: boolean;
}

export const WELCOME_GREETING_TEXT =
  'ASHOK SOUNDBOX में आपका स्वागत है। पेमेंट सर्विस चालू है।';

export const SUPPORTED_UPI_PACKAGES: Record<string, string> = {
  'com.google.android.apps.nbu.paisa.user': 'Google Pay',
  'com.phonepe.app': 'PhonePe',
  'com.phonepe.app.business': 'PhonePe',
  'net.one97.paytm': 'Paytm',
  'com.paytm.business': 'Paytm',
  'in.org.npci.upiapp': 'BHIM',
  'in.amazon.mShop.android.shopping': 'Amazon Pay',
  'com.whatsapp': 'WhatsApp Pay',
  'com.whatsapp.w4b': 'WhatsApp Pay',
};

const WHATSAPP_PACKAGES = new Set(['com.whatsapp', 'com.whatsapp.w4b']);

const CREDIT_KEYWORDS = [
  'received',
  'credited',
  'paid you',
  'sent you',
  'deposited',
  'money received',
  'payment received',
  'has paid',
  'has sent',
  'received from',
  'credit alert',
  'प्राप्त हुए',
  'प्राप्त हुआ',
];

const DEBIT_OR_NON_CREDIT_KEYWORDS = [
  'debited',
  'you paid',
  'you sent',
  'paid to',
  'sent to',
  'transferred to',
  'withdrawn',
  'spent',
  'purchase',
  'autopay',
  'mandate',
  'collect request',
  'requested',
  'requesting',
  'has requested',
  'payment failed',
  'transaction failed',
  'declined',
  'pending',
  'otp',
  'one time password',
  'verification code',
  'cashback voucher',
  'scratch card',
  'offer',
  'win up to',
  'flat off',
  'bill due',
  'emi due',
];

const WHATSAPP_IGNORED_PHRASES = [
  'new messages',
  'messages from',
  'checking for new messages',
  'checking for messages',
  'incoming voice call',
  'incoming video call',
  'missed voice call',
  'missed video call',
  'missed call',
  'calling',
  'ringing',
  'whatsapp web',
  'backing up messages',
];

const OTP_OR_SPAM_KEYWORDS = [
  'otp',
  'one time password',
  'verification code',
  'do not share',
  "don't share",
  'a/c',
  'account',
  'credited',
  'debited',
  'avl bal',
  'available balance',
  'utr',
  'imps',
  'neft',
  'pre-approved loan',
  'credit card offer',
  'discount',
  'coupon code',
  'cashback',
];

const BANK_PATTERNS: Array<[RegExp, string]> = [
  [/\b(sbi|sbiupi|state bank)\b/i, 'SBI Bank'],
  [/\b(hdfc|hdfcbk|hdfcbank)\b/i, 'HDFC Bank'],
  [/\b(icici|icicib)\b/i, 'ICICI Bank'],
  [/\b(axis|axisbk)\b/i, 'Axis Bank'],
  [/\b(kotak|kotakb)\b/i, 'Kotak Bank'],
  [/\b(pnb|pnbsms)\b/i, 'PNB Bank'],
  [/\b(bob|bobtxn|bank of baroda)\b/i, 'Bank of Baroda'],
  [/\b(paytmb|paytm payments bank)\b/i, 'Paytm Payments Bank'],
];

const SIM_CONTACTS: Record<string, string> = {
  '+919876543210': 'अजय भाई',
  '+919811223344': 'रमेश किराना',
};

export function formatSpokenHindiTime(timestampMillis = Date.now()): string {
  const date = new Date(timestampMillis);
  const hour24 = date.getHours();
  const hour12 = hour24 % 12 === 0 ? 12 : hour24 % 12;
  const minute = date.getMinutes();
  if (minute === 0) {
    return `${hour12} बजे`;
  }
  return `${hour12} बजकर ${minute} मिनट`;
}

export function formatDisplayTime(timestampMillis = Date.now()): string {
  return new Date(timestampMillis).toLocaleTimeString('en-IN', {
    hour: '2-digit',
    minute: '2-digit',
    hour12: true,
  });
}

export function formatDateKey(timestampMillis = Date.now()): string {
  const d = new Date(timestampMillis);
  const y = d.getFullYear();
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${y}-${m}-${day}`;
}

export function formatRupeesDisplay(amount: number): string {
  const isWhole = Math.abs(amount % 1) < 0.001;
  return new Intl.NumberFormat('en-IN', {
    style: 'currency',
    currency: 'INR',
    minimumFractionDigits: isWhole ? 0 : 2,
    maximumFractionDigits: isWhole ? 0 : 2,
  }).format(amount);
}

export function formatAmountForSpeech(amount: number): string {
  const whole = Math.floor(amount);
  const paise = Math.round((amount - whole) * 100);
  if (paise === 0) {
    return `${whole} रुपये`;
  }
  return `${whole} रुपये ${paise} पैसे`;
}

export function buildPaymentSpeech(gateway: string, sender: string, amount: number, timeHindi: string): string {
  return `${gateway} से ${sender} द्वारा ${formatAmountForSpeech(amount)} प्राप्त हुए, समय ${timeHindi}.`;
}

export function isDuplicateWithin45s(history: SimPaymentRecord[], amount: number, nowMillis: number): boolean {
  const targetPaise = Math.round(amount * 100);
  for (const item of history) {
    const ageMs = nowMillis - item.timestampMillis;
    if (ageMs < 0) continue;
    if (ageMs > 45_000) break;
    if (Math.round(item.amount * 100) === targetPaise) {
      return true;
    }
  }
  return false;
}

function extractAmount(text: string): number | null {
  const m1 = text.match(/(?:₹|rs\.?|inr)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)/i);
  const m2 = text.match(/\b([0-9][0-9,]*(?:\.[0-9]{1,2})?)\s*(?:rs\.?|inr|rupees?)\b/i);
  const raw = (m1?.[1] ?? m2?.[1])?.replace(/,/g, '');
  if (!raw) return null;
  const parsed = Number.parseFloat(raw);
  return Number.isFinite(parsed) && parsed > 0 ? parsed : null;
}

function isCreditedText(text: string): boolean {
  const lower = text.toLowerCase();
  if (DEBIT_OR_NON_CREDIT_KEYWORDS.some((kw) => lower.includes(kw))) return false;
  return CREDIT_KEYWORDS.some((kw) => lower.includes(kw));
}

function isTransactionalHeader(sender: string): boolean {
  const clean = sender.trim().toUpperCase();
  if (/^[A-Z]{2}-[A-Z0-9]{4,9}(?:-[A-Z])?$/.test(clean)) return true;
  return /[A-Z]/.test(clean) && clean.length >= 5 && clean.length <= 12 && !clean.startsWith('+');
}

export function parseSimulatedNotification(packageName: string, title: string, body: string): {
  type: 'payment' | 'whatsapp' | 'ignored';
  amount?: number;
  sender?: string;
  gateway?: string;
  message?: string;
  reason?: string;
} {
  const gateway = SUPPORTED_UPI_PACKAGES[packageName];
  if (!gateway) return { type: 'ignored', reason: 'Unsupported package' };

  const combined = `${title} ${body}`.trim();
  if (isCreditedText(combined)) {
    const amount = extractAmount(combined);
    if (amount) {
      const senderMatch =
        combined.match(/^([A-Za-z\u0900-\u097F][A-Za-z\u0900-\u097F.\s]{1,32}?)\s+(?:paid|sent|has paid|has sent)\s+you/i) ||
        combined.match(/\bfrom\s+([A-Za-z\u0900-\u097F][A-Za-z\u0900-\u097F.\s]{1,32}?)(?:\s+(?:on|via|for|using|upi)|[.,!]|$)/i);
      const sender = senderMatch?.[1]?.trim() || (title && !title.includes('₹') && !/received|payment/i.test(title) ? title.trim() : 'ग्राहक');
      return { type: 'payment', amount, sender, gateway };
    }
  }

  if (WHATSAPP_PACKAGES.has(packageName)) {
    const lower = combined.toLowerCase();
    if (
      WHATSAPP_IGNORED_PHRASES.some((p) => lower.includes(p)) ||
      /\b\d+\s+new\s+messages?\b/i.test(lower)
    ) {
      return { type: 'ignored', reason: 'WhatsApp summary/call notification ignored' };
    }
    return { type: 'whatsapp', sender: title.trim() || 'अज्ञात', message: body.trim() };
  }

  return { type: 'ignored', reason: 'Not a credited payment (debit/request/offer filtered)' };
}

export function parseSimulatedSms(
  senderAddress: string,
  body: string,
  hasContactsPermission: boolean
): {
  type: 'bank_payment' | 'normal_sms' | 'ignored';
  amount?: number;
  sender?: string;
  gateway?: string;
  message?: string;
  reason?: string;
} {
  const isBankHeader = isTransactionalHeader(senderAddress);
  const hasBankCue = /\b(a\/c|acct|account|upi|imps|neft|credited|vpa|bank|utr)\b/i.test(body);

  if ((isBankHeader || hasBankCue) && isCreditedText(body)) {
    const amount = extractAmount(body);
    if (amount) {
      const bankMatch = BANK_PATTERNS.find(([regex]) => regex.test(`${senderAddress} ${body}`));
      const gateway = bankMatch ? bankMatch[1] : 'बैंक';
      const senderMatch =
        body.match(/\b(?:from|by)\s+(?:vpa\s+)?([A-Za-z][A-Za-z.\s]{1,30}?)(?:\s+(?:on|via|ref|utr|upi|avl|\()|[.,;]|$)/i) ||
        body.match(/\bupi\/[^/]+\/([A-Za-z][A-Za-z.\s]{1,28})(?:\/|\s|$)/i);
      const sender = senderMatch?.[1]?.trim() || 'ग्राहक';
      return { type: 'bank_payment', amount, sender, gateway };
    }
  }

  const lower = body.toLowerCase();
  if (isBankHeader || OTP_OR_SPAM_KEYWORDS.some((kw) => lower.includes(kw))) {
    return { type: 'ignored', reason: 'OTP, banking alert, or promotional SMS filtered' };
  }

  const resolvedSender =
    hasContactsPermission && SIM_CONTACTS[senderAddress]
      ? SIM_CONTACTS[senderAddress]
      : senderAddress;

  return {
    type: 'normal_sms',
    sender: resolvedSender,
    message: body.trim(),
  };
}

export function speakHindiAnnouncement(
  text: string,
  onStart: () => void,
  onEnd: () => void
): void {
  if (typeof window === 'undefined' || !('speechSynthesis' in window)) {
    onStart();
    globalThis.setTimeout(onEnd, 1800);
    return;
  }

  try {
    window.speechSynthesis.cancel();
    const utterance = new SpeechSynthesisUtterance(text);
    utterance.rate = 0.95;
    utterance.pitch = 1.0;

    const voices = window.speechSynthesis.getVoices();
    const hiVoice = voices.find((v) => v.lang.toLowerCase().startsWith('hi'));
    const enInVoice = voices.find((v) => v.lang.toLowerCase() === 'en-in');

    if (hiVoice) {
      utterance.voice = hiVoice;
      utterance.lang = 'hi-IN';
    } else if (enInVoice) {
      utterance.voice = enInVoice;
      utterance.lang = 'en-IN';
    } else {
      utterance.lang = 'hi-IN';
    }

    utterance.onstart = onStart;
    utterance.onend = onEnd;
    utterance.onerror = onEnd;

    onStart();
    window.speechSynthesis.speak(utterance);
  } catch {
    onStart();
    window.setTimeout(onEnd, 1600);
  }
}
