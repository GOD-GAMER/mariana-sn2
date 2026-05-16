import type { Config } from "tailwindcss";

export default {
  content: ["./index.html", "./src/**/*.{ts,tsx}"],
  darkMode: "class",
  theme: {
    extend: {
      colors: {
        abyss: {
          50:  "#e6f4f7",
          100: "#bfe0e8",
          200: "#94c9d8",
          300: "#69b1c7",
          400: "#3f99b6",
          500: "#1e7d99",
          600: "#155e75",
          700: "#0f4a5e",
          800: "#0a3543",
          900: "#06222c",
          950: "#02111a",
        },
        coral: {
          400: "#ff8b6e",
          500: "#ff6b4a",
          600: "#e04e30",
        },
      },
      fontFamily: {
        sans: ["Inter", "ui-sans-serif", "system-ui", "sans-serif"],
        mono: ["JetBrains Mono", "ui-monospace", "monospace"],
      },
      boxShadow: {
        glow: "0 0 24px -4px rgb(63 153 182 / 0.45)",
      },
    },
  },
  plugins: [],
} satisfies Config;
