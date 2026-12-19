// Storybook's configuration: React on Vite, with the shell's sources reachable as `@shell/...`.
import { islaShell, shellDir } from './isla-shell.js';

export default {
  framework: { name: '@storybook/react-vite', options: {} },
  stories: ['../src/**/*.mdx', '../src/**/*.stories.jsx'],
  addons: ['@storybook/addon-docs'],
  // public/ holds _headers, which Cloudflare reads from dist/.
  staticDirs: ['../public'],
  core: { disableTelemetry: true, disableWhatsNewNotifications: true },
  async viteFinal(config) {
    config.plugins = [islaShell(), ...(config.plugins ?? [])];
    config.resolve = { ...config.resolve, alias: { ...config.resolve?.alias, '@shell': shellDir } };
    // The shell lives beside storybook/, outside Vite's default root.
    config.server = { ...config.server, fs: { ...config.server?.fs, allow: ['..', shellDir] } };
    return config;
  },
};
