interface SoundboxIconProps {
  size?: number;
  className?: string;
}

export function SoundboxIcon({ size = 48, className = '' }: SoundboxIconProps) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 108 108"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      className={className}
      aria-label="ASHOK SOUNDBOX ऐप आइकन"
    >
      <rect width="108" height="108" rx="24" fill="#0D47A1" />
      <circle cx="54" cy="54" r="42" fill="#1565C0" fillOpacity="0.35" />
      <circle cx="54" cy="54" r="32" fill="#0B3B8C" fillOpacity="0.45" />
      <path
        d="M31 45.5C31 43.84 32.34 42.5 34 42.5H42.5L55.4 31.4C57.05 29.98 59.6 31.15 59.6 33.32V74.68C59.6 76.85 57.05 78.02 55.4 76.6L42.5 65.5H34C32.34 65.5 31 64.16 31 62.5V45.5Z"
        fill="#FFFFFF"
      />
      <path
        d="M65.8 44.2C69.2 47.0 71.2 50.3 71.2 54.0C71.2 57.7 69.2 61.0 65.8 63.8"
        stroke="#FFFFFF"
        strokeWidth="4.2"
        strokeLinecap="round"
      />
      <path
        d="M72.4 37.2C77.6 41.6 80.6 47.4 80.6 54.0C80.6 60.6 77.6 66.4 72.4 70.8"
        stroke="#FFFFFF"
        strokeWidth="4.2"
        strokeLinecap="round"
      />
    </svg>
  );
}
