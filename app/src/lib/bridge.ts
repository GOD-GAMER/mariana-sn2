import type { MarianaBridge } from "../../electron/preload";

declare global {
  interface Window {
    marianaBridge: MarianaBridge;
  }
}

export const bridge: MarianaBridge = window.marianaBridge;
