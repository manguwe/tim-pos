import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { generateKeyPair, randomSecret } from './crypto.ts';

export interface Config {
  port: number;
  host: string;
  dbPath: string;
  licencePrivateKey: string;
  licencePublicKey: string;
  vendorTokenSecret: string;
  keyPepper: string;
  trustProxy: boolean;
  vendorTokenTtlMs: number;
  syncPageSize: number;
  maxBatchChanges: number;
  maxBodyBytes: number;
  log: boolean;
  /** Folder with the built web dashboard (dashboard/dist). Empty means the server does not serve one. */
  dashboardDir?: string | null;
  /** Anthropic key for the AI add-on. Without it the feature stays off. */
  aiApiKey?: string | null;
  aiModel?: string;
  /** 'deepseek' or 'anthropic'. Chosen by which key is set; DeepSeek wins if both are. */
  aiProvider?: 'deepseek' | 'groq' | 'anthropic';
  /** Backup keys and providers, tried in order if the first one fails (limit reached, key refused, provider down). */
  aiExtra?: { provider: 'deepseek' | 'groq' | 'anthropic'; key: string }[];
  /** Most characters of shop facts sent with a question. Small on free plans with tight token limits. */
  aiFactsChars?: number;
  /** Requests per shop per month, for each of the two AI features. */
  aiMonthlyLimit?: number;
  /** Where daily database backups go. Empty or 'off' turns them off. */
  telegramBotToken?: string | null;
  whatsappToken?: string | null;
  whatsappPhoneId?: string | null;
  /** Name of the approved WhatsApp message template that has one text variable. */
  whatsappTemplate?: string;
  whatsappLang?: string;
  backupDir?: string | null;
  /** How many backups to keep. */
  backupKeep?: number;
}

interface Secrets {
  licencePrivateKey: string;
  licencePublicKey: string;
  vendorTokenSecret: string;
  keyPepper: string;
}

export function generateSecrets(): Secrets {
  const kp = generateKeyPair();
  return {
    licencePrivateKey: kp.privateKey,
    licencePublicKey: kp.publicKey,
    vendorTokenSecret: randomSecret(48),
    keyPepper: randomSecret(48),
  };
}

function dashboardDir(env: NodeJS.ProcessEnv): string | null {
  if (env.DASHBOARD_DIR !== undefined) return env.DASHBOARD_DIR === '' ? null : env.DASHBOARD_DIR;
  const guess = fileURLToPath(new URL('../../dashboard/dist', import.meta.url)); // next to the server in the project folder
  return existsSync(join(guess, 'index.html')) ? guess : null;
}

/** Secrets come from the environment. Outside production, missing ones are created once and kept in the data folder. */
type AiProviderName = 'deepseek' | 'groq' | 'anthropic';

/** Several keys can be listed in one variable, separated by commas. Order: Groq keys, then DeepSeek, then Claude. The first is used; the rest are backups. */
function aiKeys(env: NodeJS.ProcessEnv) {
  const list = (v?: string) => (v ?? '').split(',').map((x) => x.trim()).filter(Boolean);
  const chain: { provider: AiProviderName; key: string }[] = [
    ...list(env.GROQ_API_KEY).map((key) => ({ provider: 'groq' as const, key })),
    ...list(env.DEEPSEEK_API_KEY).map((key) => ({ provider: 'deepseek' as const, key })),
    ...list(env.ANTHROPIC_API_KEY).map((key) => ({ provider: 'anthropic' as const, key })),
  ];
  const defaultModel = (p: AiProviderName) => p === 'groq' ? 'qwen/qwen3.8-27b' : p === 'deepseek' ? 'deepseek-flash' : 'claude-haiku-5-5';
  return { chain, defaultModel };
}

export function loadConfig(env: NodeJS.ProcessEnv = process.env): Config {
  const ai = aiKeys(env);
  const isProd = env.NODE_ENV === 'production';
  const dataDir = env.DATA_DIR ?? './data';
  const fromEnv: Partial<Secrets> = {
    licencePrivateKey: env.LICENCE_PRIVATE_KEY?.replace(/\\n/g, '\n'),
    licencePublicKey: env.LICENCE_PUBLIC_KEY?.replace(/\\n/g, '\n'),
    vendorTokenSecret: env.VENDOR_TOKEN_SECRET,
    keyPepper: env.LICENCE_KEY_PEPPER,
  };
  let secrets = fromEnv as Secrets;
  const complete = Object.values(fromEnv).every(Boolean);
  if (!complete) {
    if (isProd) {
      throw new Error(
        'Missing secrets. Set LICENCE_PRIVATE_KEY, LICENCE_PUBLIC_KEY, VENDOR_TOKEN_SECRET and LICENCE_KEY_PEPPER (run "npm run -s cli -- gen-secrets").',
      );
    }
    const file = join(dataDir, 'dev-secrets.json');
    if (existsSync(file)) {
      secrets = JSON.parse(readFileSync(file, 'utf8')) as Secrets;
    } else {
      mkdirSync(dataDir, { recursive: true, mode: 0o700 });
      secrets = generateSecrets();
      writeFileSync(file, JSON.stringify(secrets, null, 2), { mode: 0o600 });
      console.warn(`Development secrets created in ${file}. Do not use them in production.`);
    }
  }
  return {
    port: Number(env.PORT ?? 8080),
    host: env.HOST ?? '0.0.0.0',
    dbPath: env.DB_PATH ?? join(dataDir, 'tim-pos.db'),
    ...secrets,
    trustProxy: env.TRUST_PROXY === '1',
    vendorTokenTtlMs: 12 * 3_600_000,
    syncPageSize: 500,
    maxBatchChanges: 1000,
    maxBodyBytes: 8 * 1024 * 1024,
    log: env.LOG !== '0',
    dashboardDir: dashboardDir(env),
    aiProvider: ai.chain[0]?.provider ?? 'anthropic',
    aiApiKey: ai.chain[0]?.key ?? null,
    aiExtra: ai.chain.slice(1),
    aiModel: env.AI_MODEL || ai.defaultModel(ai.chain[0]?.provider ?? 'anthropic'),
    aiFactsChars: Number(env.AI_FACTS_CHARS) || (ai.chain[0]?.provider === 'groq' ? 12_000 : 40_000),
    aiMonthlyLimit: Number(env.AI_MONTHLY_LIMIT ?? 300) || 300,
    telegramBotToken: env.TELEGRAM_BOT_TOKEN || null,
    whatsappToken: env.WHATSAPP_TOKEN || null,
    whatsappPhoneId: env.WHATSAPP_PHONE_ID || null,
    whatsappTemplate: env.WHATSAPP_TEMPLATE || 'shop_report',
    whatsappLang: env.WHATSAPP_LANG || 'en',
    backupDir: env.BACKUP_DIR === 'off' ? null : env.BACKUP_DIR ?? join(dataDir, 'backups'),
    backupKeep: Number(env.BACKUP_KEEP) || 14,
  };
}
