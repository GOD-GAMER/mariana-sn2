/* eslint-disable no-console */
export const logger = {
  info: (msg: string, ...rest: unknown[]) =>
    console.log(`[mariana] ${msg}`, ...rest),
  warn: (msg: string, ...rest: unknown[]) =>
    console.warn(`[mariana] ${msg}`, ...rest),
  error: (msg: string, ...rest: unknown[]) =>
    console.error(`[mariana] ${msg}`, ...rest),
};
