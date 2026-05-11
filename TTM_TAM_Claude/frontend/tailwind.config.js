/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{js,jsx,ts,tsx}",
  ],
  theme: {
    extend: {
      fontFamily: {
        display: ['Fraunces', 'ui-serif', 'Georgia', 'serif'],
        sans:    ['"DM Sans"', 'ui-sans-serif', 'system-ui', 'sans-serif'],
        mono:    ['"JetBrains Mono"', 'ui-monospace', 'monospace'],
      },
      fontSize: {
        // Yüksək oxunaqlıq üçün — istifadəçi istəyi: kiçik şriftdən qaçın
        'xs':   ['14px', { lineHeight: '1.5' }],
        'sm':   ['15px', { lineHeight: '1.55' }],
        'base': ['17px', { lineHeight: '1.65' }],
        'lg':   ['19px', { lineHeight: '1.6' }],
        'xl':   ['22px', { lineHeight: '1.5' }],
        '2xl':  ['28px', { lineHeight: '1.4' }],
        '3xl':  ['36px', { lineHeight: '1.3' }],
        '4xl':  ['48px', { lineHeight: '1.2' }],
        '5xl':  ['60px', { lineHeight: '1.1' }],
      },
      colors: {
        // Editorial Finance palette
        navy: {
          50:  '#F0F4F8',
          100: '#D9E2EC',
          200: '#BCCCDC',
          300: '#9FB3C8',
          400: '#627D98',
          500: '#486581',
          600: '#334E68',
          700: '#243B53',
          800: '#102A43',
          900: '#0A2540',  // Primary
          950: '#051630',
        },
        gold: {
          50:  '#FEF6E7',
          100: '#FDECC8',
          200: '#FBD38D',
          300: '#F5B85F',
          400: '#E89D3D',
          500: '#D97706',
          600: '#B45309',  // Accent
          700: '#92400E',
          800: '#78350F',
        },
        cream: {
          50:  '#FFFEFB',
          100: '#FAF7F2',  // Main background
          200: '#F2EBDD',
          300: '#E5D9BF',
        },
        forest: {
          500: '#15803D',
          600: '#166534',
        },
      },
      boxShadow: {
        'editorial': '0 1px 2px rgba(10, 37, 64, 0.04), 0 4px 12px rgba(10, 37, 64, 0.06)',
        'card':      '0 1px 3px rgba(10, 37, 64, 0.05), 0 8px 24px rgba(10, 37, 64, 0.06)',
        'hover':     '0 4px 12px rgba(10, 37, 64, 0.08), 0 16px 40px rgba(10, 37, 64, 0.1)',
      },
      borderRadius: {
        'soft': '14px',
        'card': '20px',
      },
      animation: {
        'fade-in':  'fadeIn 0.4s ease-out',
        'slide-up': 'slideUp 0.5s cubic-bezier(0.16, 1, 0.3, 1)',
      },
      keyframes: {
        fadeIn:  { '0%': { opacity: '0' }, '100%': { opacity: '1' } },
        slideUp: {
          '0%': { opacity: '0', transform: 'translateY(12px)' },
          '100%': { opacity: '1', transform: 'translateY(0)' },
        },
      },
    },
  },
  plugins: [],
}
