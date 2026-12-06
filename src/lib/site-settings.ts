import { normalizeDomain } from "./cart";

export type PublicSiteSettings = {
  officialDomain: string;
  telegramUrl: string;
  telegramChannelUrl: string;
  additionalDomains: string[];
};

export const FALLBACK_SITE_SETTINGS: PublicSiteSettings = {
  officialDomain: "https://deepshop.space/",
  telegramUrl: "",
  telegramChannelUrl: "",
  additionalDomains: [],
};

const TELEGRAM_HOSTS = new Set(["t.me", "telegram.me", "www.telegram.me"]);

export function normalizeTelegramUrl(value: string): string {
  const trimmed = value.trim();
  if (!trimmed) return "";

  let url: URL;
  try {
    url = new URL(trimmed);
  } catch {
    throw new Error("Enter a valid Telegram link, such as https://t.me/yourname");
  }

  if (url.protocol !== "https:" || !TELEGRAM_HOSTS.has(url.hostname.toLowerCase()) || url.username || url.password) {
    throw new Error("Telegram links must use https://t.me or https://telegram.me");
  }

  return url.toString();
}

export function normalizeAdditionalDomains(values: string[], officialDomain: string): string[] {
  const normalized = values
    .map((value) => value.trim())
    .filter(Boolean)
    .map(normalizeDomain);

  return [...new Set(normalized)].filter((domain) => domain !== officialDomain);
}
